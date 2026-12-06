import 'dart:math';

import 'package:flutter/material.dart';
import 'package:phosphoricons_flutter/phosphoricons_flutter.dart';

import '../../app/app_scope.dart';
import '../../app/feed_controller.dart';
import '../../core/constants.dart';
import '../../core/formatting.dart';
import '../../core/theme.dart';
import '../../data/mock_data.dart';
import '../../data/models.dart';
import '../../l10n/app_localizations.dart';
import '../../widgets/avatar.dart';
import '../../widgets/common_widgets.dart';
import '../videos/videos_screen.dart';
import 'activity_screen.dart';
import 'composer_sheet.dart';
import 'post_card.dart';
import 'search_screen.dart';
import 'story_viewer.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen>
    with AutomaticKeepAliveClientMixin {
  late List<StoryItem> _stories;
  int _syncNearbyCount = 4;
  bool _syncedJustNow = false;
  FeedController? _feed;

  @override
  bool get wantKeepAlive => true;

  @override
  void initState() {
    super.initState();
    _stories = List.of(HomeRepository.getStories());
  }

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
    super.dispose();
  }

  List<Post> get _posts => _feed?.posts ?? HomeRepository.getPosts();

  Future<void> _handleRefresh() async {
    // Trigger a real nearby sync if available.
    final nearby = AppScope.nearbyOf(context);
    if (nearby != null && nearby.peers.isNotEmpty) {
      try {
        await nearby.syncWithPeer(nearby.peers.first);
      } catch (_) {
        // Sync failed — fall through to mock refresh.
      }
    } else {
      await Future<void>.delayed(const Duration(milliseconds: 1200));
    }
    if (!mounted) return;
    final random = Random();
    final nearbyN = 3 + random.nextInt(5); // 3 to 7

    setState(() {
      _syncNearbyCount = nearbyN;
      _syncedJustNow = true;
    });
  }

  List<StoryItem> get _allStories {
    if (_feed == null) return _stories;
    final myName = AppScope.identityOf(context)?.displayName ?? '';
    final own = StoryItem(
      id: 'own_story',
      name: myName.isNotEmpty ? myName : 'Mesh',
      timeAgo: '',
      mediaSeed: 0,
      isOwn: true,
    );
    return [own, ..._feed!.activeStories];
  }

  void _openStory(int index) {
    final stories = _allStories;
    if (index < stories.length && stories[index].isOwn && _feed != null) {
      showModalBottomSheet<bool>(
        context: context,
        isScrollControlled: true,
        backgroundColor: AppColors.surface,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(
            top: Radius.circular(AppRadii.sheetTop),
          ),
        ),
        builder: (_) => const ComposerSheet(isStory: true),
      );
      return;
    }
    Navigator.of(context).push(
      PageRouteBuilder<void>(
        transitionDuration: kRouteTransitionDuration,
        pageBuilder: (context, _, _) => StoryViewer(
          stories: stories,
          initialIndex: index,
          onStorySeen: (seenIdx) {
            if (!mounted) return;
            final target = stories[seenIdx];
            final mockIdx = _stories.indexWhere((m) => m.id == target.id);
            if (mockIdx != -1 && !_stories[mockIdx].seen) {
              setState(() {
                _stories[mockIdx] = StoryItem(
                  id: target.id,
                  name: target.name,
                  timeAgo: target.timeAgo,
                  mediaSeed: target.mediaSeed,
                  isOwn: target.isOwn,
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

  void _openActivity() {
    Navigator.of(context).push(
      PageRouteBuilder<void>(
        transitionDuration: kRouteTransitionDuration,
        pageBuilder: (context, _, _) => const ActivityScreen(),
      ),
    );
  }

  void _openSearch() {
    Navigator.of(context).push(
      PageRouteBuilder<void>(
        transitionDuration: kRouteTransitionDuration,
        pageBuilder: (context, _, _) => const SearchExploreScreen(),
      ),
    );
  }

  void _openComposer() {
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
  }

  @override
  Widget build(BuildContext context) {
    super.build(context);
    final s = S.of(context);
    final settings = AppScope.settingsOf(context);
    final lang = Localizations.localeOf(context).languageCode;
    final topPad = MediaQuery.paddingOf(context).top;

    final nearbyCount =
        AppScope.nearbyOf(context)?.peers.length ?? _syncNearbyCount;
    final syncText = _syncedJustNow
        ? applyDigits(
            s.syncNow(nearbyCount),
            digitMode: settings.digitMode,
            languageCode: lang,
          )
        : applyDigits(
            s.syncDefault(nearbyCount, s.relativeMinutes(3)),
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
                onCreateTap: _openComposer,
                onSearchTap: _openSearch,
                onVideosTap: _openVideos,
                onBellTap: _openActivity,
              ),
            ),
          ),
          SliverToBoxAdapter(
            child: _SyncStrip(text: syncText, onRefreshTap: _handleRefresh),
          ),
          SliverToBoxAdapter(
            child: _StoriesStrip(stories: _allStories, onStoryTap: _openStory),
          ),
          const SliverToBoxAdapter(child: HairlineDivider()),
          if (_posts.isEmpty)
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.all(AppSpacing.xl),
                child: Column(
                  children: [
                    const Icon(
                      PhosphorIconsRegular.images,
                      size: 44,
                      color: AppColors.muted,
                    ),
                    const SizedBox(height: AppSpacing.md),
                    Text(
                      s.composerHint,
                      style: AppText.secondary,
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: AppSpacing.md),
                    ElevatedButton.icon(
                      onPressed: _openComposer,
                      icon: const Icon(PhosphorIconsBold.plus, size: 18),
                      label: Text('${s.composerPost} +'),
                    ),
                  ],
                ),
              ),
            )
          else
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
    required this.onSearchTap,
    required this.onVideosTap,
    required this.onBellTap,
  });

  final VoidCallback onCreateTap;
  final VoidCallback onSearchTap;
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
            key: const Key('home_search_btn'),
            onPressed: onSearchTap,
            icon: const Icon(
              PhosphorIconsRegular.magnifyingGlass,
              size: 24,
              color: AppColors.paper,
            ),
          ),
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
  const _SyncStrip({required this.text, required this.onRefreshTap});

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
  const _StoriesStrip({required this.stories, required this.onStoryTap});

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
      ringState: story.seen
          ? AvatarRingState.lastSeen
          : AvatarRingState.storyUnseen,
    );
  }
}
