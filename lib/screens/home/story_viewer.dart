import 'dart:async';
import 'package:flutter/material.dart';
import 'package:phosphoricons_flutter/phosphoricons_flutter.dart';
import '../../app/app_scope.dart';
import '../../core/theme.dart';
import '../../data/models.dart';
import '../../l10n/app_localizations.dart';
import '../../widgets/avatar.dart';
import '../../widgets/media_thumb.dart';

class StoryViewer extends StatefulWidget {
  const StoryViewer({
    super.key,
    required this.stories,
    required this.initialIndex,
    required this.onStorySeen,
  });

  final List<StoryItem> stories;
  final int initialIndex;
  final ValueChanged<int> onStorySeen;

  @override
  State<StoryViewer> createState() => _StoryViewerState();
}

class _StoryViewerState extends State<StoryViewer>
    with SingleTickerProviderStateMixin {
  late int _currentIndex;
  late AnimationController _progressController;
  final TextEditingController _replyController = TextEditingController();

  @override
  void initState() {
    super.initState();
    _currentIndex = widget.initialIndex;
    _progressController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 5),
    )..addStatusListener((status) {
        if (status == AnimationStatus.completed) {
          _nextStory();
        }
      });

    WidgetsBinding.instance.addPostFrameCallback((_) {
      widget.onStorySeen(_currentIndex);
    });
    _progressController.forward(from: 0);
  }

  @override
  void dispose() {
    _progressController.dispose();
    _replyController.dispose();
    super.dispose();
  }

  void _nextStory() {
    if (!mounted) return;
    if (_currentIndex < widget.stories.length - 1) {
      setState(() {
        _currentIndex++;
      });
      widget.onStorySeen(_currentIndex);
      _progressController.forward(from: 0);
    } else {
      Navigator.of(context).pop();
    }
  }

  void _prevStory() {
    if (!mounted) return;
    if (_currentIndex > 0) {
      setState(() {
        _currentIndex--;
      });
      widget.onStorySeen(_currentIndex);
    }
    _progressController.forward(from: 0);
  }

  void _onTapDown(TapDownDetails details, double width, TextDirection dir) {
    final dx = details.localPosition.dx;
    final isRtl = dir == TextDirection.rtl;
    // RTL: right third = previous, left two-thirds = next.
    // LTR: left third = previous, right two-thirds = next.
    final tappedPrev = isRtl ? (dx > width * (2 / 3)) : (dx < width / 3);
    if (tappedPrev) {
      _prevStory();
    } else {
      _nextStory();
    }
  }

  @override
  Widget build(BuildContext context) {
    final story = widget.stories[_currentIndex];
    final topPad = MediaQuery.paddingOf(context).top;
    final bottomPad = MediaQuery.paddingOf(context).bottom;

    return Scaffold(
      backgroundColor: AppColors.ink,
      body: LayoutBuilder(
        builder: (context, constraints) {
          return GestureDetector(
            onTapDown: (d) =>
                _onTapDown(d, constraints.maxWidth, Directionality.of(context)),
            behavior: HitTestBehavior.opaque,
            child: Stack(
              fit: StackFit.expand,
              children: [
                if (story.blobHash != null &&
                    AppScope.feedOf(context)?.getCachedBlob(story.blobHash) !=
                        null)
                  Image.memory(
                    AppScope.feedOf(context)!.getCachedBlob(story.blobHash)!,
                    fit: BoxFit.cover,
                  )
                else
                  MediaThumb(
                    seed: story.mediaSeed,
                    borderRadius: 0,
                  ),
                // Top scrim for legibility
                Positioned(
                  top: 0,
                  left: 0,
                  right: 0,
                  height: topPad + 100,
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: [
                          AppColors.ink.withValues(alpha: 0.65),
                          Colors.transparent,
                        ],
                      ),
                    ),
                  ),
                ),
                Positioned(
                  top: topPad + AppSpacing.sm,
                  left: AppSpacing.lg,
                  right: AppSpacing.lg,
                  child: Column(
                    children: [
                      // Segmented progress bars
                      AnimatedBuilder(
                        animation: _progressController,
                        builder: (context, _) {
                          return Row(
                            children: List.generate(widget.stories.length, (i) {
                              double fill = 0.0;
                              if (i < _currentIndex) {
                                fill = 1.0;
                              } else if (i == _currentIndex) {
                                fill = _progressController.value;
                              }
                              return Expanded(
                                child: Container(
                                  height: 2.5,
                                  margin: const EdgeInsets.symmetric(
                                    horizontal: 2,
                                  ),
                                  decoration: BoxDecoration(
                                    color: AppColors.hairline,
                                    borderRadius: BorderRadius.circular(2),
                                  ),
                                  child: FractionallySizedBox(
                                    alignment: AlignmentDirectional.centerStart,
                                    widthFactor: fill,
                                    child: Container(
                                      decoration: BoxDecoration(
                                        color: AppColors.accent,
                                        borderRadius: BorderRadius.circular(2),
                                      ),
                                    ),
                                  ),
                                ),
                              );
                            }),
                          );
                        },
                      ),
                      const SizedBox(height: AppSpacing.md),
                      Row(
                        children: [
                          Avatar(name: story.name, size: 36),
                          const SizedBox(width: AppSpacing.sm),
                          Expanded(
                            child: Row(
                              children: [
                                Text(story.name, style: AppText.bodySemiBold),
                                const SizedBox(width: AppSpacing.sm),
                                Text(story.timeAgo, style: AppText.micro),
                              ],
                            ),
                          ),
                          IconButton(
                            onPressed: () => Navigator.of(context).pop(),
                            icon: const Icon(
                              PhosphorIconsRegular.x,
                              size: 24,
                              color: AppColors.paper,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                Positioned(
                  bottom: bottomPad + AppSpacing.lg,
                  left: AppSpacing.lg,
                  right: AppSpacing.lg,
                  child: Container(
                    height: 44,
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppSpacing.lg,
                    ),
                    decoration: BoxDecoration(
                      color: AppColors.surface,
                      borderRadius: BorderRadius.circular(AppRadii.pill),
                      border: Border.all(color: AppColors.hairline, width: 1),
                    ),
                    child: TextField(
                      controller: _replyController,
                      style: AppText.secondaryPaper,
                      decoration: InputDecoration(
                        hintText: S.of(context).replyHint,
                        hintStyle: AppText.secondary,
                        border: InputBorder.none,
                        isDense: true,
                        contentPadding: const EdgeInsets.symmetric(
                          vertical: 11,
                        ),
                      ),
                      onSubmitted: (val) async {
                        final text = val.trim();
                        _replyController.clear();
                        scheduleMicrotask(() {
                          if (mounted) FocusScope.of(context).unfocus();
                        });
                        if (text.isEmpty) return;
                        final chats = AppScope.chatsOf(context);
                        final identity = AppScope.identityOf(context);
                        if (chats != null &&
                            identity?.keys != null &&
                            story.authorId.isNotEmpty) {
                          await chats.sendDm(
                            peerId: story.authorId,
                            peerEncPublicKey: identity!.keys!.encPublicKey,
                            text: text,
                            replyToSender: story.name,
                            replyToText: 'Story',
                          );
                        }
                      },
                    ),
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}
