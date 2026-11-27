import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../core/formatting.dart';

/// Network usage policy for hybrid offline-first operation.
enum NetworkMode {
  offlineOnly,
  askWhenInternetAvailable,
  useInternetAutomatically,
}

/// Keys for SharedPreferences.
abstract final class _PrefKeys {
  static const locale = 'settings.locale'; // '', 'ar', 'en'
  static const digitMode = 'settings.digitMode'; // 0, 1, 2
  static const textScale = 'settings.textScale'; // 0, 1, 2, 3
  static const networkMode = 'settings.networkMode'; // 0, 1, 2
  static const allowMobileData = 'settings.allowMobileData'; // bool
  static const shareWithNearby = 'settings.shareWithNearby'; // bool
}

/// Text-scale presets: Small=0.9, Medium(default)=1.0, Large=1.15, XLarge=1.3.
const List<double> kTextScaleValues = [0.9, 1.0, 1.15, 1.3];

class SettingsController extends ChangeNotifier {
  SettingsController([this._prefs]) {
    _load();
  }

  final SharedPreferences? _prefs;

  // ---- Locale ----
  /// null = system, otherwise 'ar' or 'en'.
  Locale? _locale;
  Locale? get locale => _locale;

  void setLocale(String? languageCode) {
    if (languageCode == null || languageCode.isEmpty) {
      _locale = null;
      _prefs?.setString(_PrefKeys.locale, '');
    } else {
      _locale = Locale(languageCode);
      _prefs?.setString(_PrefKeys.locale, languageCode);
    }
    notifyListeners();
  }

  /// Resolve the effective locale.
  Locale resolveLocale(List<Locale>? systemLocales) {
    if (_locale != null) return _locale!;
    // Check system locale
    final sys = systemLocales?.firstOrNull;
    if (sys != null && (sys.languageCode == 'ar' || sys.languageCode == 'en')) {
      return Locale(sys.languageCode);
    }
    // Default to Arabic
    return const Locale('ar');
  }

  // ---- Digit mode ----
  DigitMode _digitMode = DigitMode.western;
  DigitMode get digitMode => _digitMode;

  void setDigitMode(DigitMode mode) {
    _digitMode = mode;
    _prefs?.setInt(_PrefKeys.digitMode, mode.index);
    notifyListeners();
  }

  // ---- Text scale ----
  int _textScaleIndex = 1; // Medium
  int get textScaleIndex => _textScaleIndex;
  double get textScaleFactor => kTextScaleValues[_textScaleIndex];

  void setTextScale(int index) {
    _textScaleIndex = index.clamp(0, kTextScaleValues.length - 1);
    _prefs?.setInt(_PrefKeys.textScale, _textScaleIndex);
    notifyListeners();
  }

  // ---- Network Mode ----
  NetworkMode _networkMode = NetworkMode.askWhenInternetAvailable;
  NetworkMode get networkMode => _networkMode;

  void setNetworkMode(NetworkMode mode) {
    if (_networkMode == mode) return;
    _networkMode = mode;
    _prefs?.setInt(_PrefKeys.networkMode, mode.index);
    notifyListeners();
  }

  bool _allowMobileData = false;
  bool get allowMobileData => _allowMobileData;

  void setAllowMobileData(bool value) {
    if (_allowMobileData == value) return;
    _allowMobileData = value;
    _prefs?.setBool(_PrefKeys.allowMobileData, value);
    notifyListeners();
  }

  bool _shareWithNearby = true;
  bool get shareWithNearby => _shareWithNearby;

  void setShareWithNearby(bool value) {
    if (_shareWithNearby == value) return;
    _shareWithNearby = value;
    _prefs?.setBool(_PrefKeys.shareWithNearby, value);
    notifyListeners();
  }

  /// Clear all persisted local settings/data.
  Future<void> clearAllData() async {
    await _prefs?.clear();
    _locale = null;
    _digitMode = DigitMode.western;
    _textScaleIndex = 1;
    _networkMode = NetworkMode.askWhenInternetAvailable;
    _allowMobileData = false;
    _shareWithNearby = true;
    notifyListeners();
  }

  // ---- Load from prefs ----
  void _load() {
    final prefs = _prefs;
    if (prefs == null) return;

    final locStr = prefs.getString(_PrefKeys.locale);
    if (locStr != null && locStr.isNotEmpty) {
      _locale = Locale(locStr);
    }

    final dm = prefs.getInt(_PrefKeys.digitMode);
    if (dm != null && dm >= 0 && dm < DigitMode.values.length) {
      _digitMode = DigitMode.values[dm];
    }

    final ts = prefs.getInt(_PrefKeys.textScale);
    if (ts != null && ts >= 0 && ts < kTextScaleValues.length) {
      _textScaleIndex = ts;
    }

    final nm = prefs.getInt(_PrefKeys.networkMode);
    if (nm != null && nm >= 0 && nm < NetworkMode.values.length) {
      _networkMode = NetworkMode.values[nm];
    }

    final amd = prefs.getBool(_PrefKeys.allowMobileData);
    if (amd != null) {
      _allowMobileData = amd;
    }

    final swn = prefs.getBool(_PrefKeys.shareWithNearby);
    if (swn != null) {
      _shareWithNearby = swn;
    }
  }
}
