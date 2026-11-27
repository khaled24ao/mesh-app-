import 'dart:async';

import 'package:flutter/services.dart';

import 'connectivity_monitor.dart';

/// Real Android [ConnectivityMonitor] backed by `ConnectivityManager.NetworkCallback`.
class AndroidConnectivityMonitor implements ConnectivityMonitor {
  AndroidConnectivityMonitor({
    MethodChannel? methodChannel,
    EventChannel? eventChannel,
  })  : _method = methodChannel ?? const MethodChannel(_methodChannelName),
        _events = eventChannel ?? const EventChannel(_eventChannelName) {
    _sub = _events.receiveBroadcastStream().listen(
      (dynamic raw) {
        final next = _parseState(raw);
        if (next != _state) {
          _state = next;
          if (!_controller.isClosed) _controller.add(next);
        }
      },
      onError: (_) {},
    );
  }

  static const _methodChannelName = 'com.example.mesh_app/connectivity';
  static const _eventChannelName = 'com.example.mesh_app/connectivity_events';

  final MethodChannel _method;
  final EventChannel _events;
  final StreamController<ConnectivityState> _controller =
      StreamController<ConnectivityState>.broadcast();
  StreamSubscription<dynamic>? _sub;
  ConnectivityState _state = ConnectivityState.none;

  @override
  ConnectivityState get currentState => _state;

  @override
  Stream<ConnectivityState> get onStateChanged => _controller.stream;

  @override
  Future<ConnectivityState> checkNow() async {
    try {
      final raw = await _method.invokeMethod<String>('checkNow');
      final next = _parseState(raw);
      if (next != _state) {
        _state = next;
        if (!_controller.isClosed) _controller.add(next);
      }
      return _state;
    } on MissingPluginException {
      return _state;
    } on PlatformException {
      return _state;
    }
  }

  Future<void> showOnlinePromptNotification({
    required String title,
    required String body,
  }) async {
    try {
      await _method.invokeMethod<void>('showOnlinePromptNotification', {
        'title': title,
        'body': body,
      });
    } on MissingPluginException {
      // No-op in tests/web.
    } on PlatformException {
      // Ignore.
    }
  }

  Future<void> dismissOnlinePromptNotification() async {
    try {
      await _method.invokeMethod<void>('dismissOnlinePromptNotification');
    } on MissingPluginException {
      // No-op.
    } on PlatformException {
      // Ignore.
    }
  }

  static ConnectivityState _parseState(dynamic raw) {
    switch (raw?.toString()) {
      case 'wifi':
        return ConnectivityState.wifi;
      case 'cellular':
        return ConnectivityState.cellular;
      case 'other':
        return ConnectivityState.other;
      default:
        return ConnectivityState.none;
    }
  }

  @override
  void dispose() {
    _sub?.cancel();
    _controller.close();
  }
}
