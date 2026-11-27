import 'dart:async';

import 'package:flutter/foundation.dart';

import '../app/settings_controller.dart';
import 'connectivity_monitor.dart';
import 'relay.dart';

/// Coordinates hybrid offline-first networking:
/// - Local mesh sharing is governed by [SettingsController.shareWithNearby].
/// - Internet / [Relay] usage is governed by [SettingsController.networkMode],
///   [SettingsController.allowMobileData], [ConnectivityMonitor], and per-session
///   user approval when in [NetworkMode.askWhenInternetAvailable].
class NetworkModeController extends ChangeNotifier {
  NetworkModeController({
    required this._settings,
    required this._connectivity,
    this._relay = const NullRelay(),
  }) {
    _connectivityState = _connectivity.currentState;
    _settings.addListener(_onSettingsChanged);
    _sub = _connectivity.onStateChanged.listen(_onConnectivityChanged);
  }

  final SettingsController _settings;
  final ConnectivityMonitor _connectivity;
  final Relay _relay;
  StreamSubscription<ConnectivityState>? _sub;

  late ConnectivityState _connectivityState;
  bool? _sessionOnlineApproved;

  ConnectivityState get connectivityState => _connectivityState;
  NetworkMode get mode => _settings.networkMode;
  bool get allowMobileData => _settings.allowMobileData;
  bool get isLocalMeshActive => _settings.shareWithNearby;
  bool get isRelayConfigured => _relay.isConfigured;

  /// Whether the device currently has usable internet under the mobile-data policy.
  bool get hasPermittedConnectivity {
    if (!_connectivityState.hasInternet) return false;
    if (_connectivityState.isMetered && !_settings.allowMobileData) {
      return false;
    }
    return true;
  }

  /// Whether the UI should ask the user if they want to use internet now.
  bool get shouldPromptForInternet {
    if (_settings.networkMode != NetworkMode.askWhenInternetAvailable) {
      return false;
    }
    if (!hasPermittedConnectivity) return false;
    return _sessionOnlineApproved == null;
  }

  /// Whether internet (and relay sync) is currently allowed.
  bool get isOnlineAllowed {
    if (!hasPermittedConnectivity) return false;
    switch (_settings.networkMode) {
      case NetworkMode.offlineOnly:
        return false;
      case NetworkMode.askWhenInternetAvailable:
        return _sessionOnlineApproved == true;
      case NetworkMode.useInternetAutomatically:
        return true;
    }
  }

  bool get canUseRelay => isOnlineAllowed && _relay.isConfigured;

  void approveOnlineSession() {
    _sessionOnlineApproved = true;
    notifyListeners();
  }

  void declineOnlineSession() {
    _sessionOnlineApproved = false;
    notifyListeners();
  }

  void resetOnlinePrompt() {
    _sessionOnlineApproved = null;
    notifyListeners();
  }

  void _onSettingsChanged() {
    notifyListeners();
  }

  void _onConnectivityChanged(ConnectivityState next) {
    if (_connectivityState == next) return;
    _connectivityState = next;
    // Reset session approval when connectivity drops or changes.
    if (!next.hasInternet) {
      _sessionOnlineApproved = null;
    }
    notifyListeners();
  }

  @override
  void dispose() {
    _settings.removeListener(_onSettingsChanged);
    _sub?.cancel();
    super.dispose();
  }
}
