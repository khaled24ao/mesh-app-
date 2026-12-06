import 'package:flutter/material.dart';

import '../data/store.dart';
import '../net/network_mode_controller.dart';
import '../net/relay_sync_service.dart';
import 'chats_controller.dart';
import 'feed_controller.dart';
import 'identity_controller.dart';
import 'nearby_controller.dart';
import 'settings_controller.dart';
import 'voice_controller.dart';

/// InheritedNotifier that exposes [SettingsController] (and M1–M6 controllers)
/// to the widget tree.
class AppScope extends InheritedNotifier<SettingsController> {
  const AppScope({
    super.key,
    required SettingsController settings,
    this.store,
    this.identity,
    this.feed,
    this.chats,
    this.networkMode,
    this.nearby,
    this.voice,
    this.relaySync,
    required super.child,
  }) : super(notifier: settings);

  final Store? store;
  final IdentityController? identity;
  final FeedController? feed;
  final ChatsController? chats;
  final NetworkModeController? networkMode;
  final NearbyController? nearby;
  final VoiceController? voice;
  final RelaySyncService? relaySync;

  // --------------- Settings ---------------

  static SettingsController settingsOf(BuildContext context) {
    final scope = context.dependOnInheritedWidgetOfExactType<AppScope>();
    assert(scope != null, 'No AppScope found in widget tree');
    return scope!.notifier!;
  }

  /// Non-rebuilding access (for callbacks, not build methods).
  static SettingsController readSettings(BuildContext context) {
    final scope = context.getInheritedWidgetOfExactType<AppScope>();
    assert(scope != null, 'No AppScope found in widget tree');
    return scope!.notifier!;
  }

  // --------------- M1 / M2 controllers ---------------

  static Store? storeOf(BuildContext context) {
    final scope = context.dependOnInheritedWidgetOfExactType<AppScope>();
    return scope?.store;
  }

  static IdentityController? identityOf(BuildContext context) {
    final scope = context.dependOnInheritedWidgetOfExactType<AppScope>();
    return scope?.identity;
  }

  static FeedController? feedOf(BuildContext context) {
    final scope = context.dependOnInheritedWidgetOfExactType<AppScope>();
    return scope?.feed;
  }

  static ChatsController? chatsOf(BuildContext context) {
    final scope = context.dependOnInheritedWidgetOfExactType<AppScope>();
    return scope?.chats;
  }

  static NetworkModeController? networkModeOf(BuildContext context) {
    final scope = context.dependOnInheritedWidgetOfExactType<AppScope>();
    return scope?.networkMode;
  }

  static NearbyController? nearbyOf(BuildContext context) {
    final scope = context.dependOnInheritedWidgetOfExactType<AppScope>();
    return scope?.nearby;
  }

  static VoiceController? voiceOf(BuildContext context) {
    final scope = context.dependOnInheritedWidgetOfExactType<AppScope>();
    return scope?.voice;
  }

  static RelaySyncService? relaySyncOf(BuildContext context) {
    final scope = context.dependOnInheritedWidgetOfExactType<AppScope>();
    return scope?.relaySync;
  }

  @override
  bool updateShouldNotify(covariant AppScope oldWidget) {
    return notifier != oldWidget.notifier ||
        store != oldWidget.store ||
        identity != oldWidget.identity ||
        feed != oldWidget.feed ||
        chats != oldWidget.chats ||
        networkMode != oldWidget.networkMode ||
        nearby != oldWidget.nearby ||
        voice != oldWidget.voice ||
        relaySync != oldWidget.relaySync;
  }
}
