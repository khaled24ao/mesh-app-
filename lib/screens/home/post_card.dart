import 'dart:async';

import 'package:flutter/material.dart';
import 'package:phosphoricons_flutter/phosphoricons_flutter.dart';

import '../../app/app_scope.dart';
import '../../core/formatting.dart';
import '../../core/theme.dart';
import '../../data/models.dart';
import '../../l10n/app_localizations.dart';
import '../../widgets/avatar.dart';
import '../../widgets/common_widgets.dart';
import '../../widgets/media_thumb.dart';
import '../../widgets/mesh_video_player.dart';
import '../../widgets/share_post_sheet.dart';
import '../me/user_profile_screen.dart';
import 'comments_sheet.dart';

class PostCard extends StatefulWidget {
  const PostCard({super.key, required this.post});

  final Post post;

  @override
  State<PostCard> createState() => _PostCardState();
}

class _PostCardState extends State<PostCard>
    with SingleTickerProviderStateMixin {
  bool _liked = false;
  late int _likesCount;
  int _carouselIndex = 0;
  bool _isDownloading = false;
  bool _isDownloaded = false;
  Timer? _downloadTimer;

  late final AnimationController _heartAnim;
  late final Animation<double> _heartScale;
  late final Animation<double> _heartOpacity;

  @override
  void initState() {
    super.initState();
    _likesCount = widget.post.likes;
    _heartAnim = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 520),
    );
    _heartScale = TweenSequence<double>([
      TweenSequenceItem(
        tween: Tween(
          begin: 0.4,
          end: 1.25,
        ).chain(CurveTween(curve: Curves.easeOut)),
        weight: 45,
      ),
      TweenSequenceItem(tween: Tween(begin: 1.25, end: 1.0), weight: 55),
    ]).animate(_heartAnim);
    _heartOpacity = TweenSequence<double>([
      TweenSequenceItem(tween: Tween(begin: 0.0, end: 1.0), weight: 20),
      TweenSequenceItem(tween: ConstantTween(1.0), weight: 40),
      TweenSequenceItem(tween: Tween(begin: 1.0, end: 0.0), weight: 40),
    ]).animate(_heartAnim);
  }

  @override
  void dispose() {
    _downloadTimer?.cancel();
    _heartAnim.dispose();
    super.dispose();
  }

  void _toggleLike({bool fromDoubleTap = false}) {
    final feed = AppScope.feedOf(context);
    if (feed != null) {
      final currentlyLiked = feed.isLiked(widget.post.id);
      if (fromDoubleTap) {
        if (!currentlyLiked) {
          feed.toggleLike(widget.post.id);
        }
        _heartAnim.forward(from: 0);
      } else {
        feed.toggleLike(widget.post.id);
      }
      return;
    }
    setState(() {
      if (fromDoubleTap) {
        if (!_liked) {
          _liked = true;
          _likesCount++;
        }
      } else {
        _liked = !_liked;
        _likesCount += _liked ? 1 : -1;
      }
    });
    if (fromDoubleTap) {
      _heartAnim.forward(from: 0);
    }
  }

  void _openComments() {
    final feed = AppScope.feedOf(context);
    if (feed == null) {
      showComingSoonSheet(
        context,
        title: S.of(context).commentsSheetTitle,
        message: S.of(context).commentsSheetSub,
      );
      return;
    }
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(
          top: Radius.circular(AppRadii.sheetTop),
        ),
      ),
      builder: (_) => CommentsSheet(postId: widget.post.id),
    );
  }

  void _triggerDownload() {
    if (_isDownloading || _isDownloaded) return;
    setState(() => _isDownloading = true);
    _downloadTimer = Timer(const Duration(milliseconds: 900), () {
      if (!mounted) return;
      setState(() {
        _isDownloading = false;
        _isDownloaded = true;
      });
    });
  }

  @override
  Widget build(BuildContext context) {
    final post = widget.post;
    final feed = AppScope.feedOf(context);
    final isLiked = feed?.isLiked(post.id) ?? _liked;
    final likesCount = feed?.likeCountFor(post) ?? _likesCount;
    final commentsCount = feed?.commentCountFor(post) ?? post.comments;
    final isBookmarked = feed?.isBookmarked(post.id) ?? false;

    return RepaintBoundary(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.lg,
              AppSpacing.md,
              AppSpacing.lg,
              AppSpacing.sm,
            ),
            child: _PostHeader(post: post),
          ),
          if (post.courierFrom != null)
            Padding(
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.lg,
                0,
                AppSpacing.lg,
                AppSpacing.sm,
              ),
              child: _CourierTag(fromCity: post.courierFrom!),
            ),
          if (post.type == PostType.text)
            Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: AppSpacing.lg,
                vertical: AppSpacing.xs,
              ),
              child: Text(
                post.caption,
                style: AppText.textPostBody,
                maxLines: 4,
                overflow: TextOverflow.ellipsis,
              ),
            )
          else
            _buildMedia(post),
          Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: AppSpacing.lg,
              vertical: AppSpacing.sm,
            ),
            child: _PostActions(
              liked: isLiked,
              bookmarked: isBookmarked,
              isDownloading: _isDownloading,
              isDownloaded: _isDownloaded,
              onToggleLike: () => _toggleLike(),
              onComment: _openComments,
              onShare: () => showSharePostSheet(
                context,
                author: post.author,
                caption: post.caption,
              ),
              onToggleBookmark: () => feed?.toggleBookmark(post.id),
              onDownload: _triggerDownload,
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.lg,
              0,
              AppSpacing.lg,
              AppSpacing.md,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  applyDigits(
                    S.of(context).likesCount(likesCount),
                    digitMode: AppScope.settingsOf(context).digitMode,
                    languageCode: Localizations.localeOf(context).languageCode,
                  ),
                  style: AppText.bodySemiBold,
                ),
                if (post.type != PostType.text && post.caption.isNotEmpty) ...[
                  const SizedBox(height: 3),
                  Text(
                    post.caption,
                    style: AppText.secondaryPaper,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
                const SizedBox(height: 4),
                GestureDetector(
                  onTap: _openComments,
                  child: Text(
                    applyDigits(
                      S.of(context).viewComments(commentsCount),
                      digitMode: AppScope.settingsOf(context).digitMode,
                      languageCode: Localizations.localeOf(context)
                          .languageCode,
                    ),
                    style: AppText.caption,
                  ),
                ),
                const SizedBox(height: AppSpacing.sm),
                _SourceChip(nearbyCount: post.nearbyCount),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildMedia(Post post) {
    final feed = AppScope.feedOf(context);
    if (post.type == PostType.photo) {
      final bytes = feed?.getCachedBlob(post.blobHash);
      return Padding(
        padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
        child: GestureDetector(
          onDoubleTap: () => _toggleLike(fromDoubleTap: true),
          child: AspectRatio(
            aspectRatio: 4 / 5,
            child: Stack(
              fit: StackFit.expand,
              children: [
                if (bytes != null)
                  ClipRRect(
                    borderRadius: BorderRadius.circular(AppRadii.card),
                    child: Image.memory(bytes, fit: BoxFit.cover),
                  )
                else
                  MediaThumb(
                    seed: post.mediaSeeds.isNotEmpty ? post.mediaSeeds.first : 0,
                  ),
                Center(
                  child: AnimatedBuilder(
                    animation: _heartAnim,
                    builder: (context, _) {
                      if (_heartAnim.isDismissed) {
                        return const SizedBox.shrink();
                      }
                      return Opacity(
                        opacity: _heartOpacity.value,
                        child: Transform.scale(
                          scale: _heartScale.value,
                          child: const Icon(
                            PhosphorIconsFill.heart,
                            size: 72,
                            color: AppColors.paper,
                          ),
                        ),
                      );
                    },
                  ),
                ),
              ],
            ),
          ),
        ),
      );
    }

    if (post.type == PostType.carousel) {
      final total = post.blobHashes.isNotEmpty
          ? post.blobHashes.length
          : post.mediaSeeds.length;
      return Padding(
        padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
        child: Column(
          children: [
            AspectRatio(
              aspectRatio: 1,
              child: Stack(
                children: [
                  PageView.builder(
                    itemCount: total,
                    onPageChanged: (i) => setState(() => _carouselIndex = i),
                    itemBuilder: (context, i) {
                      final hash = i < post.blobHashes.length
                          ? post.blobHashes[i]
                          : null;
                      final bytes = feed?.getCachedBlob(hash);
                      if (bytes != null) {
                        return ClipRRect(
                          borderRadius: BorderRadius.circular(AppRadii.card),
                          child: Image.memory(bytes, fit: BoxFit.cover),
                        );
                      }
                      final seed = i < post.mediaSeeds.length
                          ? post.mediaSeeds[i]
                          : i;
                      return MediaThumb(seed: seed);
                    },
                  ),
                  PositionedDirectional(
                    top: AppSpacing.md,
                    end: AppSpacing.md,
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: AppSpacing.sm,
                        vertical: 3,
                      ),
                      decoration: BoxDecoration(
                        color: const Color(0xB80C0D0C),
                        borderRadius: BorderRadius.circular(AppRadii.pill),
                      ),
                      child: Text(
                        applyDigits(
                          '${_carouselIndex + 1}/$total',
                          digitMode: AppScope.settingsOf(context).digitMode,
                          languageCode: Localizations.localeOf(context)
                              .languageCode,
                        ),
                        style: AppText.micro.copyWith(color: AppColors.paper),
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: AppSpacing.sm),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: List.generate(total, (i) {
                final active = i == _carouselIndex;
                return Container(
                  width: 6,
                  height: 6,
                  margin: const EdgeInsets.symmetric(horizontal: 3),
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: active ? AppColors.accent : AppColors.hairline,
                  ),
                );
              }),
            ),
          ],
        ),
      );
    }

    // PostType.video
    final videoBytes = feed?.getCachedBlob(post.blobHash);
    if (videoBytes != null) {
      return Padding(
        padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
        child: AspectRatio(
          aspectRatio: 4 / 5,
          child: MeshVideoPlayer(
            videoBytes: videoBytes,
            fallbackSeed: post.mediaSeeds.isNotEmpty ? post.mediaSeeds.first : 0,
            duration: post.duration,
          ),
        ),
      );
    }

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
      child: GestureDetector(
        onTap: () => showComingSoonSheet(context),
        child: AspectRatio(
          aspectRatio: 4 / 5,
          child: MediaThumb(
            seed: post.mediaSeeds.isNotEmpty ? post.mediaSeeds.first : 0,
            duration: post.duration,
            child: Stack(
              children: [
                Center(
                  child: Container(
                    width: 56,
                    height: 56,
                    alignment: Alignment.center,
                    decoration: const BoxDecoration(
                      color: Color(0x990C0D0C),
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(
                      PhosphorIconsFill.play,
                      size: 26,
                      color: AppColors.paper,
                    ),
                  ),
                ),
                PositionedDirectional(
                  bottom: AppSpacing.sm,
                  end: AppSpacing.sm,
                  child: Container(
                    width: 28,
                    height: 28,
                    alignment: Alignment.center,
                    decoration: const BoxDecoration(
                      color: Color(0xB80C0D0C),
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(
                      PhosphorIconsRegular.speakerSlash,
                      size: 16,
                      color: AppColors.paper,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _PostHeader extends StatelessWidget {
  const _PostHeader({required this.post});

  final Post post;

  @override
  Widget build(BuildContext context) {
    final s = S.of(context);
    final feed = AppScope.feedOf(context);
    final identity = AppScope.identityOf(context);
    final isOwn = post.authorId.isNotEmpty && post.authorId == identity?.userId;

    return Row(
      children: [
        Expanded(
          child: GestureDetector(
            onTap: () => Navigator.of(context).push(
              MaterialPageRoute<void>(
                builder: (_) => UserProfileScreen(
                  userId: post.authorId,
                  fallbackName: post.author,
                ),
              ),
            ),
            child: Row(
              children: [
                Avatar(name: post.author, size: 40),
                const SizedBox(width: AppSpacing.md),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(post.author, style: AppText.listTitle),
                      Text(post.subline, style: AppText.micro),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
        if (feed != null && post.authorId.isNotEmpty)
          PopupMenuButton<String>(
            icon: const Icon(
              PhosphorIconsRegular.dotsThree,
              size: 24,
              color: AppColors.muted,
            ),
            color: AppColors.surface,
            padding: EdgeInsets.zero,
            onSelected: (v) {
              if (v == 'delete') {
                feed.deletePost(post.id);
              } else if (v == 'mute') {
                feed.muteUser(post.authorId);
              } else if (v == 'block') {
                feed.blockUser(post.authorId);
              }
            },
            itemBuilder: (_) => [
              if (isOwn)
                PopupMenuItem(
                  value: 'delete',
                  child: Text(
                    s.deletePost,
                    style: AppText.body.copyWith(color: AppColors.alert),
                  ),
                ),
              if (!isOwn) ...[
                PopupMenuItem(
                  value: 'mute',
                  child: Text(s.muteUser, style: AppText.body),
                ),
                PopupMenuItem(
                  value: 'block',
                  child: Text(
                    s.blockUser,
                    style: AppText.body.copyWith(color: AppColors.alert),
                  ),
                ),
              ],
            ],
          )
        else
          IconButton(
            onPressed: () => showComingSoonSheet(context),
            icon: const Icon(
              PhosphorIconsRegular.dotsThree,
              size: 24,
              color: AppColors.muted,
            ),
            padding: EdgeInsets.zero,
            constraints: const BoxConstraints(),
          ),
      ],
    );
  }
}

class _CourierTag extends StatelessWidget {
  const _CourierTag({required this.fromCity});

  final String fromCity;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.md,
        vertical: 4,
      ),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(AppRadii.pill),
        border: Border.all(color: AppColors.hairline, width: 1),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(
            PhosphorIconsRegular.train,
            size: 14,
            color: AppColors.accent,
          ),
          const SizedBox(width: 6),
          Text(
            S.of(context).courierFrom(fromCity),
            style: AppText.micro.copyWith(color: AppColors.paper),
          ),
        ],
      ),
    );
  }
}

class _PostActions extends StatelessWidget {
  const _PostActions({
    required this.liked,
    required this.bookmarked,
    required this.isDownloading,
    required this.isDownloaded,
    required this.onToggleLike,
    required this.onComment,
    required this.onShare,
    required this.onToggleBookmark,
    required this.onDownload,
  });

  final bool liked;
  final bool bookmarked;
  final bool isDownloading;
  final bool isDownloaded;
  final VoidCallback onToggleLike;
  final VoidCallback onComment;
  final VoidCallback onShare;
  final VoidCallback onToggleBookmark;
  final VoidCallback onDownload;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        GestureDetector(
          onTap: onToggleLike,
          child: Icon(
            liked ? PhosphorIconsFill.heart : PhosphorIconsRegular.heart,
            size: 24,
            color: liked ? AppColors.accent : AppColors.paper,
          ),
        ),
        const SizedBox(width: AppSpacing.lg),
        GestureDetector(
          onTap: onComment,
          child: const Icon(
            PhosphorIconsRegular.chatCircle,
            size: 24,
            color: AppColors.paper,
          ),
        ),
        const SizedBox(width: AppSpacing.lg),
        GestureDetector(
          onTap: onShare,
          child: const Icon(
            PhosphorIconsRegular.shareFat,
            size: 24,
            color: AppColors.paper,
          ),
        ),
        const Spacer(),
        GestureDetector(
          onTap: onToggleBookmark,
          child: Icon(
            bookmarked
                ? PhosphorIconsFill.bookmarkSimple
                : PhosphorIconsRegular.bookmarkSimple,
            size: 24,
            color: bookmarked ? AppColors.accent : AppColors.paper,
          ),
        ),
        const SizedBox(width: AppSpacing.md),
        GestureDetector(
          onTap: onDownload,
          child: isDownloading
              ? const SizedBox(
                  width: 22,
                  height: 22,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    color: AppColors.accent,
                  ),
                )
              : Icon(
                  isDownloaded
                      ? PhosphorIconsFill.checkCircle
                      : PhosphorIconsRegular.downloadSimple,
                  size: 24,
                  color: isDownloaded ? AppColors.accent : AppColors.paper,
                ),
        ),
      ],
    );
  }
}

class _SourceChip extends StatelessWidget {
  const _SourceChip({required this.nearbyCount});

  final int nearbyCount;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.md,
        vertical: 5,
      ),
      decoration: BoxDecoration(
        color: AppColors.raised,
        borderRadius: BorderRadius.circular(AppRadii.pill),
        border: Border.all(color: AppColors.hairline, width: 1),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 6,
            height: 6,
            decoration: const BoxDecoration(
              color: AppColors.online,
              shape: BoxShape.circle,
            ),
          ),
          const SizedBox(width: 6),
          Text(
            applyDigits(
              S.of(context).nearbySource(nearbyCount),
              digitMode: AppScope.settingsOf(context).digitMode,
              languageCode: Localizations.localeOf(context).languageCode,
            ),
            style: AppText.micro.copyWith(color: AppColors.paper),
          ),
        ],
      ),
    );
  }
}
