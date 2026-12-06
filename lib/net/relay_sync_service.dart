import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';

import '../app/identity_controller.dart';
import '../app/settings_controller.dart';
import '../data/store.dart';
import '../domain/envelope.dart';
import 'network_mode_controller.dart';
import 'relay.dart';

/// Real-time cross-country sync & presence service over WebSocket + HTTP Relay.
/// Activates automatically whenever `settings.relayUrl` is set and
/// `networkMode.isOnlineAllowed` permits internet traffic.
class RelaySyncService extends ChangeNotifier {
  RelaySyncService({
    required this._store,
    required this._identity,
    required this._settings,
    required this._networkMode,
    this.onDataReceived,
  }) {
    _settings.addListener(_evaluate);
    _networkMode.addListener(_evaluate);
    _envSub = _store.watchEnvelopes().listen(_onLocalEnvelope);
  }

  final Store _store;
  final IdentityController _identity;
  final SettingsController _settings;
  final NetworkModeController _networkMode;
  final Future<void> Function()? onDataReceived;

  StreamSubscription<Envelope>? _envSub;
  WebSocket? _ws;
  Timer? _pollTimer;
  bool _connected = false;
  final Set<String> _onlineUsers = {};
  final Map<String, int> _typingUntilMs = {};

  bool get isConnected => _connected;
  Set<String> get onlineUsers => Set.unmodifiable(_onlineUsers);

  bool isUserOnline(String userId) => _onlineUsers.contains(userId);

  bool isUserTyping(String userId) {
    final until = _typingUntilMs[userId];
    if (until == null) return false;
    return DateTime.now().millisecondsSinceEpoch < until;
  }

  ConfiguredRelay get currentRelay =>
      ConfiguredRelay(endpointUrl: _settings.relayUrl);

  void start() => _evaluate();

  void _evaluate() {
    final relay = currentRelay;
    final allowed = relay.isConfigured && _networkMode.isOnlineAllowed && !kIsWeb;
    if (allowed && !_connected) {
      _connect(relay);
    } else if (!allowed && _connected) {
      _disconnect();
    }
  }

  Future<void> _connect(ConfiguredRelay relay) async {
    _connected = true;
    notifyListeners();
    try {
      await syncOnce();
      _ws = await WebSocket.connect(relay.webSocketUrl)
          .timeout(const Duration(seconds: 5));
      _ws!.add(
        jsonEncode({
          'type': 'hello',
          'userId': _identity.userId,
        }),
      );
      _ws!.listen(
        _onWsMessage,
        onDone: _onWsClosed,
        onError: (_) => _onWsClosed(),
      );
    } catch (_) {
      // Fallback to periodic HTTP pull when WebSocket isn't reachable.
      _pollTimer?.cancel();
      _pollTimer = Timer.periodic(
        const Duration(seconds: 15),
        (_) => syncOnce(),
      );
    }
  }

  void _onWsClosed() {
    _ws = null;
    if (_connected) {
      _pollTimer?.cancel();
      _pollTimer = Timer.periodic(
        const Duration(seconds: 15),
        (_) => syncOnce(),
      );
    }
  }

  Future<void> _onWsMessage(dynamic raw) async {
    if (raw is! String) return;
    try {
      final map = jsonDecode(raw) as Map<String, dynamic>;
      final type = map['type'] as String?;
      if (type == 'envelope' && map['data'] is Map<String, dynamic>) {
        final env = Envelope.fromJson(map['data'] as Map<String, dynamic>);
        await _store.putEnvelope(env);
        await _pullBlobsForEnvelope(env);
        await onDataReceived?.call();
      } else if (type == 'presence') {
        final uid = map['userId'] as String?;
        final online = map['online'] as bool? ?? false;
        if (uid != null && uid.isNotEmpty) {
          if (online) {
            _onlineUsers.add(uid);
          } else {
            _onlineUsers.remove(uid);
          }
          notifyListeners();
        }
      } else if (type == 'typing') {
        final uid = map['userId'] as String?;
        if (uid != null && uid.isNotEmpty) {
          _typingUntilMs[uid] = DateTime.now().millisecondsSinceEpoch + 3500;
          notifyListeners();
        }
      }
    } catch (_) {}
  }

  void sendTypingSignal(String targetUserId) {
    final ws = _ws;
    if (ws == null) return;
    try {
      ws.add(
        jsonEncode({
          'type': 'typing',
          'userId': _identity.userId,
          'to': targetUserId,
        }),
      );
    } catch (_) {}
  }

  Future<void> _onLocalEnvelope(Envelope env) async {
    final relay = currentRelay;
    if (!relay.isConfigured || !_networkMode.isOnlineAllowed || kIsWeb) return;
    if (env.author != _identity.userId) return;

    final ws = _ws;
    if (ws != null) {
      try {
        ws.add(jsonEncode({'type': 'envelope', 'data': env.toJson()}));
      } catch (_) {}
    } else {
      await relay.pushEnvelopes([env]);
    }
    final blobHash = env.payload['blobHash'] as String?;
    if (blobHash != null) {
      final bytes = await _store.getBlob(blobHash);
      if (bytes != null) {
        await relay.pushBlob(blobHash, bytes);
      }
    }
  }

  Future<void> _pullBlobsForEnvelope(Envelope env) async {
    Future<void> fetchIfMissing(String? hash) async {
      if (hash == null || hash.isEmpty) return;
      if (await _store.getBlob(hash) != null) return;
      final bytes = await currentRelay.pullBlob(hash);
      if (bytes != null) {
        await _store.putBlob(bytes, pinned: false);
      }
    }

    await fetchIfMissing(env.payload['blobHash'] as String?);
    await fetchIfMissing(env.payload['avatarBlobHash'] as String?);
    final hashes = env.payload['blobHashes'];
    if (hashes is List) {
      for (final h in hashes) {
        await fetchIfMissing(h.toString());
      }
    }
  }

  Future<void> syncOnce() async {
    final relay = currentRelay;
    if (!relay.isConfigured || !_networkMode.isOnlineAllowed || kIsWeb) return;
    final heads = await _store.getAuthorHeads();
    final pulled = await relay.pullEnvelopes(heads);
    if (pulled.isNotEmpty) {
      await _store.putEnvelopesBatch(pulled);
      for (final env in pulled) {
        await _pullBlobsForEnvelope(env);
      }
      await onDataReceived?.call();
    }
  }

  void _disconnect() {
    _connected = false;
    _pollTimer?.cancel();
    _pollTimer = null;
    _ws?.close();
    _ws = null;
    _onlineUsers.clear();
    notifyListeners();
  }

  @override
  void dispose() {
    _settings.removeListener(_evaluate);
    _networkMode.removeListener(_evaluate);
    _envSub?.cancel();
    _disconnect();
    super.dispose();
  }
}
