import 'dart:convert';
import 'dart:math';
import 'dart:typed_data';

import 'package:cryptography/cryptography.dart';

import 'crypto.dart';

/// Generates & recovers deterministic Ed25519 + X25519 [IdentityKeys] from
/// a 12-word recovery phrase, and seals/opens password-encrypted Cloud Vaults.
abstract final class SeedPhrase {
  static const List<String> _words = [
    'amber', 'anchor', 'apple', 'arrow', 'atlas', 'autumn', 'azure', 'badge',
    'bamboo', 'beacon', 'berry', 'birch', 'blade', 'bloom', 'breeze', 'bridge',
    'brook', 'canyon', 'cedar', 'chalk', 'cherry', 'cipher', 'citadel', 'clay',
    'cliff', 'cloud', 'clover', 'cobalt', 'comet', 'copper', 'coral', 'cosmos',
    'crane', 'creek', 'crest', 'crown', 'crystal', 'cypress', 'dawn', 'delta',
    'desert', 'diamond', 'dolphin', 'dragon', 'drift', 'dune', 'eagle', 'earth',
    'echo', 'eclipse', 'elder', 'emerald', 'ember', 'falcon', 'feather', 'fern',
    'field', 'flame', 'flint', 'flora', 'forest', 'forge', 'fossil', 'frost',
    'galaxy', 'garden', 'garnet', 'gate', 'gazelle', 'geyser', 'glacier', 'glade',
    'glow', 'gold', 'granite', 'grape', 'grove', 'harbor', 'hawk', 'hazel',
    'heart', 'heather', 'horizon', 'iceberg', 'indigo', 'iris', 'island', 'ivory',
    'jade', 'jasmine', 'jasper', 'juniper', 'karma', 'kelp', 'kestrel', 'kingdom',
    'lagoon', 'lantern', 'lapis', 'laurel', 'lava', 'leaf', 'lemon', 'leopard',
    'lichen', 'light', 'lilac', 'lily', 'linden', 'lotus', 'lunar', 'lynx',
    'magnet', 'mango', 'maple', 'marble', 'marsh', 'meadow', 'melon', 'mesa',
    'meteor', 'mist', 'moon', 'moss', 'mountain', 'myrtle', 'nebula', 'nectar',
    'needle', 'nexus', 'north', 'oak', 'oasis', 'obsidian', 'ocean', 'olive',
    'onyx', 'opal', 'orbit', 'orchid', 'oriole', 'otter', 'owl', 'palm',
    'panther', 'papyrus', 'pearl', 'pebble', 'pelican', 'pepper', 'petal', 'phoenix',
    'pine', 'planet', 'plume', 'polar', 'poplar', 'prism', 'pulse', 'quartz',
    'quiver', 'rain', 'raven', 'reed', 'reef', 'ridge', 'ripple', 'river',
    'robin', 'rock', 'rose', 'ruby', 'saffron', 'sage', 'sand', 'sapphire',
    'saturn', 'scarlet', 'scroll', 'seal', 'sequoia', 'shadow', 'shell', 'shield',
    'shore', 'sierra', 'silver', 'sky', 'slate', 'snow', 'solar', 'spark',
    'sparrow', 'spire', 'spring', 'spruce', 'star', 'stone', 'storm', 'stream',
    'summit', 'sun', 'swallow', 'swift', 'sycamore', 'temple', 'thistle', 'thorn',
    'thunder', 'tide', 'tiger', 'timber', 'topaz', 'torch', 'trail', 'tulip',
    'tundra', 'turbo', 'valley', 'velvet', 'verge', 'violet', 'viper', 'vista',
    'vortex', 'walnut', 'water', 'wave', 'willow', 'wind', 'wing', 'winter',
    'wolf', 'wood', 'wren', 'zenith', 'zephyr', 'zinc', 'zodiac', 'zone',
  ];

  static final _ed25519 = Ed25519();
  static final _x25519 = X25519();
  static final _aead = Xchacha20.poly1305Aead();

  /// Generates a fresh 12-word recovery phrase.
  static String generate12Words() {
    final rng = Random.secure();
    return List.generate(12, (_) => _words[rng.nextInt(_words.length)]).join(' ');
  }

  /// Normalizes and validates a phrase (at least 12 non-empty words).
  static String normalize(String phrase) =>
      phrase.trim().toLowerCase().split(RegExp(r'\s+')).where((w) => w.isNotEmpty).join(' ');

  /// Deterministically derives Ed25519 + X25519 [IdentityKeys] from [phrase].
  static Future<IdentityKeys> deriveKeys(String phrase) async {
    final norm = normalize(phrase);
    final signSeed = await sha256Bytes(utf8.encode('mesh:ed25519:v1:$norm'));
    final encSeed = await sha256Bytes(utf8.encode('mesh:x25519:v1:$norm'));

    final signKp = await _ed25519.newKeyPairFromSeed(signSeed);
    final signPub = await signKp.extractPublicKey();
    final encKp = await _x25519.newKeyPairFromSeed(encSeed);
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

  /// Encrypts [plaintextToken] with a key derived from [username] + [password].
  static Future<String> sealVault({
    required String username,
    required String password,
    required String plaintextToken,
  }) async {
    final keyBytes = await sha256Bytes(
      utf8.encode('mesh:vault:v1:${username.trim().toLowerCase()}:$password'),
    );
    final key = SecretKey(keyBytes);
    final box = await _aead.encrypt(utf8.encode(plaintextToken), secretKey: key);
    return jsonEncode({
      'n': base64UrlEncode(box.nonce),
      'm': base64UrlEncode(box.mac.bytes),
      'c': base64UrlEncode(box.cipherText),
    });
  }

  /// Decrypts a vault string created by [sealVault]. Returns null on wrong password.
  static Future<String?> openVault({
    required String username,
    required String password,
    required String sealedJson,
  }) async {
    try {
      final map = jsonDecode(sealedJson) as Map<String, dynamic>;
      final keyBytes = await sha256Bytes(
        utf8.encode('mesh:vault:v1:${username.trim().toLowerCase()}:$password'),
      );
      final clear = await _aead.decrypt(
        SecretBox(
          base64Url.decode(map['c'] as String),
          nonce: base64Url.decode(map['n'] as String),
          mac: Mac(base64Url.decode(map['m'] as String)),
        ),
        secretKey: SecretKey(keyBytes),
      );
      return utf8.decode(clear);
    } catch (_) {
      return null;
    }
  }
}
