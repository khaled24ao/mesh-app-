import 'package:flutter/material.dart';

import '../data/store.dart';
import 'chats_controller.dart';
import 'feed_controller.dart';
import 'identity_controller.dart';
import 'settings_controller.dart';

/// InheritedNotifier that exposes [SettingsController] (and M1 controllers)
/// to the widget tree.
class AppScope extends InheritedNotifier<SettingsController> {
  const AppScope({
    super.key,
    required SettingsController settings,
    this.store,
    this.identity,
    this.feed,
    this.chats,
    required super.child,
  }) : super(notifier: settings);

  final Store? store;
  final IdentityController? identity;
  final FeedController? feed;
  final ChatsController? chats;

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

  // --------------- M1 controllers ---------------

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

  @override
  bool updateShouldNotify(covariant AppScope oldWidget) {
    return notifier != oldWidget.notifier ||
        store != oldWidget.store ||
        identity != oldWidget.identity ||
        feed != oldWidget.feed ||
        chats != oldWidget.chats;
  }
}
