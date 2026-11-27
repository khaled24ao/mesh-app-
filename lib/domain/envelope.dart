import 'dart:convert';

import 'canonical_json.dart';
import 'crypto.dart';

const int kEnvelopeVersion = 1;
const int kMaxEnvelopeBytes = 65536; // 64 KB
const int kMaxFutureDriftMs = 5 * 60 * 1000; // 5 minutes

enum EnvelopeType {
  profile,
  post,
  reaction,
  comment,
  dm,
  follow,
  delete,
  ack,
}

/// Clamps [createdAtMs] if it is further in the future than [maxFutureDriftMs].
int clampTimestamp(int createdAtMs, int nowMs,
    {int maxFutureDriftMs = kMaxFutureDriftMs}) {
  final maxAllowed = nowMs + maxFutureDriftMs;
  return createdAtMs > maxAllowed ? maxAllowed : createdAtMs;
}

/// Signed, content-addressed, append-only log record.
class Envelope {
  const Envelope({
    required this.v,
    required this.id,
    required this.author,
    required this.authorPubKey,
    this.authorEncPubKey,
    required this.seq,
    required this.prev,
    required this.createdAt,
    required this.type,
    required this.payload,
    required this.sig,
  });

  final int v;
  final String id;
  final String author;
  final String authorPubKey; // base64 Ed25519 public key
  final String? authorEncPubKey; // base64 X25519 public key
  final int seq;
  final String? prev;
  final int createdAt; // unix ms
  final EnvelopeType type;
  final Map<String, dynamic> payload;
  final String sig; // base64 Ed25519 signature

  Map<String, dynamic> toSignableMap() => {
        'v': v,
        'author': author,
        'authorPubKey': authorPubKey,
        if (authorEncPubKey != null) 'authorEncPubKey': authorEncPubKey,
        'seq': seq,
        'prev': prev,
        'createdAt': createdAt,
        'type': type.name,
        'payload': payload,
      };

  Map<String, dynamic> toJson() => {
        ...toSignableMap(),
        'id': id,
        'sig': sig,
      };

  factory Envelope.fromJson(Map<String, dynamic> json) {
    final typeStr = json['type'] as String;
    final type = EnvelopeType.values.firstWhere(
      (e) => e.name == typeStr,
      orElse: () => throw FormatException('Unknown envelope type: $typeStr'),
    );
    return Envelope(
      v: (json['v'] as num).toInt(),
      id: json['id'] as String,
      author: json['author'] as String,
      authorPubKey: json['authorPubKey'] as String,
      authorEncPubKey: json['authorEncPubKey'] as String?,
      seq: (json['seq'] as num).toInt(),
      prev: json['prev'] as String?,
      createdAt: (json['createdAt'] as num).toInt(),
      type: type,
      payload: Map<String, dynamic>.from(json['payload'] as Map),
      sig: json['sig'] as String,
    );
  }

  /// Creates, hashes, and signs a new [Envelope].
  static Future<Envelope> createAndSign({
    required IdentityKeys keys,
    required int seq,
    required String? prev,
    required EnvelopeType type,
    required Map<String, dynamic> payload,
    int? createdAtMs,
  }) async {
    final now = createdAtMs ?? DateTime.now().millisecondsSinceEpoch;
    final signPubB64 = base64Encode(keys.signPublicKey);
    final encPubB64 = base64Encode(keys.encPublicKey);

    final signable = <String, dynamic>{
      'v': kEnvelopeVersion,
      'author': keys.userId,
      'authorPubKey': signPubB64,
      'authorEncPubKey': encPubB64,
      'seq': seq,
      'prev': prev,
      'createdAt': now,
      'type': type.name,
      'payload': payload,
    };

    final signableBytes = canonicalJsonBytes(signable);
    final id = await sha256Hex(signableBytes);
    final sigBytes = await signMessage(keys, signableBytes);
    final sigB64 = base64Encode(sigBytes);

    final env = Envelope(
      v: kEnvelopeVersion,
      id: id,
      author: keys.userId,
      authorPubKey: signPubB64,
      authorEncPubKey: encPubB64,
      seq: seq,
      prev: prev,
      createdAt: now,
      type: type,
      payload: payload,
      sig: sigB64,
    );

    final totalBytes = utf8.encode(jsonEncode(env.toJson())).length;
    if (totalBytes > kMaxEnvelopeBytes) {
      throw ArgumentError(
        'Envelope exceeds max size ($totalBytes > $kMaxEnvelopeBytes)',
      );
    }
    return env;
  }

  /// Verifies version, size, author derivation, content hash, and Ed25519 sig.
  Future<bool> verify() async {
    if (v != kEnvelopeVersion || seq < 1) return false;
    final serialized = utf8.encode(jsonEncode(toJson()));
    if (serialized.length > kMaxEnvelopeBytes) return false;

    final List<int> pubBytes;
    final List<int> sigBytes;
    try {
      pubBytes = base64Decode(authorPubKey);
      sigBytes = base64Decode(sig);
    } catch (_) {
      return false;
    }

    final expectedAuthor = await deriveUserId(pubBytes);
    if (expectedAuthor != author) return false;

    final signableBytes = canonicalJsonBytes(toSignableMap());
    final expectedId = await sha256Hex(signableBytes);
    if (expectedId != id) return false;

    return verifyMessageSignature(
      publicKeyBytes: pubBytes,
      message: signableBytes,
      signatureBytes: sigBytes,
    );
  }
}

/// Detects equivocation/forks in an author's append-only log.
class ForkDetector {
  /// Returns true if [incoming] conflicts with [existingAtSameSeq] or [prevHead].
  static bool isFork({
    required Envelope incoming,
    Envelope? existingAtSameSeq,
    Envelope? prevHead,
  }) {
    if (existingAtSameSeq != null && existingAtSameSeq.id != incoming.id) {
      return true;
    }
    if (incoming.seq == 1 && incoming.prev != null) {
      return true;
    }
    if (prevHead != null && incoming.seq == prevHead.seq + 1) {
      if (incoming.prev != prevHead.id) return true;
    }
    return false;
  }
}
