import 'dart:async';

/// High-level internet connectivity state.
enum ConnectivityState {
  none,
  wifi,
  cellular,
  other,
}

extension ConnectivityStateX on ConnectivityState {
  bool get hasInternet => this != ConnectivityState.none;
  bool get isMetered => this == ConnectivityState.cellular;
}

/// Abstracts platform connectivity checks so core logic stays pure & testable.
abstract class ConnectivityMonitor {
  ConnectivityState get currentState;
  Stream<ConnectivityState> get onStateChanged;
  Future<ConnectivityState> checkNow();
  void dispose();
}

/// Controllable in-memory [ConnectivityMonitor] for tests & offline previews.
class MockConnectivityMonitor implements ConnectivityMonitor {
  MockConnectivityMonitor({
    ConnectivityState initialState = ConnectivityState.none,
  }) : _state = initialState;

  ConnectivityState _state;
  final StreamController<ConnectivityState> _controller =
      StreamController<ConnectivityState>.broadcast();

  @override
  ConnectivityState get currentState => _state;

  @override
  Stream<ConnectivityState> get onStateChanged => _controller.stream;

  @override
  Future<ConnectivityState> checkNow() async => _state;

  void setState(ConnectivityState next) {
    if (_state == next) return;
    _state = next;
    if (!_controller.isClosed) {
      _controller.add(next);
    }
  }

  @override
  void dispose() {
    _controller.close();
  }
}
