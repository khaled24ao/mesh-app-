import 'package:flutter/services.dart';

/// Dart bridge for Android runtime permissions (`com.example.mesh_app/permissions`).
class AndroidPermissions {
  AndroidPermissions({MethodChannel? channel})
      : _channel = channel ?? const MethodChannel(_channelName);

  static const _channelName = 'com.example.mesh_app/permissions';
  final MethodChannel _channel;

  Future<bool> hasMeshPermissions() async {
    try {
      return await _channel.invokeMethod<bool>('hasMeshPermissions') ?? true;
    } on MissingPluginException {
      return true;
    } on PlatformException {
      return false;
    }
  }

  Future<bool> requestMeshPermissions() async {
    try {
      return await _channel.invokeMethod<bool>('requestMeshPermissions') ??
          true;
    } on MissingPluginException {
      return true;
    } on PlatformException {
      return false;
    }
  }

  Future<bool> hasAudioPermissions() async {
    try {
      return await _channel.invokeMethod<bool>('hasAudioPermissions') ?? true;
    } on MissingPluginException {
      return true;
    } on PlatformException {
      return false;
    }
  }

  Future<bool> requestAudioPermissions() async {
    try {
      return await _channel.invokeMethod<bool>('requestAudioPermissions') ??
          true;
    } on MissingPluginException {
      return true;
    } on PlatformException {
      return false;
    }
  }
}
