import 'package:flutter/material.dart';
import 'package:phosphoricons_flutter/phosphoricons_flutter.dart';

import '../../app/app_scope.dart';
import '../../app/feed_controller.dart';
import '../../core/theme.dart';
import '../../l10n/app_localizations.dart';
import '../../widgets/avatar.dart';

/// Modal bottom sheet displaying real [PostComment]s for a post and an input to add one.
class CommentsSheet extends StatefulWidget {
  const CommentsSheet({super.key, required this.postId});

  final String postId;

  @override
  State<CommentsSheet> createState() => _CommentsSheetState();
}

class _CommentsSheetState extends State<CommentsSheet> {
  final TextEditingController _controller = TextEditingController();
  FeedController? _feed;
  bool _sending = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final feed = AppScope.feedOf(context);
    if (feed != _feed) {
      _feed?.removeListener(_onFeedChanged);
      _feed = feed;
      _feed?.addListener(_onFeedChanged);
    }
  }

  void _onFeedChanged() {
    if (mounted) setState(() {});
  }

  @override
  void dispose() {
    _feed?.removeListener(_onFeedChanged);
    _controller.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final text = _controller.text.trim();
    if (text.isEmpty || _sending || _feed == null) return;
    setState(() => _sending = true);
    try {
      await _feed!.addComment(widget.postId, text);
      _controller.clear();
    } finally {
      if (mounted) setState(() => _sending = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = S.of(context);
    final comments = _feed?.commentsFor(widget.postId) ?? const [];
    final bottomInset = MediaQuery.viewInsetsOf(context).bottom;

    return Padding(
      padding: EdgeInsets.only(bottom: bottomInset),
      child: DraggableScrollableSheet(
        expand: false,
        initialChildSize: 0.62,
        minChildSize: 0.4,
        maxChildSize: 0.9,
        builder: (context, scrollController) => Column(
          children: [
            const SizedBox(height: AppSpacing.sm),
            Container(
              width: 36,
              height: 4,
              decoration: BoxDecoration(
                color: AppColors.hairline,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(AppSpacing.md),
              child: Text(s.commentsTitle, style: AppText.itemTitle),
            ),
            const Divider(height: 1, color: AppColors.hairline),
            Expanded(
              child: comments.isEmpty
                  ? Center(
                      child: Text(
                        s.commentsEmpty,
                        style: AppText.secondary.copyWith(color: AppColors.muted),
                      ),
                    )
                  : ListView.builder(
                      controller: scrollController,
                      padding: const EdgeInsets.all(AppSpacing.md),
                      itemCount: comments.length,
                      itemBuilder: (context, i) {
                        final c = comments[i];
                        return Padding(
                          padding: const EdgeInsets.only(bottom: AppSpacing.md),
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Avatar(
                                name: c.authorName,
                                size: 32,
                              ),
                              const SizedBox(width: AppSpacing.sm),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      c.authorName,
                                      style: AppText.caption.copyWith(
                                        color: AppColors.paper,
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                    const SizedBox(height: 2),
                                    Text(c.text, style: AppText.body),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        );
                      },
                    ),
            ),
            const Divider(height: 1, color: AppColors.hairline),
            SafeArea(
              top: false,
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: AppSpacing.md,
                  vertical: AppSpacing.sm,
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: TextField(
                        key: const Key('comment_input'),
                        controller: _controller,
                        style: AppText.body,
                        decoration: InputDecoration(
                          hintText: s.commentHint,
                          hintStyle: AppText.secondary.copyWith(
                            color: AppColors.muted,
                          ),
                          border: InputBorder.none,
                          isDense: true,
                        ),
                        onSubmitted: (_) => _submit(),
                      ),
                    ),
                    IconButton(
                      key: const Key('comment_send_btn'),
                      onPressed: _sending ? null : _submit,
                      icon: const Icon(
                        PhosphorIconsFill.paperPlaneTilt,
                        color: AppColors.accent,
                        size: 22,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
