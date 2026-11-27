import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:phosphoricons_flutter/phosphoricons_flutter.dart';

import '../../app/app_scope.dart';
import '../../core/theme.dart';
import '../../l10n/app_localizations.dart';
import '../../widgets/avatar.dart';
import '../../widgets/common_widgets.dart';

/// Edit the local user's Mesh profile (avatar, display name, handle, bio) and
/// publish an `EnvelopeType.profile` update to peers.
class EditProfileScreen extends StatefulWidget {
  const EditProfileScreen({super.key});

  @override
  State<EditProfileScreen> createState() => _EditProfileScreenState();
}

class _EditProfileScreenState extends State<EditProfileScreen> {
  final _nameCtrl = TextEditingController();
  final _handleCtrl = TextEditingController();
  final _bioCtrl = TextEditingController();
  Uint8List? _avatarBytes;
  bool _saving = false;
  bool _loaded = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_loaded) {
      final identity = AppScope.identityOf(context);
      final feed = AppScope.feedOf(context);
      if (identity != null) {
        _nameCtrl.text = identity.displayName;
        _handleCtrl.text = identity.handle;
        _bioCtrl.text = identity.bio;
        _avatarBytes = feed?.getCachedBlob(identity.avatarBlobHash);
      }
      _loaded = true;
    }
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    _handleCtrl.dispose();
    _bioCtrl.dispose();
    super.dispose();
  }

  Future<void> _pickAvatar() async {
    try {
      final picked = await ImagePicker().pickImage(
        source: ImageSource.gallery,
        maxWidth: 512,
        imageQuality: 85,
      );
      if (picked == null) return;
      final bytes = await picked.readAsBytes();
      if (mounted) setState(() => _avatarBytes = bytes);
    } catch (_) {}
  }

  Future<void> _save() async {
    final identity = AppScope.identityOf(context);
    final store = AppScope.storeOf(context);
    if (identity == null || _saving) return;
    setState(() => _saving = true);
    try {
      await identity.updateProfile(
        displayName: _nameCtrl.text,
        handle: _handleCtrl.text,
        bio: _bioCtrl.text,
        avatarBytes: _avatarBytes,
        store: store,
      );
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(S.of(context).profileSaved),
          backgroundColor: AppColors.surface,
        ),
      );
      Navigator.of(context).pop(true);
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = S.of(context);
    final identity = AppScope.identityOf(context);

    return Scaffold(
      backgroundColor: AppColors.ink,
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(AppSpacing.lg),
          children: [
            Row(
              children: [
                IconButton(
                  onPressed: () => Navigator.of(context).pop(),
                  icon: const DirectionalIcon(
                    PhosphorIconsRegular.arrowLeft,
                    size: 24,
                    color: AppColors.paper,
                  ),
                ),
                const SizedBox(width: AppSpacing.xs),
                Expanded(child: ScreenTitle(s.editProfile)),
                TextButton(
                  key: const Key('edit_profile_save_btn'),
                  onPressed: _saving ? null : _save,
                  child: Text(
                    s.profileSave,
                    style: AppText.itemTitle.copyWith(color: AppColors.accent),
                  ),
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.lg),
            Center(
              child: GestureDetector(
                onTap: _pickAvatar,
                child: Stack(
                  alignment: Alignment.bottomRight,
                  children: [
                    if (_avatarBytes != null)
                      ClipOval(
                        child: Image.memory(
                          _avatarBytes!,
                          width: 88,
                          height: 88,
                          fit: BoxFit.cover,
                        ),
                      )
                    else
                      Avatar(
                        name: identity?.displayName ?? 'M',
                        size: 88,
                      ),
                    Container(
                      padding: const EdgeInsets.all(6),
                      decoration: const BoxDecoration(
                        color: AppColors.accent,
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(
                        PhosphorIconsBold.camera,
                        size: 16,
                        color: AppColors.ink,
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: AppSpacing.xl),
            _Field(
              keyName: 'edit_profile_name',
              label: s.profileDisplayName,
              controller: _nameCtrl,
            ),
            const SizedBox(height: AppSpacing.md),
            _Field(
              keyName: 'edit_profile_handle',
              label: s.profileHandle,
              controller: _handleCtrl,
            ),
            const SizedBox(height: AppSpacing.md),
            _Field(
              keyName: 'edit_profile_bio',
              label: s.profileBio,
              hint: s.profileBioHint,
              controller: _bioCtrl,
              maxLines: 3,
            ),
          ],
        ),
      ),
    );
  }
}

class _Field extends StatelessWidget {
  const _Field({
    required this.keyName,
    required this.label,
    required this.controller,
    this.hint,
    this.maxLines = 1,
  });

  final String keyName;
  final String label;
  final TextEditingController controller;
  final String? hint;
  final int maxLines;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.md,
        vertical: AppSpacing.sm,
      ),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(AppRadii.card),
        border: Border.all(color: AppColors.hairline),
      ),
      child: TextField(
        key: Key(keyName),
        controller: controller,
        maxLines: maxLines,
        style: AppText.body,
        decoration: InputDecoration(
          labelText: label,
          labelStyle: AppText.caption,
          hintText: hint,
          hintStyle: AppText.secondary.copyWith(color: AppColors.muted),
          border: InputBorder.none,
        ),
      ),
    );
  }
}
