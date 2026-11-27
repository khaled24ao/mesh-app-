import 'dart:typed_data';

const _alphabet = 'abcdefghijklmnopqrstuvwxyz234567';

/// Encodes [bytes] to lowercase RFC 4648 Base32 without padding.
String base32Encode(List<int> bytes) {
  if (bytes.isEmpty) return '';
  final out = StringBuffer();
  var buffer = 0;
  var bitsLeft = 0;
  for (final b in bytes) {
    buffer = (buffer << 8) | (b & 0xff);
    bitsLeft += 8;
    while (bitsLeft >= 5) {
      bitsLeft -= 5;
      out.write(_alphabet[(buffer >> bitsLeft) & 0x1f]);
    }
  }
  if (bitsLeft > 0) {
    out.write(_alphabet[(buffer << (5 - bitsLeft)) & 0x1f]);
  }
  return out.toString();
}

/// Decodes unpadded lowercase/uppercase Base32 to bytes.
Uint8List base32Decode(String input) {
  final clean = input.trim().toLowerCase().replaceAll('=', '');
  if (clean.isEmpty) return Uint8List(0);
  final out = <int>[];
  var buffer = 0;
  var bitsLeft = 0;
  for (var i = 0; i < clean.length; i++) {
    final idx = _alphabet.indexOf(clean[i]);
    if (idx < 0) {
      throw FormatException('Invalid base32 character: ${clean[i]}');
    }
    buffer = (buffer << 5) | idx;
    bitsLeft += 5;
    if (bitsLeft >= 8) {
      bitsLeft -= 8;
      out.add((buffer >> bitsLeft) & 0xff);
    }
  }
  return Uint8List.fromList(out);
}
