import 'dart:typed_data';

import 'package:cryptography/cryptography.dart';

/// Pure Dart transport session cipher using X25519 key agreement +
/// XChaCha20-Poly1305 AEAD for encrypting sync frames over untrusted local links.
class TransportCipher {
  TransportCipher._(this._sharedKey);

  final SecretKey _sharedKey;
  static final _x25519 = X25519();
  static final _aead = Xchacha20.poly1305Aead();

  /// Derives a symmetric session key from our X25519 keypair and the peer's
  /// 32-byte X25519 public key.
  static Future<TransportCipher> fromKeyAgreement({
    required SimpleKeyPair myEncKeyPair,
    required List<int> peerEncPublicKey,
  }) async {
    final shared = await _x25519.sharedSecretKey(
      keyPair: myEncKeyPair,
      remotePublicKey: SimplePublicKey(
        peerEncPublicKey,
        type: KeyPairType.x25519,
      ),
    );
    return TransportCipher._(shared);
  }

  /// Encrypts [plaintext] into `[24-byte nonce][ciphertext][16-byte MAC]`.
  Future<Uint8List> encryptFrame(Uint8List plaintext) async {
    final nonce = _aead.newNonce();
    final box = await _aead.encrypt(
      plaintext,
      secretKey: _sharedKey,
      nonce: nonce,
    );
    return Uint8List.fromList([
      ...box.nonce,
      ...box.cipherText,
      ...box.mac.bytes,
    ]);
  }

  /// Decrypts a frame produced by [encryptFrame]. Throws on tampered MAC.
  Future<Uint8List> decryptFrame(Uint8List sealed) async {
    const nonceLen = 24;
    const macLen = 16;
    if (sealed.length < nonceLen + macLen) {
      throw const FormatException('Encrypted transport frame too short');
    }
    final nonce = sealed.sublist(0, nonceLen);
    final macBytes = sealed.sublist(sealed.length - macLen);
    final cipherText = sealed.sublist(nonceLen, sealed.length - macLen);
    final clear = await _aead.decrypt(
      SecretBox(cipherText, nonce: nonce, mac: Mac(macBytes)),
      secretKey: _sharedKey,
    );
    return Uint8List.fromList(clear);
  }
}
