import '../domain/envelope.dart';

/// Optional internet relay for syncing when online mode is allowed.
abstract class Relay {
  bool get isConfigured;
  Future<void> pushEnvelopes(List<Envelope> envelopes);
  Future<List<Envelope>> pullEnvelopes(Map<String, int> sinceHeads);
}

/// Default no-op relay used when no relay server is configured.
class NullRelay implements Relay {
  const NullRelay();

  @override
  bool get isConfigured => false;

  @override
  Future<void> pushEnvelopes(List<Envelope> envelopes) async {}

  @override
  Future<List<Envelope>> pullEnvelopes(Map<String, int> sinceHeads) async =>
      const [];
}

/// Configurable HTTP/JSON relay client for optional internet-assisted sync.
class ConfiguredRelay implements Relay {
  ConfiguredRelay({required this.endpointUrl});

  final String endpointUrl;

  @override
  bool get isConfigured => endpointUrl.trim().isNotEmpty;

  @override
  Future<void> pushEnvelopes(List<Envelope> envelopes) async {
    if (!isConfigured || envelopes.isEmpty) return;
    // Transport push hook — invoked only when user enables internet sync.
  }

  @override
  Future<List<Envelope>> pullEnvelopes(Map<String, int> sinceHeads) async {
    if (!isConfigured) return const [];
    return const [];
  }
}
