import 'dart:convert';
import 'dart:typed_data';

/// Produces deterministic canonical JSON with recursively sorted map keys
/// and no extraneous whitespace.
String canonicalJsonEncode(Object? value) {
  final normalized = _normalize(value);
  return jsonEncode(normalized);
}

Uint8List canonicalJsonBytes(Object? value) {
  return Uint8List.fromList(utf8.encode(canonicalJsonEncode(value)));
}

Object? _normalize(Object? value) {
  if (value is Map) {
    final sortedKeys = value.keys.map((k) => k.toString()).toList()..sort();
    final result = <String, Object?>{};
    for (final k in sortedKeys) {
      result[k] = _normalize(value[k]);
    }
    return result;
  }
  if (value is List) {
    return value.map(_normalize).toList(growable: false);
  }
  return value;
}
