import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

import '../data/store.dart';
import '../domain/crypto.dart';
import '../domain/envelope.dart';

const String _kIdentityStorageKey = 'mesh.identity.v1';

/// Manages the device's cryptographic identity (Ed25519 + X25519) and
/// monotonic envelope sequence signing.
class IdentityController extends ChangeNotifier {
  IdentityController({
    this._secureStorage,
    IdentityKeys? initialKeys,
  }) : _keys = initialKeys;

  final FlutterSecureStorage? _secureStorage;
  IdentityKeys? _keys;
  bool _initialized = false;

  String _displayName = 'خالد';
  String _handle = '@khaled_o';

  IdentityKeys? get keys => _keys;
  String get userId => _keys?.userId ?? '';
  String get displayName => _displayName;
  String get handle => _handle;
  bool get isReady => _initialized && _keys != null;

  Future<void> init({Store? store}) async {
    if (_initialized && _keys != null) return;

    if (_keys == null && _secureStorage != null) {
      try {
        final raw = await _secureStorage.read(key: _kIdentityStorageKey);
        if (raw != null && raw.isNotEmpty) {
          _keys = IdentityKeys.fromJson(
            jsonDecode(raw) as Map<String, dynamic>,
          );
        }
      } catch (_) {
        // Fallback to generating a fresh identity if secure storage is unavailable.
      }
    }

    if (_keys == null) {
      _keys = await generateIdentityKeys();
      if (_secureStorage != null) {
        try {
          await _secureStorage.write(
            key: _kIdentityStorageKey,
            value: jsonEncode(_keys!.toJson()),
          );
        } catch (_) {}
      }
    }

    _initialized = true;
    notifyListeners();
  }

  void updateProfile({String? displayName, String? handle}) {
    if (displayName != null && displayName.trim().isNotEmpty) {
      _displayName = displayName.trim();
    }
    if (handle != null && handle.trim().isNotEmpty) {
      _handle = handle.trim();
    }
    notifyListeners();
  }

  /// Creates, signs, and stores a new [Envelope] on this device's log.
  Future<Envelope> publish({
    required Store store,
    required EnvelopeType type,
    required Map<String, dynamic> payload,
  }) async {
    if (_keys == null) {
      await init(store: store);
    }
    final keys = _keys!;
    final heads = await store.getAuthorHeads();
    final currentSeq = heads[keys.userId] ?? 0;
    final nextSeq = currentSeq + 1;
    final prevEnv =
        currentSeq > 0 ? await store.getByAuthorSeq(keys.userId, currentSeq) : null;

    final env = await Envelope.createAndSign(
      keys: keys,
      seq: nextSeq,
      prev: prevEnv?.id,
      type: type,
      payload: payload,
    );
    final result = await store.putEnvelope(env, skipVerify: true);
    if (result == PutEnvelopeResult.rejectedFork ||
        result == PutEnvelopeResult.rejectedInvalid) {
      throw StateError('Failed to append local envelope: $result');
    }
    return env;
  }

  /// Resets the device identity (used by "Delete all local data").
  Future<void> resetIdentity() async {
    _keys = await generateIdentityKeys();
    if (_secureStorage != null) {
      try {
        await _secureStorage.write(
          key: _kIdentityStorageKey,
          value: jsonEncode(_keys!.toJson()),
        );
      } catch (_) {}
    }
    notifyListeners();
  }
}
