import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';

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
    if (!isConfigured || envelopes.isEmpty || kIsWeb) return;
    final client = HttpClient()..connectionTimeout = const Duration(seconds: 5);
    try {
      final base = endpointUrl.trim().replaceAll(RegExp(r'/+$'), '');
      final req = await client.postUrl(Uri.parse('$base/push'));
      req.headers.contentType = ContentType.json;
      req.write(
        jsonEncode({
          'envelopes': envelopes.map((e) => e.toJson()).toList(),
        }),
      );
      await req.close();
    } catch (_) {
      // Best-effort relay push; local store retains all envelopes.
    } finally {
      client.close();
    }
  }

  @override
  Future<List<Envelope>> pullEnvelopes(Map<String, int> sinceHeads) async {
    if (!isConfigured || kIsWeb) return const [];
    final client = HttpClient()..connectionTimeout = const Duration(seconds: 5);
    try {
      final base = endpointUrl.trim().replaceAll(RegExp(r'/+$'), '');
      final req = await client.postUrl(Uri.parse('$base/pull'));
      req.headers.contentType = ContentType.json;
      req.write(jsonEncode({'sinceHeads': sinceHeads}));
      final res = await req.close();
      if (res.statusCode != 200) return const [];
      final body = await res.transform(utf8.decoder).join();
      final decoded = jsonDecode(body) as Map<String, dynamic>;
      final rawList = decoded['envelopes'];
      if (rawList is! List) return const [];
      return rawList
          .whereType<Map<String, dynamic>>()
          .map(Envelope.fromJson)
          .toList();
    } catch (_) {
      return const [];
    } finally {
      client.close();
    }
  }
}
