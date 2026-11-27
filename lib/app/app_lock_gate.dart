import 'package:flutter/material.dart';
import 'package:phosphoricons_flutter/phosphoricons_flutter.dart';

import '../core/theme.dart';
import '../l10n/app_localizations.dart';
import 'app_scope.dart';

/// Gates the app behind a 4-digit PIN screen when [SettingsController.hasAppLock]
/// is enabled. When disabled, renders [child] directly with zero overhead.
class AppLockGate extends StatefulWidget {
  const AppLockGate({super.key, required this.child});

  final Widget child;

  @override
  State<AppLockGate> createState() => _AppLockGateState();
}

class _AppLockGateState extends State<AppLockGate> {
  final _pinCtrl = TextEditingController();
  bool _unlocked = false;
  bool _wrong = false;

  @override
  void dispose() {
    _pinCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final settings = AppScope.settingsOf(context);
    if (!settings.hasAppLock || _unlocked) {
      return widget.child;
    }

    final s = S.of(context);
    return Scaffold(
      backgroundColor: AppColors.ink,
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.xl),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Icon(
                PhosphorIconsFill.lockKey,
                size: 48,
                color: AppColors.accent,
              ),
              const SizedBox(height: AppSpacing.lg),
              Text(s.appLockEnterPin, style: AppText.itemTitle),
              const SizedBox(height: AppSpacing.md),
              TextField(
                key: const Key('app_lock_pin_input'),
                controller: _pinCtrl,
                keyboardType: TextInputType.number,
                obscureText: true,
                textAlign: TextAlign.center,
                style: AppText.itemTitle,
                onSubmitted: (_) => _tryUnlock(),
              ),
              if (_wrong) ...[
                const SizedBox(height: AppSpacing.sm),
                Text(
                  s.appLockWrongPin,
                  style: AppText.caption.copyWith(color: AppColors.alert),
                ),
              ],
              const SizedBox(height: AppSpacing.lg),
              ElevatedButton(
                key: const Key('app_lock_unlock_btn'),
                onPressed: _tryUnlock,
                child: Text(s.appLockTitle),
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _tryUnlock() {
    final settings = AppScope.settingsOf(context);
    if (settings.verifyAppLockPin(_pinCtrl.text)) {
      setState(() {
        _unlocked = true;
        _wrong = false;
      });
    } else {
      setState(() => _wrong = true);
    }
  }
}
