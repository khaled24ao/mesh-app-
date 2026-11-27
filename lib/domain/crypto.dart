import 'dart:convert';
import 'dart:typed_data';

import 'package:cryptography/cryptography.dart';

import 'base32.dart';

final Ed25519 _ed25519 = Ed25519();
final X25519 _x25519 = X25519();
final Sha256 _sha256 = Sha256();
final Xchacha20 _xchacha = Xchacha20.poly1305Aead();
final Hkdf _hkdf = Hkdf(hmac: Hmac.sha256(), outputLength: 32);

/// Computes SHA-256 digest bytes.
Future<Uint8List> sha256Bytes(List<int> data) async {
  final hash = await _sha256.hash(data);
  return Uint8List.fromList(hash.bytes);
}

/// Computes lowercase hex SHA-256 digest.
Future<String> sha256Hex(List<int> data) async {
  final bytes = await sha256Bytes(data);
  final sb = StringBuffer();
  for (final b in bytes) {
    sb.write(b.toRadixString(16).padLeft(2, '0'));
  }
  return sb.toString();
}

/// Derives the 20-char Base32 userId from an Ed25519 public key.
Future<String> deriveUserId(List<int> ed25519PublicKey) async {
  final digest = await sha256Bytes(ed25519PublicKey);
  return base32Encode(digest).substring(0, 20);
}

/// On-device identity key material (Ed25519 signing + X25519 encryption).
/// Never log private key bytes.
class IdentityKeys {
  const IdentityKeys({
    required this.userId,
    required this.signPublicKey,
    required this.signSeed,
    required this.encPublicKey,
    required this.encPrivateKey,
  });

  final String userId;
  final Uint8List signPublicKey;
  final Uint8List signSeed;
  final Uint8List encPublicKey;
  final Uint8List encPrivateKey;

  SimpleKeyPairData toSignKeyPair() => SimpleKeyPairData(
        signSeed,
        publicKey: SimplePublicKey(signPublicKey, type: KeyPairType.ed25519),
        type: KeyPairType.ed25519,
      );

  SimpleKeyPairData toEncKeyPair() => SimpleKeyPairData(
        encPrivateKey,
        publicKey: SimplePublicKey(encPublicKey, type: KeyPairType.x25519),
        type: KeyPairType.x25519,
      );

  Map<String, dynamic> toJson() => {
        'userId': userId,
        'signPub': base64Encode(signPublicKey),
        'signSeed': base64Encode(signSeed),
        'encPub': base64Encode(encPublicKey),
        'encPriv': base64Encode(encPrivateKey),
      };

  factory IdentityKeys.fromJson(Map<String, dynamic> json) => IdentityKeys(
        userId: json['userId'] as String,
        signPublicKey: base64Decode(json['signPub'] as String),
        signSeed: base64Decode(json['signSeed'] as String),
        encPublicKey: base64Decode(json['encPub'] as String),
        encPrivateKey: base64Decode(json['encPriv'] as String),
      );
}

/// Generates a fresh Ed25519 + X25519 identity.
Future<IdentityKeys> generateIdentityKeys() async {
  final signKp = await _ed25519.newKeyPair();
  final signPub = await signKp.extractPublicKey();
  final signSeed = await signKp.extractPrivateKeyBytes();

  final encKp = await _x25519.newKeyPair();
  final encPub = await encKp.extractPublicKey();
  final encPriv = await encKp.extractPrivateKeyBytes();

  final userId = await deriveUserId(signPub.bytes);

  return IdentityKeys(
    userId: userId,
    signPublicKey: Uint8List.fromList(signPub.bytes),
    signSeed: Uint8List.fromList(signSeed),
    encPublicKey: Uint8List.fromList(encPub.bytes),
    encPrivateKey: Uint8List.fromList(encPriv),
  );
}

/// Signs [message] with Ed25519.
Future<Uint8List> signMessage(IdentityKeys keys, List<int> message) async {
  final sig = await _ed25519.sign(message, keyPair: keys.toSignKeyPair());
  return Uint8List.fromList(sig.bytes);
}

/// Verifies an Ed25519 signature.
Future<bool> verifyMessageSignature({
  required List<int> publicKeyBytes,
  required List<int> message,
  required List<int> signatureBytes,
}) async {
  if (publicKeyBytes.length != 32 || signatureBytes.length != 64) {
    return false;
  }
  return _ed25519.verify(
    message,
    signature: Signature(
      signatureBytes,
      publicKey: SimplePublicKey(publicKeyBytes, type: KeyPairType.ed25519),
    ),
  );
}

/// Encrypts a DM payload for [recipientEncPublicKey] using an ephemeral X25519
/// keypair, HKDF-SHA256, and XChaCha20-Poly1305.
/// Wire layout: ephemPub(32) || nonce(24) || mac(16) || cipherText(N).
Future<Uint8List> sealDm({
  required List<int> recipientEncPublicKey,
  required List<int> plaintext,
}) async {
  if (recipientEncPublicKey.length != 32) {
    throw ArgumentError('Invalid X25519 public key length');
  }
  final ephemKp = await _x25519.newKeyPair();
  final ephemPub = await ephemKp.extractPublicKey();

  final shared = await _x25519.sharedSecretKey(
    keyPair: ephemKp,
    remotePublicKey:
        SimplePublicKey(recipientEncPublicKey, type: KeyPairType.x25519),
  );
  final derived = await _hkdf.deriveKey(
    secretKey: shared,
    info: utf8.encode('mesh-dm-v1'),
    nonce: ephemPub.bytes,
  );
  final secretBox = await _xchacha.encrypt(plaintext, secretKey: derived);

  final out = BytesBuilder(copy: false)
    ..add(ephemPub.bytes)
    ..add(secretBox.nonce)
    ..add(secretBox.mac.bytes)
    ..add(secretBox.cipherText);
  return out.toBytes();
}

/// Decrypts a DM sealed box produced by [sealDm].
Future<Uint8List> openDm({
  required IdentityKeys recipientKeys,
  required List<int> sealedBox,
}) async {
  const headerLen = 32 + 24 + 16; // ephemPub + nonce + mac
  if (sealedBox.length < headerLen) {
    throw ArgumentError('Sealed box too short');
  }
  final ephemPubBytes = sealedBox.sublist(0, 32);
  final nonce = sealedBox.sublist(32, 56);
  final macBytes = sealedBox.sublist(56, 72);
  final cipherText = sealedBox.sublist(72);

  final shared = await _x25519.sharedSecretKey(
    keyPair: recipientKeys.toEncKeyPair(),
    remotePublicKey: SimplePublicKey(ephemPubBytes, type: KeyPairType.x25519),
  );
  final derived = await _hkdf.deriveKey(
    secretKey: shared,
    info: utf8.encode('mesh-dm-v1'),
    nonce: ephemPubBytes,
  );
  final clear = await _xchacha.decrypt(
    SecretBox(cipherText, nonce: nonce, mac: Mac(macBytes)),
    secretKey: derived,
  );
  return Uint8List.fromList(clear);
}
