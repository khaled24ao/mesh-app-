import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

import '../core/media_compressor.dart';
import '../data/store.dart';
import '../domain/crypto.dart';
import '../domain/envelope.dart';
import '../domain/seed_phrase.dart';
import '../net/relay.dart';

const String _kIdentityStorageKey = 'mesh.identity.v1';

/// Manages the device's cryptographic identity (Ed25519 + X25519) and
/// monotonic envelope sequence signing.
class IdentityController extends ChangeNotifier {
  IdentityController({this._secureStorage, IdentityKeys? initialKeys})
    : _keys = initialKeys;

  final FlutterSecureStorage? _secureStorage;
  IdentityKeys? _keys;
  bool _initialized = false;

  String _displayName = 'Mesh';
  String _handle = '@mesh';
  String _bio = '';
  String? _avatarBlobHash;

  IdentityKeys? get keys => _keys;
  String get userId => _keys?.userId ?? '';
  String get displayName => _displayName;
  String get handle => _handle;
  String get bio => _bio;
  String? get avatarBlobHash => _avatarBlobHash;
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

    if (_keys != null && _displayName == 'Mesh') {
      final shortId = _keys!.userId.substring(0, _keys!.userId.length.clamp(0, 6));
      _displayName = 'Mesh ${shortId.substring(0, shortId.length.clamp(0, 4))}';
      _handle = '@mesh_${shortId.toLowerCase()}';
    }

    if (store != null && _keys != null) {
      final profiles = await store.getEnvelopes(
        author: _keys!.userId,
        type: EnvelopeType.profile,
      );
      if (profiles.isNotEmpty) {
        final p = profiles.first.payload;
        final dn = p['displayName'] as String?;
        final h = p['handle'] as String?;
        final b = p['bio'] as String?;
        final av = p['avatarBlobHash'] as String?;
        if (dn != null && dn.isNotEmpty) _displayName = dn;
        if (h != null && h.isNotEmpty) _handle = h;
        if (b != null) _bio = b;
        if (av != null && av.isNotEmpty) _avatarBlobHash = av;
      }
    }

    _initialized = true;
    notifyListeners();
  }

  Future<void> updateProfile({
    String? displayName,
    String? handle,
    String? bio,
    Uint8List? avatarBytes,
    Store? store,
  }) async {
    if (displayName != null && displayName.trim().isNotEmpty) {
      _displayName = displayName.trim();
    }
    if (handle != null && handle.trim().isNotEmpty) {
      final raw = handle.trim();
      _handle = raw.startsWith('@') ? raw : '@$raw';
    }
    if (bio != null) {
      _bio = bio.trim();
    }
    if (avatarBytes != null && avatarBytes.isNotEmpty && store != null) {
      final compressed = await compressImageBytes(
        avatarBytes,
        minWidth: 512,
        minHeight: 512,
        quality: 80,
      );
      final manifest = await store.putBlob(compressed, pinned: true);
      _avatarBlobHash = manifest.hash;
    }
    notifyListeners();

    if (store != null) {
      await publish(
        store: store,
        type: EnvelopeType.profile,
        payload: {
          'displayName': _displayName,
          'handle': _handle,
          'bio': _bio,
          if (_avatarBlobHash != null) 'avatarBlobHash': _avatarBlobHash,
          if (_keys != null)
            'encPublicKey': base64UrlEncode(_keys!.encPublicKey),
        },
      );
    }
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
    final prevEnv = currentSeq > 0
        ? await store.getByAuthorSeq(keys.userId, currentSeq)
        : null;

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

  /// Exports a portable JSON-base64 backup token containing the cryptographic
  /// keys and profile metadata so the user can recover their identity.
  String exportBackupToken() {
    if (_keys == null) return '';
    final data = <String, dynamic>{
      'keys': _keys!.toJson(),
      'displayName': _displayName,
      'handle': _handle,
      'bio': _bio,
    };
    return base64UrlEncode(utf8.encode(jsonEncode(data)));
  }

  /// Restores cryptographic identity and profile metadata from a backup token.
  Future<bool> restoreFromBackupToken(String token, {Store? store}) async {
    try {
      final raw = utf8.decode(base64Url.decode(token.trim()));
      final map = jsonDecode(raw) as Map<String, dynamic>;
      final restoredKeys = IdentityKeys.fromJson(
        map['keys'] as Map<String, dynamic>,
      );
      _keys = restoredKeys;
      final dn = map['displayName'] as String?;
      final h = map['handle'] as String?;
      final b = map['bio'] as String?;
      if (dn != null && dn.isNotEmpty) _displayName = dn;
      if (h != null && h.isNotEmpty) _handle = h;
      if (b != null) _bio = b;
      _initialized = true;
      if (_secureStorage != null) {
        await _secureStorage.write(
          key: _kIdentityStorageKey,
          value: jsonEncode(_keys!.toJson()),
        );
      }
      notifyListeners();
      return true;
    } catch (_) {
      return false;
    }
  }

  /// Generates a 12-word recovery phrase and switches this device's identity
  /// to the deterministic keys derived from it (or recovers from an existing phrase).
  Future<bool> restoreFromSeedPhrase(String phrase, {Store? store}) async {
    final norm = SeedPhrase.normalize(phrase);
    if (norm.split(' ').length < 12) return false;
    _keys = await SeedPhrase.deriveKeys(norm);
    _initialized = true;
    final shortId = _keys!.userId.substring(0, _keys!.userId.length.clamp(0, 6));
    _displayName = 'Mesh ${shortId.substring(0, shortId.length.clamp(0, 4))}';
    _handle = '@mesh_${shortId.toLowerCase()}';
    if (_secureStorage != null) {
      await _secureStorage.write(
        key: _kIdentityStorageKey,
        value: jsonEncode(_keys!.toJson()),
      );
    }
    notifyListeners();
    return true;
  }

  /// Encrypts the current identity with [password] and uploads it to [relay].
  Future<bool> backupToCloudVault({
    required Relay relay,
    required String password,
  }) async {
    if (!relay.isConfigured || _keys == null || password.isEmpty) return false;
    final sealed = await SeedPhrase.sealVault(
      username: _handle,
      password: password,
      plaintextToken: exportBackupToken(),
    );
    return relay.putVault(_handle, sealed);
  }

  /// Downloads and decrypts an account from [relay] using [username] + [password].
  Future<bool> loginWithCloudVault({
    required Relay relay,
    required String username,
    required String password,
    Store? store,
  }) async {
    if (!relay.isConfigured || username.trim().isEmpty || password.isEmpty) {
      return false;
    }
    final handleKey = username.trim().startsWith('@')
        ? username.trim()
        : '@${username.trim()}';
    final sealed = await relay.getVault(handleKey);
    if (sealed == null) return false;
    final token = await SeedPhrase.openVault(
      username: handleKey,
      password: password,
      sealedJson: sealed,
    );
    if (token == null) return false;
    return restoreFromBackupToken(token, store: store);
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
