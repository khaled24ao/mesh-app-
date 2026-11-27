import 'dart:async';

import 'package:flutter/services.dart';

import 'voice_transport.dart';

export 'voice_engine_factory.dart';

/// Native Android [VoiceAudioEngine] backed by `AudioRecord` / `AudioTrack`
/// + IMA-ADPCM compression over `com.example.mesh_app/voice_audio`.
class NativeVoiceAudioEngine implements VoiceAudioEngine {
  NativeVoiceAudioEngine({
    MethodChannel? methodChannel,
    EventChannel? eventChannel,
  })  : _method = methodChannel ?? const MethodChannel(_methodChannelName),
        _events = eventChannel ?? const EventChannel(_eventChannelName);

  static const _methodChannelName = 'com.example.mesh_app/voice_audio';
  static const _eventChannelName = 'com.example.mesh_app/voice_audio_events';

  final MethodChannel _method;
  final EventChannel _events;

  final StreamController<Uint8List> _captureController =
      StreamController<Uint8List>.broadcast();
  StreamSubscription<dynamic>? _eventSub;

  @override
  Stream<Uint8List> get capturedFrames => _captureController.stream;

  @override
  Future<void> startCapture() async {
    _eventSub ??= _events.receiveBroadcastStream().listen(
      (dynamic raw) {
        if (raw is Uint8List && !_captureController.isClosed) {
          _captureController.add(raw);
        }
      },
      onError: (_) {},
    );

    try {
      await _method.invokeMethod<void>('startCapture');
    } on MissingPluginException {
      // No-op in unit tests / unsupported platforms.
    } on PlatformException {
      // Ignore audio hardware errors gracefully.
    }
  }

  @override
  Future<void> stopCapture() async {
    await _eventSub?.cancel();
    _eventSub = null;
    try {
      await _method.invokeMethod<void>('stopCapture');
    } on MissingPluginException {
      // No-op.
    } on PlatformException {
      // Ignore.
    }
  }

  @override
  Future<void> playFrame(Uint8List audioBytes) async {
    try {
      await _method.invokeMethod<void>('playFrame', {'bytes': audioBytes});
    } on MissingPluginException {
      // No-op.
    } on PlatformException {
      // Ignore.
    }
  }

  @override
  Future<void> setMuted(bool muted) async {
    try {
      await _method.invokeMethod<void>('setMuted', {'muted': muted});
    } on MissingPluginException {
      // No-op.
    } on PlatformException {
      // Ignore.
    }
  }

  @override
  Future<void> setSpeaker(bool speakerOn) async {
    try {
      await _method.invokeMethod<void>('setSpeaker', {'speakerOn': speakerOn});
    } on MissingPluginException {
      // No-op.
    } on PlatformException {
      // Ignore.
    }
  }

  @override
  Future<void> dispose() async {
    await stopCapture();
    if (!_captureController.isClosed) {
      await _captureController.close();
    }
  }
}
