import 'package:flutter/material.dart';
import 'package:phosphoricons_flutter/phosphoricons_flutter.dart';

import '../../app/app_scope.dart';
import '../../core/theme.dart';
import '../../l10n/app_localizations.dart';

/// Bottom-sheet composer for creating text posts (and later image/video posts).
class ComposerSheet extends StatefulWidget {
  const ComposerSheet({super.key});

  @override
  State<ComposerSheet> createState() => _ComposerSheetState();
}

class _ComposerSheetState extends State<ComposerSheet> {
  final _controller = TextEditingController();
  bool _posting = false;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _post() async {
    final text = _controller.text.trim();
    if (text.isEmpty) return;

    final feed = AppScope.feedOf(context);
    if (feed == null) return;

    setState(() => _posting = true);
    try {
      await feed.createPost(caption: text);
      if (mounted) Navigator.pop(context, true);
    } catch (_) {
      if (mounted) setState(() => _posting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = S.of(context);
    final canPost = _controller.text.trim().isNotEmpty && !_posting;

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
                  borderSide:
                      const BorderSide(color: AppColors.hairline, width: 1),
                ),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(AppRadii.card),
                  borderSide:
                      const BorderSide(color: AppColors.hairline, width: 1),
                ),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(AppRadii.card),
                  borderSide:
                      const BorderSide(color: AppColors.accent, width: 1),
                ),
                filled: true,
                fillColor: AppColors.raised,
                contentPadding: const EdgeInsets.all(AppSpacing.md),
              ),
              onChanged: (_) => setState(() {}),
            ),
            const SizedBox(height: AppSpacing.md),
            // Attachment buttons row
            Row(
              children: [
                _AttachButton(
                  icon: PhosphorIconsRegular.image,
                  label: s.composerPhoto,
                  onTap: () {},
                ),
                const SizedBox(width: AppSpacing.md),
                _AttachButton(
                  icon: PhosphorIconsRegular.videoCamera,
                  label: s.composerVideo,
                  onTap: () {},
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
