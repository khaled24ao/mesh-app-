import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:phosphoricons_flutter/phosphoricons_flutter.dart';

import '../../app/app_scope.dart';
import '../../core/theme.dart';
import '../../domain/seed_phrase.dart';
import '../../l10n/app_localizations.dart';
import '../../net/relay.dart';
import '../../widgets/avatar.dart';

/// First-launch setup screen where the user sets their real name, handle,
/// optional avatar, or restores an existing identity from a backup token.
class OnboardingScreen extends StatefulWidget {
  const OnboardingScreen({super.key});

  @override
  State<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends State<OnboardingScreen> {
  final _nameCtrl = TextEditingController();
  final _handleCtrl = TextEditingController();
  final _bioCtrl = TextEditingController();
  final _passwordCtrl = TextEditingController();
  final _restoreCtrl = TextEditingController();
  final _loginUserCtrl = TextEditingController();
  final _loginPassCtrl = TextEditingController();
  final _picker = ImagePicker();
  Uint8List? _avatarBytes;
  bool _saving = false;
  bool _showRestore = false;
  bool _showCloudLogin = false;
  late final String _generatedPhrase;

  @override
  void initState() {
    super.initState();
    _generatedPhrase = SeedPhrase.generate12Words();
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    _handleCtrl.dispose();
    _bioCtrl.dispose();
    _passwordCtrl.dispose();
    _restoreCtrl.dispose();
    _loginUserCtrl.dispose();
    _loginPassCtrl.dispose();
    super.dispose();
  }

  Future<void> _pickAvatar() async {
    try {
      final file = await _picker.pickImage(
        source: ImageSource.gallery,
        imageQuality: 85,
      );
      if (file == null) return;
      final bytes = kIsWeb
          ? await file.readAsBytes()
          : await File(file.path).readAsBytes();
      if (mounted && bytes.isNotEmpty) {
        setState(() => _avatarBytes = bytes);
      }
    } catch (_) {}
  }

  Future<void> _finish() async {
    final name = _nameCtrl.text.trim();
    if (name.isEmpty) return;
    setState(() => _saving = true);
    final identity = AppScope.identityOf(context);
    final store = AppScope.storeOf(context);
    final settings = AppScope.settingsOf(context);
    if (identity != null) {
      await identity.updateProfile(
        displayName: name,
        handle: _handleCtrl.text.trim().isNotEmpty
            ? _handleCtrl.text.trim()
            : '@${name.toLowerCase().replaceAll(' ', '_')}',
        bio: _bioCtrl.text.trim(),
        avatarBytes: _avatarBytes,
        store: store,
      );
    }
    settings.setOnboardingDone(true);
  }

  Future<void> _restore() async {
    final identity = AppScope.identityOf(context);
    final store = AppScope.storeOf(context);
    final settings = AppScope.settingsOf(context);
    final s = S.of(context);
    final input = _restoreCtrl.text.trim();
    final ok = input.contains(' ')
        ? (await identity?.restoreFromSeedPhrase(input, store: store) ?? false)
        : (await identity?.restoreFromBackupToken(input, store: store) ??
              false);
    if (!mounted) return;
    if (ok) {
      settings.setOnboardingDone(true);
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(s.restoreFailed)),
      );
    }
  }

  Future<void> _cloudLogin() async {
    final identity = AppScope.identityOf(context);
    final store = AppScope.storeOf(context);
    final settings = AppScope.settingsOf(context);
    final s = S.of(context);
    final relay = ConfiguredRelay(endpointUrl: settings.relayUrl);
    final ok = await identity?.loginWithCloudVault(
          relay: relay,
          username: _loginUserCtrl.text,
          password: _loginPassCtrl.text,
          store: store,
        ) ??
        false;
    if (!mounted) return;
    if (ok) {
      settings.setOnboardingDone(true);
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(s.restoreFailed)),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = S.of(context);
    return Scaffold(
      backgroundColor: AppColors.ink,
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(AppSpacing.xl),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const SizedBox(height: AppSpacing.xl),
              const Icon(
                PhosphorIconsFill.broadcast,
                size: 52,
                color: AppColors.accent,
              ),
              const SizedBox(height: AppSpacing.md),
              Text(
                s.onboardingTitle,
                style: AppText.screenTitle,
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: AppSpacing.xs),
              Text(
                s.onboardingSubtitle,
                style: AppText.secondary,
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: AppSpacing.xl),
              Center(
                child: GestureDetector(
                  onTap: _pickAvatar,
                  child: Stack(
                    children: [
                      if (_avatarBytes != null)
                        ClipOval(
                          child: Image.memory(
                            _avatarBytes!,
                            width: 84,
                            height: 84,
                            fit: BoxFit.cover,
                          ),
                        )
                      else
                        Avatar(
                          name: _nameCtrl.text.isEmpty ? 'M' : _nameCtrl.text,
                          size: 84,
                        ),
                      PositionedDirectional(
                        bottom: 0,
                        end: 0,
                        child: Container(
                          width: 28,
                          height: 28,
                          decoration: const BoxDecoration(
                            color: AppColors.accent,
                            shape: BoxShape.circle,
                          ),
                          child: const Icon(
                            PhosphorIconsBold.camera,
                            size: 14,
                            color: AppColors.ink,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: AppSpacing.lg),
              TextField(
                key: const Key('onboarding_name_input'),
                controller: _nameCtrl,
                style: AppText.body,
                decoration: InputDecoration(labelText: s.profileDisplayName),
                onChanged: (_) => setState(() {}),
              ),
              const SizedBox(height: AppSpacing.md),
              TextField(
                key: const Key('onboarding_handle_input'),
                controller: _handleCtrl,
                style: AppText.body,
                decoration: InputDecoration(
                  labelText: s.profileHandle,
                  hintText: '@username',
                ),
              ),
              const SizedBox(height: AppSpacing.md),
              TextField(
                controller: _bioCtrl,
                style: AppText.body,
                decoration: InputDecoration(labelText: s.profileBio),
              ),
              const SizedBox(height: AppSpacing.xl),
              ElevatedButton(
                key: const Key('onboarding_start_btn'),
                onPressed: (_nameCtrl.text.trim().isNotEmpty && !_saving)
                    ? _finish
                    : null,
                child: Text(s.onboardingStart),
              ),
              const SizedBox(height: AppSpacing.md),
              TextButton(
                onPressed: () => setState(() => _showRestore = !_showRestore),
                child: Text(s.backupIdentityTitle, style: AppText.caption),
              ),
              if (_showRestore) ...[
                Text(
                  '12-Word Phrase: $_generatedPhrase',
                  style: AppText.micro.copyWith(color: AppColors.accent),
                ),
                const SizedBox(height: AppSpacing.xs),
                TextField(
                  controller: _restoreCtrl,
                  style: AppText.micro,
                  decoration: InputDecoration(hintText: s.restoreIdentityHint),
                ),
                const SizedBox(height: AppSpacing.sm),
                OutlinedButton(
                  onPressed: _restore,
                  child: Text(s.restoreAction),
                ),
              ],
              TextButton(
                onPressed: () =>
                    setState(() => _showCloudLogin = !_showCloudLogin),
                child: Text(s.profileHandle, style: AppText.caption),
              ),
              if (_showCloudLogin) ...[
                TextField(
                  controller: _loginUserCtrl,
                  style: AppText.body,
                  decoration: InputDecoration(hintText: s.profileHandle),
                ),
                const SizedBox(height: AppSpacing.xs),
                TextField(
                  controller: _loginPassCtrl,
                  obscureText: true,
                  style: AppText.body,
                  decoration: const InputDecoration(hintText: 'Password'),
                ),
                const SizedBox(height: AppSpacing.sm),
                OutlinedButton(
                  onPressed: _cloudLogin,
                  child: Text(s.onboardingStart),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
