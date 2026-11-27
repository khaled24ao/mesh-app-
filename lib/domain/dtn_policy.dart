import 'envelope.dart';

/// Delay-Tolerant Networking (Store-Carry-Forward) policy for remote DMs &
/// epidemic gossip.
class DtnPolicy {
  static const int defaultDmTtlMs = 7 * 24 * 60 * 60 * 1000; // 7 days

  /// Extracts all target envelope IDs acknowledged by [ackEnvelopes].
  static Set<String> collectAckedIds(Iterable<Envelope> ackEnvelopes) {
    final acked = <String>{};
    for (final env in ackEnvelopes) {
      if (env.type != EnvelopeType.ack) continue;
      final ofId = env.payload['ofId'];
      if (ofId is String && ofId.isNotEmpty) {
        acked.add(ofId);
      }
    }
    return acked;
  }

  /// Returns true if [env] has an `expiresAt` in its payload that is in the past.
  static bool isExpired(Envelope env, {required int nowMs}) {
    final exp = env.payload['expiresAt'];
    if (exp is num) {
      return nowMs > exp.toInt();
    }
    return false;
  }

  /// Whether a peer should carry/forward [env] to other peers.
  static bool shouldForward(
    Envelope env, {
    required int nowMs,
    required Set<String> ackedIds,
  }) {
    if (ackedIds.contains(env.id)) return false;
    if (isExpired(env, nowMs: nowMs)) return false;
    return true;
  }
}
