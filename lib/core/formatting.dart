// Number and count formatting utilities.
// Every number displayed in the UI must go through these functions.

enum DigitMode { western, arabicIndic, followLang }

const _arabicIndicDigits = '٠١٢٣٤٥٦٧٨٩';

/// Maps each ASCII digit in [input] to the target digit set.
String _mapDigits(String input, String targetDigits) {
  final buf = StringBuffer();
  for (var i = 0; i < input.length; i++) {
    final c = input.codeUnitAt(i);
    if (c >= 0x30 && c <= 0x39) {
      buf.write(targetDigits[c - 0x30]);
    } else {
      buf.writeCharCode(c);
    }
  }
  return buf.toString();
}

/// Format an integer with optional digit mapping.
/// If [digitMode] is [DigitMode.followLang], uses [languageCode] to decide.
String formatNumber(
  int number, {
  DigitMode digitMode = DigitMode.western,
  String languageCode = 'ar',
}) {
  final raw = number.toString();
  return _applyDigitMode(raw, digitMode, languageCode);
}

/// Format a double with [fractionDigits] decimal places.
String formatDouble(
  double number, {
  int fractionDigits = 1,
  DigitMode digitMode = DigitMode.western,
  String languageCode = 'ar',
}) {
  final raw = number.toStringAsFixed(fractionDigits);
  return _applyDigitMode(raw, digitMode, languageCode);
}

/// Format a count with K/M suffixes (e.g., 1.2K, 3.4M).
/// Always uses Western decimal point.
String formatCount(
  int count, {
  DigitMode digitMode = DigitMode.western,
  String languageCode = 'ar',
}) {
  String raw;
  if (count >= 1000000) {
    final m = count / 1000000;
    raw = '${m.toStringAsFixed(1)}M';
  } else if (count >= 1000) {
    final k = count / 1000;
    raw = '${k.toStringAsFixed(1)}K';
  } else {
    raw = count.toString();
  }
  return _applyDigitMode(raw, digitMode, languageCode);
}

String _applyDigitMode(String raw, DigitMode mode, String langCode) {
  switch (mode) {
    case DigitMode.western:
      return raw; // already Western
    case DigitMode.arabicIndic:
      return _mapDigits(raw, _arabicIndicDigits);
    case DigitMode.followLang:
      if (langCode == 'ar') {
        return _mapDigits(raw, _arabicIndicDigits);
      }
      return raw;
  }
}

/// Converts a string containing digits to the target digit mode.
/// Useful for durations like "0:42" or times like "9:41 م".
String applyDigits(
  String input, {
  DigitMode digitMode = DigitMode.western,
  String languageCode = 'ar',
}) {
  return _applyDigitMode(input, digitMode, languageCode);
}
