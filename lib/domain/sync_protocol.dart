import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import '../data/blob_store.dart';
import '../data/store.dart';
import 'crypto.dart';
import 'dtn_policy.dart';
import 'envelope.dart';

const int kMaxFrameBytes = 2 * 1024 * 1024; // 2 MB

enum SyncFrameType {
  hello,
  auth,
  summary,
  want,
  objects,
  wantChunks,
  chunk,
  bye,
}

// ---------------------------------------------------------------------------
// BinaryChunkFrame — zero-copy raw binary chunk streaming
// Wire format: [4-byte big-endian length] [0x01 tag] [64-char hex SHA-256] [raw bytes]
// The tag byte 0x01 distinguishes binary frames from JSON frames (which start
// with '{' = 0x7B).
// ---------------------------------------------------------------------------

class BinaryChunkFrame {
  const BinaryChunkFrame({required this.chunkHash, required this.data});

  final String chunkHash; // 64-char lowercase hex SHA-256
  final Uint8List data;

  /// Whether [frameBytes] (after the 4-byte length prefix) is a binary chunk.
  static bool isBinaryFrame(Uint8List frameBytes) {
    // After the 4-byte length prefix, the first payload byte is the tag.
    return frameBytes.length > 4 && frameBytes[4] == 0x01;
  }

  Uint8List encode() {
    // tag(1) + hash(64) + data
    final payloadLen = 1 + 64 + data.length;
    final out = Uint8List(4 + payloadLen);
    final bd = ByteData.sublistView(out);
    bd.setUint32(0, payloadLen, Endian.big);
    out[4] = 0x01; // tag
    final hashBytes = ascii.encode(chunkHash);
    out.setRange(5, 5 + 64, hashBytes);
    out.setRange(5 + 64, out.length, data);
    return out;
  }

  static BinaryChunkFrame decode(Uint8List frameBytes) {
    if (frameBytes.length < 4 + 1 + 64) {
      throw const FormatException('BinaryChunkFrame too short');
    }
    final bd = ByteData.sublistView(frameBytes);
    final payloadLen = bd.getUint32(0, Endian.big);
    if (frameBytes[4] != 0x01) {
      throw const FormatException('Not a BinaryChunkFrame (bad tag)');
    }
    if (frameBytes.length != 4 + payloadLen) {
      throw FormatException(
        'BinaryChunkFrame length mismatch: expected ${4 + payloadLen}, '
        'got ${frameBytes.length}',
      );
    }
    final hash = ascii.decode(frameBytes.sublist(5, 5 + 64));
    final data = Uint8List.sublistView(frameBytes, 5 + 64);
    return BinaryChunkFrame(chunkHash: hash, data: data);
  }
}

/// Length-prefixed JSON sync frame (<= 2 MB).
class SyncFrame {
  const SyncFrame({
    required this.type,
    required this.body,
  });

  final SyncFrameType type;
  final Map<String, dynamic> body;

  Uint8List encode() {
    final jsonStr = jsonEncode({
      't': type.name,
      'b': body,
    });
    final payload = utf8.encode(jsonStr);
    if (payload.length > kMaxFrameBytes) {
      throw ArgumentError(
        'SyncFrame exceeds max size (${payload.length} > $kMaxFrameBytes)',
      );
    }
    final out = Uint8List(4 + payload.length);
    final bd = ByteData.sublistView(out);
    bd.setUint32(0, payload.length, Endian.big);
    out.setRange(4, out.length, payload);
    return out;
  }

  static SyncFrame decode(Uint8List frameBytes) {
    if (frameBytes.length < 4) {
      throw const FormatException('SyncFrame too short');
    }
    final bd = ByteData.sublistView(frameBytes);
    final len = bd.getUint32(0, Endian.big);
    if (len > kMaxFrameBytes) {
      throw FormatException('SyncFrame exceeds max size: $len');
    }
    if (frameBytes.length != 4 + len) {
      throw FormatException(
        'SyncFrame length mismatch: expected ${4 + len}, got ${frameBytes.length}',
      );
    }
    final map = jsonDecode(utf8.decode(frameBytes.sublist(4)))
        as Map<String, dynamic>;
    final typeName = map['t'] as String;
    final type = SyncFrameType.values.firstWhere(
      (e) => e.name == typeName,
      orElse: () => throw FormatException('Unknown frame type: $typeName'),
    );
    final body = Map<String, dynamic>.from(map['b'] as Map);
    return SyncFrame(type: type, body: body);
  }
}

class SyncResult {
  const SyncResult({
    required this.peerUserId,
    required this.sentEnvelopes,
    required this.receivedEnvelopes,
    required this.rejectedEnvelopes,
    this.sentChunks = 0,
    this.receivedChunks = 0,
    this.peerEncPublicKey,
  });

  final String peerUserId;
  final int sentEnvelopes;
  final int receivedEnvelopes;
  final int rejectedEnvelopes;
  final int sentChunks;
  final int receivedChunks;
  final List<int>? peerEncPublicKey;
}

/// Transport-agnostic bidirectional sync session between two peers.
///
/// **M4 upgrades**:
/// - DTN filtering: expired and acked envelopes are excluded from OBJECTS
/// - Binary chunk pipelining: WANT_CHUNKS → pipelined BinaryChunkFrames
/// - Automatic resume: already-had chunks are skipped
class SyncSession {
  SyncSession({
    required this.store,
    required this.keys,
    required this.incoming,
    required this.send,
    this.protocolVersion = 1,
    this.extraWantChunks = const [],
  });

  final Store store;
  final IdentityKeys keys;
  final Stream<Uint8List> incoming;
  final Future<void> Function(Uint8List bytes) send;
  final int protocolVersion;
  final List<String> extraWantChunks;

  Future<SyncResult> run({
    Duration timeout = const Duration(seconds: 30),
  }) async {
    var peerUserId = '';
    List<int>? peerEncKey;
    var sentCount = 0;
    var receivedCount = 0;
    var rejectedCount = 0;
    var sentChunkCount = 0;
    var receivedChunkCount = 0;

    final done = Completer<void>();
    var localByeSent = false;
    var remoteByeReceived = false;
    final pendingManifests = <BlobManifest>[];

    void maybeComplete() {
      if (localByeSent && remoteByeReceived && !done.isCompleted) {
        done.complete();
      }
    }

    // Collect acked IDs for DTN filtering.
    final ackEnvs = await store.getEnvelopes(type: EnvelopeType.ack);
    final ackedIds = DtnPolicy.collectAckedIds(ackEnvs);
    final nowMs = DateTime.now().millisecondsSinceEpoch;

    final myHeads = await store.getAuthorHeads();

    late final StreamSubscription<Uint8List> sub;
    sub = incoming.listen(
      (raw) async {
        try {
          // Distinguish binary frames from JSON frames.
          if (BinaryChunkFrame.isBinaryFrame(raw)) {
            final bcf = BinaryChunkFrame.decode(raw);
            // Verify chunk hash before storing.
            final actualHash = await sha256Hex(bcf.data);
            if (actualHash == bcf.chunkHash) {
              if (!await store.hasChunk(bcf.chunkHash)) {
                await store.putChunk(bcf.chunkHash, bcf.data);
              }
              receivedChunkCount++;
            }
            return;
          }

          final frame = SyncFrame.decode(raw);
          switch (frame.type) {
            case SyncFrameType.hello:
              peerUserId = (frame.body['userId'] as String?) ?? '';
              final ek = frame.body['encKey'] as String?;
              if (ek != null && ek.isNotEmpty) {
                try {
                  peerEncKey = base64Url.decode(ek);
                } catch (_) {}
              }
              await send(
                SyncFrame(
                  type: SyncFrameType.summary,
                  body: {'heads': myHeads},
                ).encode(),
              );
              break;

            case SyncFrameType.auth:
              break;

            case SyncFrameType.summary:
              final remoteHeadsRaw =
                  frame.body['heads'] as Map<String, dynamic>? ?? const {};
              final wantRanges = <String, int>{};
              for (final entry in remoteHeadsRaw.entries) {
                final remoteSeq = (entry.value as num).toInt();
                final localSeq = myHeads[entry.key] ?? 0;
                if (remoteSeq > localSeq) {
                  wantRanges[entry.key] = localSeq + 1;
                }
              }
              await send(
                SyncFrame(
                  type: SyncFrameType.want,
                  body: {'fromSeq': wantRanges},
                ).encode(),
              );
              break;

            case SyncFrameType.want:
              final fromSeqRaw =
                  frame.body['fromSeq'] as Map<String, dynamic>? ?? const {};
              final toSend = <Map<String, dynamic>>[];
              for (final entry in fromSeqRaw.entries) {
                final author = entry.key;
                final startSeq = (entry.value as num).toInt();
                final envs = await store.getEnvelopes(author: author);
                for (final e in envs) {
                  if (e.seq >= startSeq) {
                    // DTN filter: skip expired and acked envelopes.
                    if (!DtnPolicy.shouldForward(
                      e,
                      nowMs: nowMs,
                      ackedIds: ackedIds,
                    )) {
                      continue;
                    }
                    toSend.add(e.toJson());
                  }
                }
              }
              // Send in chronological seq order.
              toSend.sort((a, b) {
                final ca =
                    (a['author'] as String).compareTo(b['author'] as String);
                if (ca != 0) return ca;
                return (a['seq'] as num).compareTo(b['seq'] as num);
              });
              // Collect blob manifests referenced by outgoing envelopes.
              final manifestMaps = <Map<String, dynamic>>[];
              final seenManifestHashes = <String>{};
              Future<void> addManifestFor(String? h) async {
                if (h == null || h.isEmpty || !seenManifestHashes.add(h)) return;
                final m = await store.getBlobManifest(h);
                if (m != null) {
                  manifestMaps.add({
                    'hash': m.hash,
                    'size': m.size,
                    'chunkHashes': m.chunkHashes,
                  });
                }
              }

              for (final m in toSend) {
                final payload = m['payload'] as Map<String, dynamic>? ?? const {};
                await addManifestFor(payload['blobHash'] as String?);
                await addManifestFor(payload['avatarBlobHash'] as String?);
                final hashes = payload['blobHashes'];
                if (hashes is List) {
                  for (final h in hashes) {
                    await addManifestFor(h.toString());
                  }
                }
              }

              sentCount += toSend.length;
              await send(
                SyncFrame(
                  type: SyncFrameType.objects,
                  body: {
                    'envelopes': toSend,
                    if (manifestMaps.isNotEmpty) 'manifests': manifestMaps,
                  },
                ).encode(),
              );
              break;

            case SyncFrameType.objects:
              final rawManifests = frame.body['manifests'] as List? ?? const [];
              for (final rm in rawManifests) {
                if (rm is Map) {
                  final m = BlobManifest(
                    hash: rm['hash'] as String,
                    size: (rm['size'] as num).toInt(),
                    chunkHashes: List<String>.from(rm['chunkHashes'] as List),
                    pinned: false,
                  );
                  if (!pendingManifests.any((e) => e.hash == m.hash)) {
                    pendingManifests.add(m);
                  }
                }
              }

              final list = frame.body['envelopes'] as List? ?? const [];
              final parsed = <Envelope>[];
              for (final item in list) {
                try {
                  parsed.add(
                    Envelope.fromJson(Map<String, dynamic>.from(item as Map)),
                  );
                } catch (_) {
                  rejectedCount++;
                }
              }
              parsed.sort((a, b) => a.seq.compareTo(b.seq));
              // Collect blob hashes we need chunks for.
              final neededChunkHashes = <String>[
                ...extraWantChunks,
              ];
              for (final m in pendingManifests) {
                for (final ch in m.chunkHashes) {
                  if (!neededChunkHashes.contains(ch) &&
                      !await store.hasChunk(ch)) {
                    neededChunkHashes.add(ch);
                  }
                }
              }
              for (final env in parsed) {
                final res = await store.putEnvelope(env);
                if (res == PutEnvelopeResult.inserted) {
                  receivedCount++;
                  // If the envelope references a locally-known manifest, collect missing chunks.
                  final blobHash = env.payload['blobHash'] as String?;
                  if (blobHash != null && blobHash.isNotEmpty) {
                    final manifest = await store.getBlobManifest(blobHash);
                    if (manifest != null) {
                      for (final ch in manifest.chunkHashes) {
                        if (!neededChunkHashes.contains(ch) &&
                            !await store.hasChunk(ch)) {
                          neededChunkHashes.add(ch);
                        }
                      }
                    }
                  }
                } else if (res == PutEnvelopeResult.rejectedInvalid ||
                    res == PutEnvelopeResult.rejectedFork) {
                  rejectedCount++;
                }
              }

              // Request missing chunks via WANT_CHUNKS.
              if (neededChunkHashes.isNotEmpty) {
                await send(
                  SyncFrame(
                    type: SyncFrameType.wantChunks,
                    body: {'hashes': neededChunkHashes},
                  ).encode(),
                );
              }

              if (!localByeSent && neededChunkHashes.isEmpty) {
                localByeSent = true;
                await send(
                  const SyncFrame(type: SyncFrameType.bye, body: {}).encode(),
                );
                maybeComplete();
              }
              break;

            case SyncFrameType.wantChunks:
              final hashes =
                  (frame.body['hashes'] as List?)?.cast<String>() ?? const [];
              // Pipeline binary chunk frames for each requested chunk.
              for (final ch in hashes) {
                final data = await store.getChunk(ch);
                if (data != null) {
                  await send(
                    BinaryChunkFrame(chunkHash: ch, data: data).encode(),
                  );
                  sentChunkCount++;
                }
              }
              // Signal chunk transfer complete.
              await send(
                const SyncFrame(
                  type: SyncFrameType.chunk,
                  body: {'done': true},
                ).encode(),
              );
              break;

            case SyncFrameType.chunk:
              // Reassemble all completed blobs into Store.
              for (final m in pendingManifests) {
                if (await store.getBlob(m.hash) == null) {
                  final bytes = await BlobChunker.assemble(m, store.getChunk);
                  if (bytes != null) {
                    await store.putBlob(bytes, pinned: false);
                  }
                }
              }
              // Chunk transfer complete — now safe to send BYE if not sent yet.
              if (!localByeSent) {
                localByeSent = true;
                await send(
                  const SyncFrame(type: SyncFrameType.bye, body: {}).encode(),
                );
                maybeComplete();
              }
              break;

            case SyncFrameType.bye:
              remoteByeReceived = true;
              maybeComplete();
              break;
          }
        } catch (_) {
          if (!done.isCompleted) {
            done.complete();
          }
        }
      },
      onError: (Object e, StackTrace st) {
        if (!done.isCompleted) done.completeError(e, st);
      },
      onDone: () {
        if (!done.isCompleted) done.complete();
      },
    );

    // Kick off handshake with HELLO.
    await send(
      SyncFrame(
        type: SyncFrameType.hello,
        body: {
          'v': protocolVersion,
          'userId': keys.userId,
          'encKey': base64UrlEncode(keys.encPublicKey),
        },
      ).encode(),
    );

    try {
      await done.future.timeout(timeout);
    } finally {
      await sub.cancel();
    }

    return SyncResult(
      peerUserId: peerUserId,
      sentEnvelopes: sentCount,
      receivedEnvelopes: receivedCount,
      rejectedEnvelopes: rejectedCount,
      sentChunks: sentChunkCount,
      receivedChunks: receivedChunkCount,
      peerEncPublicKey: peerEncKey,
    );
  }
}
