import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import '../data/store.dart';
import 'crypto.dart';
import 'envelope.dart';

const int kMaxFrameBytes = 512 * 1024; // 512 KB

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

/// Length-prefixed JSON sync frame (<= 512 KB).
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
  });

  final String peerUserId;
  final int sentEnvelopes;
  final int receivedEnvelopes;
  final int rejectedEnvelopes;
}

/// Transport-agnostic bidirectional sync session between two peers.
class SyncSession {
  SyncSession({
    required this.store,
    required this.keys,
    required this.incoming,
    required this.send,
    this.protocolVersion = 1,
  });

  final Store store;
  final IdentityKeys keys;
  final Stream<Uint8List> incoming;
  final Future<void> Function(Uint8List bytes) send;
  final int protocolVersion;

  Future<SyncResult> run({
    Duration timeout = const Duration(seconds: 10),
  }) async {
    var peerUserId = '';
    var sentCount = 0;
    var receivedCount = 0;
    var rejectedCount = 0;

    final done = Completer<void>();
    var localByeSent = false;
    var remoteByeReceived = false;

    void maybeComplete() {
      if (localByeSent && remoteByeReceived && !done.isCompleted) {
        done.complete();
      }
    }

    final myHeads = await store.getAuthorHeads();

    late final StreamSubscription<Uint8List> sub;
    sub = incoming.listen(
      (raw) async {
        try {
          final frame = SyncFrame.decode(raw);
          switch (frame.type) {
            case SyncFrameType.hello:
              peerUserId = (frame.body['userId'] as String?) ?? '';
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
                    toSend.add(e.toJson());
                  }
                }
              }
              // Send in chronological seq order so prev/seq validation passes.
              toSend.sort((a, b) {
                final ca = (a['author'] as String).compareTo(b['author'] as String);
                if (ca != 0) return ca;
                return (a['seq'] as num).compareTo(b['seq'] as num);
              });
              sentCount += toSend.length;
              await send(
                SyncFrame(
                  type: SyncFrameType.objects,
                  body: {'envelopes': toSend},
                ).encode(),
              );
              break;

            case SyncFrameType.objects:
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
              for (final env in parsed) {
                final res = await store.putEnvelope(env);
                if (res == PutEnvelopeResult.inserted) {
                  receivedCount++;
                } else if (res == PutEnvelopeResult.rejectedInvalid ||
                    res == PutEnvelopeResult.rejectedFork) {
                  rejectedCount++;
                }
              }
              if (!localByeSent) {
                localByeSent = true;
                await send(
                  const SyncFrame(type: SyncFrameType.bye, body: {}).encode(),
                );
                maybeComplete();
              }
              break;

            case SyncFrameType.wantChunks:
            case SyncFrameType.chunk:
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

    // Kick off handshake with HELLO
    await send(
      SyncFrame(
        type: SyncFrameType.hello,
        body: {
          'v': protocolVersion,
          'userId': keys.userId,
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
    );
  }
}
