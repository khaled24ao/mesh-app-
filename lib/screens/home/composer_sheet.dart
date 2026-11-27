import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:phosphoricons_flutter/phosphoricons_flutter.dart';

import '../../app/app_scope.dart';
import '../../core/theme.dart';
import '../../l10n/app_localizations.dart';

/// Bottom-sheet composer for creating text, photo, or video posts.
class ComposerSheet extends StatefulWidget {
  const ComposerSheet({
    super.key,
    this.initialMediaBytes,
    this.initialIsVideo = false,
    this.initialCaption = '',
    this.isStory = false,
  });

  final Uint8List? initialMediaBytes;
  final bool initialIsVideo;
  final String initialCaption;
  final bool isStory;

  @override
  State<ComposerSheet> createState() => _ComposerSheetState();
}

class _ComposerSheetState extends State<ComposerSheet> {
  final _controller = TextEditingController();
  final _picker = ImagePicker();
  bool _posting = false;
  Uint8List? _mediaBytes;
  final List<Uint8List> _multiImages = [];
  bool _isVideo = false;

  @override
  void initState() {
    super.initState();
    _mediaBytes = widget.initialMediaBytes;
    _isVideo = widget.initialIsVideo;
    if (widget.initialCaption.isNotEmpty) {
      _controller.text = widget.initialCaption;
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _pickMedia({required bool video}) async {
    try {
      final XFile? file = video
          ? await _picker.pickVideo(source: ImageSource.gallery)
          : await _picker.pickImage(
              source: ImageSource.gallery,
              imageQuality: 85,
            );
      if (file == null) return;
      final bytes = kIsWeb
          ? await file.readAsBytes()
          : await File(file.path).readAsBytes();
      if (!mounted) return;
      setState(() {
        _multiImages.clear();
        _mediaBytes = bytes;
        _isVideo = video;
      });
    } catch (_) {
      // Ignore picker cancel or missing plugin in tests.
    }
  }

  Future<void> _pickMultiImages() async {
    try {
      final files = await _picker.pickMultiImage(imageQuality: 85);
      if (files.isEmpty) return;
      final loaded = <Uint8List>[];
      for (final f in files) {
        final b = kIsWeb
            ? await f.readAsBytes()
            : await File(f.path).readAsBytes();
        if (b.isNotEmpty) loaded.add(b);
      }
      if (!mounted || loaded.isEmpty) return;
      setState(() {
        _isVideo = false;
        if (loaded.length == 1) {
          _multiImages.clear();
          _mediaBytes = loaded.first;
        } else {
          _mediaBytes = null;
          _multiImages
            ..clear()
            ..addAll(loaded);
        }
      });
    } catch (_) {
      // Ignore picker cancel or missing plugin in tests.
    }
  }

  Future<void> _post() async {
    final text = _controller.text.trim();
    if (text.isEmpty && _mediaBytes == null && _multiImages.isEmpty) return;

    final feed = AppScope.feedOf(context);
    if (feed == null) return;

    setState(() => _posting = true);
    try {
      await feed.createPost(
        caption: text,
        imageBytes: _mediaBytes,
        multiImageBytes: _multiImages.isNotEmpty ? List.of(_multiImages) : null,
        isVideo: _isVideo,
        isStory: widget.isStory,
      );
      if (mounted) Navigator.pop(context, true);
    } catch (_) {
      if (mounted) setState(() => _posting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = S.of(context);
    final canPost =
        (_controller.text.trim().isNotEmpty ||
            _mediaBytes != null ||
            _multiImages.isNotEmpty) &&
        !_posting;

    return SafeArea(
      child: Padding(
        padding: EdgeInsets.fromLTRB(
          AppSpacing.lg,
          AppSpacing.md,
          AppSpacing.lg,
          MediaQuery.viewInsetsOf(context).bottom + AppSpacing.lg,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // Handle bar
            Container(
              width: 40,
              height: 4,
              decoration: BoxDecoration(
                color: AppColors.hairline,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
            const SizedBox(height: AppSpacing.lg),
            // Header
            Row(
              children: [
                Text(s.composerTitle, style: AppText.itemTitle),
                const Spacer(),
                GestureDetector(
                  onTap: canPost ? _post : null,
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppSpacing.lg,
                      vertical: 8,
                    ),
                    decoration: BoxDecoration(
                      color: canPost ? AppColors.accent : AppColors.raised,
                      borderRadius: BorderRadius.circular(AppRadii.pill),
                    ),
                    child: _posting
                        ? const SizedBox(
                            width: 18,
                            height: 18,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: AppColors.ink,
                            ),
                          )
                        : Text(
                            s.composerPost,
                            style: AppText.secondaryPaper.copyWith(
                              color: canPost ? AppColors.ink : AppColors.muted,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.md),
            // Text field
            TextField(
              controller: _controller,
              autofocus: true,
              maxLines: 5,
              minLines: 3,
              style: AppText.body.copyWith(color: AppColors.paper),
              decoration: InputDecoration(
                hintText: s.composerHint,
                hintStyle: AppText.body.copyWith(color: AppColors.muted),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(AppRadii.card),
                  borderSide: const BorderSide(
                    color: AppColors.hairline,
                    width: 1,
                  ),
                ),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(AppRadii.card),
                  borderSide: const BorderSide(
                    color: AppColors.hairline,
                    width: 1,
                  ),
                ),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(AppRadii.card),
                  borderSide: const BorderSide(
                    color: AppColors.accent,
                    width: 1,
                  ),
                ),
                filled: true,
                fillColor: AppColors.raised,
                contentPadding: const EdgeInsets.all(AppSpacing.md),
              ),
              onChanged: (_) => setState(() {}),
            ),
            if (_mediaBytes != null) ...[
              const SizedBox(height: AppSpacing.sm),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: AppSpacing.md,
                  vertical: 8,
                ),
                decoration: BoxDecoration(
                  color: AppColors.raised,
                  borderRadius: BorderRadius.circular(AppRadii.card),
                  border: Border.all(color: AppColors.accent, width: 1),
                ),
                child: Row(
                  children: [
                    Icon(
                      _isVideo
                          ? PhosphorIconsRegular.videoCamera
                          : PhosphorIconsRegular.image,
                      size: 16,
                      color: AppColors.accent,
                    ),
                    const SizedBox(width: AppSpacing.sm),
                    Expanded(
                      child: Text(
                        s.mediaAttached(
                          '${(_mediaBytes!.length / (1024 * 1024)).toStringAsFixed(1)} MB',
                        ),
                        style: AppText.secondaryPaper,
                      ),
                    ),
                    GestureDetector(
                      onTap: () => setState(() => _mediaBytes = null),
                      child: const Icon(
                        PhosphorIconsRegular.x,
                        size: 16,
                        color: AppColors.muted,
                      ),
                    ),
                  ],
                ),
              ),
            ],
            if (_multiImages.isNotEmpty) ...[
              const SizedBox(height: AppSpacing.sm),
              SizedBox(
                height: 76,
                child: ListView.separated(
                  scrollDirection: Axis.horizontal,
                  itemCount: _multiImages.length,
                  separatorBuilder: (_, _) =>
                      const SizedBox(width: AppSpacing.sm),
                  itemBuilder: (_, i) => ClipRRect(
                    borderRadius: BorderRadius.circular(8),
                    child: Image.memory(
                      _multiImages[i],
                      width: 76,
                      height: 76,
                      fit: BoxFit.cover,
                    ),
                  ),
                ),
              ),
            ],
            const SizedBox(height: AppSpacing.md),
            // Attachment buttons row
            Row(
              children: [
                _AttachButton(
                  icon: PhosphorIconsRegular.image,
                  label: s.composerPhoto,
                  onTap: () => _pickMedia(video: false),
                ),
                if (!widget.isStory) ...[
                  const SizedBox(width: AppSpacing.sm),
                  _AttachButton(
                    icon: PhosphorIconsRegular.images,
                    label: '${s.composerPhoto}+',
                    onTap: _pickMultiImages,
                  ),
                ],
                const SizedBox(width: AppSpacing.sm),
                _AttachButton(
                  icon: PhosphorIconsRegular.videoCamera,
                  label: s.composerVideo,
                  onTap: () => _pickMedia(video: true),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _AttachButton extends StatelessWidget {
  const _AttachButton({
    required this.icon,
    required this.label,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.md,
          vertical: 8,
        ),
        decoration: BoxDecoration(
          color: AppColors.raised,
          borderRadius: BorderRadius.circular(AppRadii.pill),
          border: Border.all(color: AppColors.hairline, width: 1),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 18, color: AppColors.muted),
            const SizedBox(width: 6),
            Text(label, style: AppText.caption),
          ],
        ),
      ),
    );
  }
}
