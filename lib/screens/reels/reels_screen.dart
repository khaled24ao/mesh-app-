import 'dart:async';

import 'package:flutter/material.dart';
import 'package:phosphoricons_flutter/phosphoricons_flutter.dart';

import '../../app/app_scope.dart';
import '../../core/constants.dart';
import '../../core/formatting.dart';
import '../../core/theme.dart';
import '../../data/mock_data.dart';
import '../../data/models.dart';
import '../../l10n/app_localizations.dart';
import '../../widgets/avatar.dart';
import '../../widgets/common_widgets.dart';
import '../../widgets/media_thumb.dart';
import '../../widgets/mesh_video_player.dart';
import '../../widgets/share_post_sheet.dart';
import '../home/comments_sheet.dart';
import '../home/composer_sheet.dart';
import '../home/search_screen.dart';

class ReelsScreen extends StatefulWidget {
  const ReelsScreen({super.key});

  @override
  State<ReelsScreen> createState() => _ReelsScreenState();
}

class _ReelsScreenState extends State<ReelsScreen>
    with AutomaticKeepAliveClientMixin {
  late final List<ReelItem> _reels;

  @override
  bool get wantKeepAlive => true;

  @override
  void initState() {
    super.initState();
    _reels = ReelsRepository.getReels();
  }

  @override
  Widget build(BuildContext context) {
    super.build(context);
    final feed = AppScope.feedOf(context);
    final realVideos = (feed?.videoPosts ?? const []).map(
      (p) => ReelItem(
        id: p.id,
        postId: p.id,
        blobHash: p.blobHash,
        handle: '@${p.author.toLowerCase().replaceAll(' ', '_')}',
        authorName: p.author,
        caption: p.caption,
        audioLabel: 'Original audio',
        likesCount: feed?.likeCountFor(p) ?? p.likes,
        commentsLabel: '${feed?.commentCountFor(p) ?? p.comments}',
        nearbyCount: p.nearbyCount,
        mediaSeed: p.id.hashCode,
      ),
    );
    final allReels = feed != null ? realVideos.toList() : _reels;
    if (allReels.isEmpty) {
      final s = S.of(context);
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.xl),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(
                PhosphorIconsRegular.filmStrip,
                size: 48,
                color: AppColors.muted,
              ),
              const SizedBox(height: AppSpacing.md),
              Text(s.navReels, style: AppText.itemTitle),
              const SizedBox(height: AppSpacing.sm),
              ElevatedButton.icon(
                onPressed: () => showModalBottomSheet<bool>(
                  context: context,
                  isScrollControlled: true,
                  backgroundColor: AppColors.surface,
                  shape: const RoundedRectangleBorder(
                    borderRadius: BorderRadius.vertical(
                      top: Radius.circular(AppRadii.sheetTop),
                    ),
                  ),
                  builder: (_) => const ComposerSheet(initialIsVideo: true),
                ),
                icon: const Icon(PhosphorIconsBold.plus, size: 18),
                label: Text(s.composerVideo),
              ),
            ],
          ),
        ),
      );
    }
    return PageView.builder(
      scrollDirection: Axis.vertical,
      itemCount: allReels.length,
      itemBuilder: (context, index) => _ReelPage(reel: allReels[index]),
    );
  }
}

class _ReelPage extends StatefulWidget {
  const _ReelPage({required this.reel});

  final ReelItem reel;

  @override
  State<_ReelPage> createState() => _ReelPageState();
}

class _ReelPageState extends State<_ReelPage>
    with SingleTickerProviderStateMixin {
  bool _liked = false;
  late int _likesCount;
  bool _following = false;
  bool _isDownloading = false;
  bool _isSaved = false;
  bool _isPaused = false;
  Timer? _saveTimer;
  late final AnimationController _progressController;

  @override
  void initState() {
    super.initState();
    _likesCount = widget.reel.likesCount;
    _progressController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 12),
    )..repeat();
  }

  @override
  void dispose() {
    _saveTimer?.cancel();
    _progressController.dispose();
    super.dispose();
  }

  void _toggleLike() {
    final feed = AppScope.feedOf(context);
    if (widget.reel.postId != null && feed != null) {
      feed.toggleLike(widget.reel.postId!);
      return;
    }
    setState(() {
      _liked = !_liked;
      _likesCount += _liked ? 1 : -1;
    });
  }

  void _triggerSave() {
    if (_isDownloading || _isSaved) return;
    setState(() => _isDownloading = true);
    _saveTimer = Timer(const Duration(milliseconds: 900), () {
      if (!mounted) return;
      setState(() {
        _isDownloading = false;
        _isSaved = true;
      });
    });
  }

  @override
  Widget build(BuildContext context) {
    final s = S.of(context);
    final settings = AppScope.settingsOf(context);
    final lang = Localizations.localeOf(context).languageCode;
    final topPad = MediaQuery.paddingOf(context).top;
    final bottomPad = MediaQuery.paddingOf(context).bottom;
    final navClearance = kBottomNavHeight + bottomPad;
    final reel = widget.reel;

    return Stack(
      fit: StackFit.expand,
      children: [
        GestureDetector(
          onTap: () {
            setState(() {
              _isPaused = !_isPaused;
              if (_isPaused) {
                _progressController.stop();
              } else {
                _progressController.repeat();
              }
            });
          },
          child: (reel.blobHash != null &&
                  AppScope.feedOf(context)?.getCachedBlob(reel.blobHash) != null)
              ? MeshVideoPlayer(
                  videoBytes: AppScope.feedOf(context)!.getCachedBlob(reel.blobHash)!,
                  fallbackSeed: reel.mediaSeed,
                  borderRadius: 0,
                  autoPlay: true,
                )
              : MediaThumb(
                  seed: reel.mediaSeed,
                  borderRadius: 0,
                  child: _isPaused
                ? Center(
                    child: Container(
                      width: 64,
                      height: 64,
                      alignment: Alignment.center,
                      decoration: const BoxDecoration(
                        color: Color(0x880B0D11),
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(
                        PhosphorIconsFill.play,
                        size: 30,
                        color: AppColors.paper,
                      ),
                    ),
                  )
                : null,
          ),
        ),
        // Black scrim ONLY behind the caption & nav area
        Positioned(
          left: 0,
          right: 0,
          bottom: 0,
          height: 280 + bottomPad,
          child: const IgnorePointer(
            child: DecoratedBox(
              decoration: BoxDecoration(gradient: AppColors.videoScrim),
            ),
          ),
        ),
        // Top-start "+" and top-end search (no top bar, no dim overlay)
        PositionedDirectional(
          top: topPad + AppSpacing.md,
          start: AppSpacing.lg,
          child: CircleOutlineButton(
            filled: false,
            onTap: () {
              if (AppScope.feedOf(context) == null) {
                showComingSoonSheet(context);
                return;
              }
              showModalBottomSheet<bool>(
                context: context,
                isScrollControlled: true,
                backgroundColor: AppColors.surface,
                shape: const RoundedRectangleBorder(
                  borderRadius: BorderRadius.vertical(
                    top: Radius.circular(AppRadii.sheetTop),
                  ),
                ),
                builder: (_) => const ComposerSheet(),
              );
            },
          ),
        ),
        PositionedDirectional(
          top: topPad + AppSpacing.md,
          end: AppSpacing.lg,
          child: CircleOutlineButton(
            filled: false,
            icon: PhosphorIconsRegular.magnifyingGlass,
            onTap: () => Navigator.of(context).push(
              MaterialPageRoute<void>(
                builder: (_) => const SearchExploreScreen(),
              ),
            ),
          ),
        ),
        // End edge vertical stack of 4 actions
        PositionedDirectional(
          end: AppSpacing.md,
          bottom: navClearance + AppSpacing.xl,
          child: Column(
            children: [
              _ReelActionIcon(
                icon: _liked
                    ? PhosphorIconsFill.heart
                    : PhosphorIconsRegular.heart,
                color: _liked ? AppColors.accent : AppColors.paper,
                label: formatCount(
                  _likesCount,
                  digitMode: settings.digitMode,
                  languageCode: lang,
                ),
                onTap: _toggleLike,
              ),
              const SizedBox(height: 16),
              _ReelActionIcon(
                icon: PhosphorIconsRegular.chatCircle,
                color: AppColors.paper,
                label: applyDigits(
                  reel.commentsLabel,
                  digitMode: settings.digitMode,
                  languageCode: lang,
                ),
                onTap: () {
                  if (reel.postId != null && AppScope.feedOf(context) != null) {
                    showModalBottomSheet<void>(
                      context: context,
                      isScrollControlled: true,
                      backgroundColor: AppColors.surface,
                      shape: const RoundedRectangleBorder(
                        borderRadius: BorderRadius.vertical(
                          top: Radius.circular(AppRadii.sheetTop),
                        ),
                      ),
                      builder: (_) => CommentsSheet(postId: reel.postId!),
                    );
                  }
                },
              ),
              const SizedBox(height: 16),
              _ReelActionIcon(
                icon: PhosphorIconsRegular.shareFat,
                color: AppColors.paper,
                onTap: () => showSharePostSheet(
                  context,
                  author: reel.authorName,
                  caption: reel.caption,
                ),
              ),
              const SizedBox(height: 16),
              GestureDetector(
                onTap: _triggerSave,
                child: ConstrainedBox(
                  constraints: const BoxConstraints(minHeight: 44),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      if (_isDownloading)
                        const SizedBox(
                          width: 24,
                          height: 24,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: AppColors.accent,
                          ),
                        )
                      else
                        Icon(
                          _isSaved
                              ? PhosphorIconsFill.checkCircle
                              : PhosphorIconsRegular.downloadSimple,
                          size: 26,
                          color: _isSaved ? AppColors.accent : AppColors.paper,
                        ),
                      const SizedBox(height: 3),
                      Text(
                        _isSaved ? s.saved : s.save,
                        style: AppText.micro.copyWith(
                          color: _isSaved ? AppColors.accent : AppColors.paper,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
        // Bottom-start caption & metadata above nav
        PositionedDirectional(
          start: AppSpacing.lg,
          end: 72,
          bottom: navClearance + AppSpacing.lg,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Row(
                children: [
                  Avatar(name: reel.authorName, size: 36),
                  const SizedBox(width: AppSpacing.sm),
                  Text(reel.handle, style: AppText.bodySemiBold),
                  const SizedBox(width: AppSpacing.sm),
                  GestureDetector(
                    onTap: () => setState(() => _following = !_following),
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: AppSpacing.md,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: _following
                            ? AppColors.paper
                            : Colors.transparent,
                        borderRadius: BorderRadius.circular(AppRadii.pill),
                        border: Border.all(color: AppColors.paper, width: 1),
                      ),
                      child: Text(
                        _following ? s.following : s.follow,
                        style: AppText.micro.copyWith(
                          color: _following ? AppColors.ink : AppColors.paper,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: AppSpacing.sm),
              Text(
                reel.caption,
                style: AppText.secondaryPaper,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
              ),
              const SizedBox(height: AppSpacing.sm),
              Row(
                children: [
                  const Icon(
                    PhosphorIconsRegular.musicNote,
                    size: 14,
                    color: AppColors.paper,
                  ),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text(
                      reel.audioLabel,
                      style: AppText.micro.copyWith(color: AppColors.paper),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: AppSpacing.sm),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: AppSpacing.md,
                  vertical: 4,
                ),
                decoration: BoxDecoration(
                  color: AppColors.surface.withValues(alpha: 0.80),
                  borderRadius: BorderRadius.circular(AppRadii.pill),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      width: 6,
                      height: 6,
                      decoration: const BoxDecoration(
                        color: AppColors.accent,
                        shape: BoxShape.circle,
                      ),
                    ),
                    const SizedBox(width: 6),
                    Text(
                      applyDigits(
                        s.nearbySource(reel.nearbyCount),
                        digitMode: settings.digitMode,
                        languageCode: lang,
                      ),
                      style: AppText.micro.copyWith(color: AppColors.paper),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        // 2px accent progress line just above the nav
        Positioned(
          left: 0,
          right: 0,
          bottom: navClearance,
          child: AnimatedBuilder(
            animation: _progressController,
            builder: (context, _) {
              return Container(
                height: 2,
                color: AppColors.hairline.withValues(alpha: 0.5),
                alignment: AlignmentDirectional.centerStart,
                child: FractionallySizedBox(
                  widthFactor: _progressController.value,
                  child: Container(height: 2, color: AppColors.accent),
                ),
              );
            },
          ),
        ),
      ],
    );
  }
}

class _ReelActionIcon extends StatelessWidget {
  const _ReelActionIcon({
    required this.icon,
    required this.color,
    required this.onTap,
    this.label,
  });

  final IconData icon;
  final Color color;
  final VoidCallback onTap;
  final String? label;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      behavior: HitTestBehavior.opaque,
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 44),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 42,
              height: 42,
              alignment: Alignment.center,
              decoration: const BoxDecoration(
                color: Color(0x660B0D11),
                shape: BoxShape.circle,
              ),
              child: Icon(icon, size: 22, color: color),
            ),
            if (label != null) ...[
              const SizedBox(height: 4),
              Text(
                label!,
                style: AppText.micro.copyWith(
                  color: AppColors.paper,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
