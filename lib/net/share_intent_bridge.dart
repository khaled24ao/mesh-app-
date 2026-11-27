import 'dart:async';

import 'package:flutter/services.dart';

class SharedMediaItem {
  const SharedMediaItem({
    required this.path,
    required this.mimeType,
    this.caption = '',
  });

  final String path;
  final String mimeType;
  final String caption;

  bool get isVideo => mimeType.startsWith('video/');
}

/// Receives media shared from other Android apps (`ACTION_SEND`) into Mesh.
class ShareIntentBridge {
  ShareIntentBridge({
    MethodChannel? methodChannel,
    EventChannel? eventChannel,
  })  : _method = methodChannel ?? const MethodChannel(_methodChannelName),
        _events = eventChannel ?? const EventChannel(_eventChannelName);

  static const _methodChannelName = 'com.example.mesh_app/share_intent';
  static const _eventChannelName = 'com.example.mesh_app/share_intent_events';

  final MethodChannel _method;
  final EventChannel _events;
  final StreamController<SharedMediaItem> _controller =
      StreamController<SharedMediaItem>.broadcast();
  StreamSubscription<dynamic>? _sub;

  Stream<SharedMediaItem> get onShared => _controller.stream;

  void startListening() {
    _sub ??= _events.receiveBroadcastStream().listen(
      (dynamic raw) {
        final item = _parse(raw);
        if (item != null && !_controller.isClosed) {
          _controller.add(item);
        }
      },
      onError: (_) {},
    );
  }

  Future<SharedMediaItem?> consumeInitialShare() async {
    try {
      final raw = await _method.invokeMethod<dynamic>('consumeInitialShare');
      return _parse(raw);
    } on MissingPluginException {
      return null;
    } on PlatformException {
      return null;
    }
  }

  static SharedMediaItem? _parse(dynamic raw) {
    if (raw is! Map) return null;
    final path = raw['path']?.toString() ?? '';
    final mime = raw['mimeType']?.toString() ?? '';
    if (path.isEmpty || mime.isEmpty) return null;
    return SharedMediaItem(
      path: path,
      mimeType: mime,
      caption: raw['caption']?.toString() ?? '',
    );
  }

  Future<void> dispose() async {
    await _sub?.cancel();
    _sub = null;
    await _controller.close();
  }
}
