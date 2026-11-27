import 'package:flutter/services.dart';

/// Dart bridge to Android's `MeshForegroundService`
/// (`com.example.mesh_app/foreground_service`).
class MeshForegroundService {
  MeshForegroundService({MethodChannel? channel})
      : _channel = channel ?? const MethodChannel(_channelName);

  static const _channelName = 'com.example.mesh_app/foreground_service';

  final MethodChannel _channel;

  Future<bool> start({
    String title = 'Mesh',
    String text = 'Syncing with nearby peers',
  }) async {
    try {
      return await _channel.invokeMethod<bool>('start', {
            'title': title,
            'text': text,
          }) ??
          false;
    } on MissingPluginException {
      return false;
    } on PlatformException {
      return false;
    }
  }

  Future<bool> update({
    required String title,
    required String text,
  }) async {
    try {
      return await _channel.invokeMethod<bool>('update', {
            'title': title,
            'text': text,
          }) ??
          false;
    } on MissingPluginException {
      return false;
    } on PlatformException {
      return false;
    }
  }

  Future<bool> stop() async {
    try {
      return await _channel.invokeMethod<bool>('stop') ?? false;
    } on MissingPluginException {
      return false;
    } on PlatformException {
      return false;
    }
  }

  Future<bool> isRunning() async {
    try {
      return await _channel.invokeMethod<bool>('isRunning') ?? false;
    } on MissingPluginException {
      return false;
    } on PlatformException {
      return false;
    }
  }
}
