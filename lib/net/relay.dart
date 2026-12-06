import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter/foundation.dart';

import '../domain/envelope.dart';

/// Optional internet relay for cross-country syncing when online mode is allowed.
abstract class Relay {
  bool get isConfigured;
  Future<void> pushEnvelopes(List<Envelope> envelopes);
  Future<List<Envelope>> pullEnvelopes(Map<String, int> sinceHeads);
  Future<void> pushBlob(String hash, Uint8List bytes);
  Future<Uint8List?> pullBlob(String hash);
  Future<bool> putVault(String username, String encryptedVault);
  Future<String?> getVault(String username);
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

  @override
  Future<void> pushBlob(String hash, Uint8List bytes) async {}

  @override
  Future<Uint8List?> pullBlob(String hash) async => null;

  @override
  Future<bool> putVault(String username, String encryptedVault) async => false;

  @override
  Future<String?> getVault(String username) async => null;
}

/// Configurable HTTP + WebSocket relay client for instant cross-country sync,
/// blob transfer, and encrypted cloud account vault.
class ConfiguredRelay implements Relay {
  ConfiguredRelay({required this.endpointUrl});

  final String endpointUrl;

  String get _base => endpointUrl.trim().replaceAll(RegExp(r'/+$'), '');

  @override
  bool get isConfigured => _base.isNotEmpty;

  String get webSocketUrl {
    if (_base.startsWith('https://')) {
      return 'wss://${_base.substring(8)}/ws';
    }
    if (_base.startsWith('http://')) {
      return 'ws://${_base.substring(7)}/ws';
    }
    return 'wss://$_base/ws';
  }

  @override
  Future<void> pushEnvelopes(List<Envelope> envelopes) async {
    if (!isConfigured || envelopes.isEmpty || kIsWeb) return;
    final client = HttpClient()..connectionTimeout = const Duration(seconds: 5);
    try {
      final req = await client.postUrl(Uri.parse('$_base/push'));
      req.headers.contentType = ContentType.json;
      req.write(
        jsonEncode({
          'envelopes': envelopes.map((e) => e.toJson()).toList(),
        }),
      );
      await req.close();
    } catch (_) {
    } finally {
      client.close();
    }
  }

  @override
  Future<List<Envelope>> pullEnvelopes(Map<String, int> sinceHeads) async {
    if (!isConfigured || kIsWeb) return const [];
    final client = HttpClient()..connectionTimeout = const Duration(seconds: 5);
    try {
      final req = await client.postUrl(Uri.parse('$_base/pull'));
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

  @override
  Future<void> pushBlob(String hash, Uint8List bytes) async {
    if (!isConfigured || bytes.isEmpty || kIsWeb) return;
    final client = HttpClient()..connectionTimeout = const Duration(seconds: 8);
    try {
      final req = await client.putUrl(Uri.parse('$_base/blob/$hash'));
      req.headers.contentType = ContentType.binary;
      req.add(bytes);
      await req.close();
    } catch (_) {
    } finally {
      client.close();
    }
  }

  @override
  Future<Uint8List?> pullBlob(String hash) async {
    if (!isConfigured || kIsWeb) return null;
    final client = HttpClient()..connectionTimeout = const Duration(seconds: 8);
    try {
      final req = await client.getUrl(Uri.parse('$_base/blob/$hash'));
      final res = await req.close();
      if (res.statusCode != 200) return null;
      final builder = BytesBuilder(copy: false);
      await for (final chunk in res) {
        builder.add(chunk);
      }
      final data = builder.takeBytes();
      return data.isEmpty ? null : data;
    } catch (_) {
      return null;
    } finally {
      client.close();
    }
  }

  @override
  Future<bool> putVault(String username, String encryptedVault) async {
    if (!isConfigured || username.trim().isEmpty || kIsWeb) return false;
    final client = HttpClient()..connectionTimeout = const Duration(seconds: 6);
    try {
      final safe = Uri.encodeComponent(username.trim().toLowerCase());
      final req = await client.putUrl(Uri.parse('$_base/vault/$safe'));
      req.headers.contentType = ContentType.json;
      req.write(jsonEncode({'vault': encryptedVault}));
      final res = await req.close();
      return res.statusCode == 200 || res.statusCode == 201;
    } catch (_) {
      return false;
    } finally {
      client.close();
    }
  }

  @override
  Future<String?> getVault(String username) async {
    if (!isConfigured || username.trim().isEmpty || kIsWeb) return null;
    final client = HttpClient()..connectionTimeout = const Duration(seconds: 6);
    try {
      final safe = Uri.encodeComponent(username.trim().toLowerCase());
      final req = await client.getUrl(Uri.parse('$_base/vault/$safe'));
      final res = await req.close();
      if (res.statusCode != 200) return null;
      final body = await res.transform(utf8.decoder).join();
      final map = jsonDecode(body) as Map<String, dynamic>;
      return map['vault'] as String?;
    } catch (_) {
      return null;
    } finally {
      client.close();
    }
  }
}
