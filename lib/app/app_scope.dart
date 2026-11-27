import 'package:flutter/material.dart';
import 'settings_controller.dart';

/// InheritedNotifier that exposes [SettingsController] to the widget tree.
/// More controllers will be added in later milestones.
class AppScope extends InheritedNotifier<SettingsController> {
  const AppScope({
    super.key,
    required SettingsController settings,
    required super.child,
  }) : super(notifier: settings);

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
}
