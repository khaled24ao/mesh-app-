import 'dart:math';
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
import '../videos/videos_screen.dart';
import 'post_card.dart';
import 'story_viewer.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen>
    with AutomaticKeepAliveClientMixin {
  late List<StoryItem> _stories;
  late List<Post> _posts;
  int _syncNearbyCount = 4;
  bool _syncedJustNow = false;
  int _refreshCycle = 0;

  @override
  bool get wantKeepAlive => true;

  @override
  void initState() {
    super.initState();
    _stories = List.of(HomeRepository.getStories());
    _posts = List.of(HomeRepository.getPosts());
  }

  Future<void> _handleRefresh() async {
    await Future<void>.delayed(const Duration(milliseconds: 1200));
    if (!mounted) return;
    final random = Random();
    final nearbyN = 3 + random.nextInt(5); // 3 to 7
    final pool = HomeRepository.getRefreshPool();
    final prependCount = 1 + (_refreshCycle % 2); // 1 or 2 new posts
    _refreshCycle++;

    setState(() {
      _syncNearbyCount = nearbyN;
      _syncedJustNow = true;
      for (var i = 0; i < prependCount && i < pool.length; i++) {
        final candidate = pool[i];
        final updated = Post(
          id: '${candidate.id}_$_refreshCycle',
          author: candidate.author,
          subline: candidate.subline,
          type: candidate.type,
          mediaSeeds: candidate.mediaSeeds,
          caption: candidate.caption,
          likes: candidate.likes,
          comments: candidate.comments,
          nearbyCount: candidate.nearbyCount,
          courierFrom: candidate.courierFrom,
          duration: candidate.duration,
        );
        _posts.insert(0, updated);
      }
    });
  }

  void _openStory(int index) {
    Navigator.of(context).push(
      PageRouteBuilder<void>(
        transitionDuration: kRouteTransitionDuration,
        pageBuilder: (context, _, _) => StoryViewer(
          stories: _stories,
          initialIndex: index,
          onStorySeen: (seenIdx) {
            if (!mounted) return;
            final s = _stories[seenIdx];
            if (!s.seen) {
              setState(() {
                _stories[seenIdx] = StoryItem(
                  id: s.id,
                  name: s.name,
                  timeAgo: s.timeAgo,
                  mediaSeed: s.mediaSeed,
                  isOwn: s.isOwn,
                  seen: true,
                );
              });
            }
          },
        ),
      ),
    );
  }

  void _openVideos() {
    Navigator.of(context).push(
      PageRouteBuilder<void>(
        transitionDuration: kRouteTransitionDuration,
        pageBuilder: (context, _, _) => const VideosScreen(),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    super.build(context);
    final s = S.of(context);
    final settings = AppScope.settingsOf(context);
    final lang = Localizations.localeOf(context).languageCode;
    final topPad = MediaQuery.paddingOf(context).top;

    final syncText = _syncedJustNow
        ? applyDigits(
            s.syncNow(_syncNearbyCount),
            digitMode: settings.digitMode,
            languageCode: lang,
          )
        : applyDigits(
            s.syncDefault(_syncNearbyCount, s.relativeMinutes(3)),
            digitMode: settings.digitMode,
            languageCode: lang,
          );

    return RefreshIndicator(
      color: AppColors.accent,
      backgroundColor: AppColors.surface,
      onRefresh: _handleRefresh,
      child: CustomScrollView(
        slivers: [
          SliverToBoxAdapter(
            child: Padding(
              padding: EdgeInsets.only(top: topPad),
              child: _HomeTopBar(
                onCreateTap: () => showComingSoonSheet(context),
                onVideosTap: _openVideos,
                onBellTap: () => showComingSoonSheet(context),
              ),
            ),
          ),
          SliverToBoxAdapter(
            child: _SyncStrip(
              text: syncText,
              onRefreshTap: _handleRefresh,
            ),
          ),
          SliverToBoxAdapter(
            child: _StoriesStrip(
              stories: _stories,
              onStoryTap: _openStory,
            ),
          ),
          const SliverToBoxAdapter(child: HairlineDivider()),
          SliverList.builder(
            itemCount: _posts.length,
            itemBuilder: (context, index) {
              final post = _posts[index];
              return Padding(
                key: ValueKey(post.id),
                padding: const EdgeInsets.fromLTRB(
                  AppSpacing.md,
                  AppSpacing.sm,
                  AppSpacing.md,
                  AppSpacing.xs,
                ),
                child: Container(
                  decoration: BoxDecoration(
                    color: AppColors.surface,
                    borderRadius: BorderRadius.circular(AppRadii.card),
                    border: Border.all(color: AppColors.hairline, width: 1),
                  ),
                  child: PostCard(post: post),
                ),
              );
            },
          ),
          const SliverToBoxAdapter(child: SizedBox(height: AppSpacing.lg)),
        ],
      ),
    );
  }
}

class _HomeTopBar extends StatelessWidget {
  const _HomeTopBar({
    required this.onCreateTap,
    required this.onVideosTap,
    required this.onBellTap,
  });

  final VoidCallback onCreateTap;
  final VoidCallback onVideosTap;
  final VoidCallback onBellTap;

  @override
  Widget build(BuildContext context) {
    final s = S.of(context);
    return Container(
      height: 64,
      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
      child: Row(
        children: [
          Flexible(child: ScreenTitle(s.homeTitle, fontSize: 26)),
          const SizedBox(width: AppSpacing.md),
          CircleOutlineButton(onTap: onCreateTap),
          const Spacer(),
          IconButton(
            key: const Key('home_videos_btn'),
            onPressed: onVideosTap,
            icon: const Icon(
              PhosphorIconsRegular.monitorPlay,
              size: 24,
              color: AppColors.paper,
            ),
          ),
          Stack(
            clipBehavior: Clip.none,
            children: [
              IconButton(
                onPressed: onBellTap,
                icon: const Icon(
                  PhosphorIconsRegular.bell,
                  size: 24,
                  color: AppColors.paper,
                ),
              ),
              PositionedDirectional(
                top: 10,
                end: 10,
                child: Container(
                  width: 6,
                  height: 6,
                  decoration: const BoxDecoration(
                    color: AppColors.accent,
                    shape: BoxShape.circle,
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _SyncStrip extends StatelessWidget {
  const _SyncStrip({
    required this.text,
    required this.onRefreshTap,
  });

  final String text;
  final VoidCallback onRefreshTap;

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.fromLTRB(
        AppSpacing.lg,
        0,
        AppSpacing.lg,
        AppSpacing.xs,
      ),
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.md,
        vertical: 7,
      ),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(AppRadii.pill),
        border: Border.all(color: AppColors.hairline, width: 1),
      ),
      child: Row(
        children: [
          Container(
            width: 7,
            height: 7,
            decoration: const BoxDecoration(
              color: AppColors.online,
              shape: BoxShape.circle,
            ),
          ),
          const SizedBox(width: AppSpacing.sm),
          Expanded(
            child: Text(
              text,
              key: const Key('home_sync_text'),
              style: AppText.caption.copyWith(color: AppColors.paper),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ),
          GestureDetector(
            onTap: onRefreshTap,
            child: const Icon(
              PhosphorIconsRegular.arrowsClockwise,
              size: 16,
              color: AppColors.accent,
            ),
          ),
        ],
      ),
    );
  }
}

class _StoriesStrip extends StatelessWidget {
  const _StoriesStrip({
    required this.stories,
    required this.onStoryTap,
  });

  final List<StoryItem> stories;
  final ValueChanged<int> onStoryTap;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 114,
      child: ListView.builder(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.lg,
          vertical: AppSpacing.sm,
        ),
        itemCount: stories.length,
        itemBuilder: (context, index) {
          final story = stories[index];
          return Padding(
            padding: const EdgeInsetsDirectional.only(end: AppSpacing.md),
            child: GestureDetector(
              key: Key('story_item_$index'),
              onTap: () => onStoryTap(index),
              child: SizedBox(
                width: 70,
                child: Column(
                  children: [
                    _StoryAvatar(story: story),
                    const SizedBox(height: 6),
                    Text(
                      story.isOwn ? S.of(context).yourStory : story.name,
                      style: AppText.micro.copyWith(color: AppColors.paper),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      textAlign: TextAlign.center,
                    ),
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}

class _StoryAvatar extends StatelessWidget {
  const _StoryAvatar({required this.story});

  final StoryItem story;

  @override
  Widget build(BuildContext context) {
    if (story.isOwn) {
      return Stack(
        clipBehavior: Clip.none,
        children: [
          Avatar(name: story.name, size: 64),
          PositionedDirectional(
            bottom: 0,
            end: 0,
            child: Container(
              width: 20,
              height: 20,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: AppColors.accent,
                shape: BoxShape.circle,
                border: Border.all(color: AppColors.ink, width: 2),
              ),
              child: const Icon(
                PhosphorIconsBold.plus,
                size: 11,
                color: AppColors.ink,
              ),
            ),
          ),
        ],
      );
    }

    return Avatar(
      name: story.name,
      size: 56,
      ringState:
          story.seen ? AvatarRingState.lastSeen : AvatarRingState.storyUnseen,
    );
  }
}
