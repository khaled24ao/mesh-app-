import 'package:flutter/material.dart';
import 'package:phosphoricons_flutter/phosphoricons_flutter.dart';

import '../../app/app_scope.dart';
import '../../app/feed_controller.dart';
import '../../core/formatting.dart';
import '../../core/theme.dart';
import '../../l10n/app_localizations.dart';
import '../../widgets/avatar.dart';
import '../../widgets/common_widgets.dart';
import '../../widgets/media_thumb.dart';
import '../chats/dm_chat_screen.dart';

/// Displays any peer's profile (avatar, bio, stats, posts grid, Follow, Mute, Block).
class UserProfileScreen extends StatefulWidget {
  const UserProfileScreen({
    super.key,
    required this.userId,
    required this.fallbackName,
  });

  final String userId;
  final String fallbackName;

  @override
  State<UserProfileScreen> createState() => _UserProfileScreenState();
}

class _UserProfileScreenState extends State<UserProfileScreen> {
  FeedController? _feed;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final feed = AppScope.feedOf(context);
    if (feed != _feed) {
      _feed?.removeListener(_onChanged);
      _feed = feed;
      _feed?.addListener(_onChanged);
    }
  }

  void _onChanged() {
    if (mounted) setState(() {});
  }

  @override
  void dispose() {
    _feed?.removeListener(_onChanged);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final s = S.of(context);
    final settings = AppScope.settingsOf(context);
    final lang = Localizations.localeOf(context).languageCode;
    final feed = _feed;
    final profile = feed?.profileFor(widget.userId);
    final displayName = profile?.displayName ?? widget.fallbackName;
    final handle = profile?.handle ??
        (widget.userId.isNotEmpty
            ? '@${widget.userId.substring(0, widget.userId.length.clamp(0, 8))}'
            : '@mesh');
    final bio = profile?.bio ?? '';
    final avatarBytes = feed?.getCachedBlob(profile?.avatarBlobHash);
    final userPosts = (feed?.posts ?? const [])
        .where((p) => p.authorId == widget.userId || p.author == displayName)
        .toList();
    final followers = feed?.followersCount(widget.userId) ?? 0;
    final following = feed?.followingCount(widget.userId) ?? 0;
    final isFollowing = feed?.isFollowing(widget.userId) ?? false;
    final isMuted = feed?.isMuted(widget.userId) ?? false;
    final isBlocked = feed?.isBlocked(widget.userId) ?? false;

    return Scaffold(
      backgroundColor: AppColors.ink,
      body: SafeArea(
        child: CustomScrollView(
          slivers: [
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(
                  AppSpacing.sm,
                  AppSpacing.md,
                  AppSpacing.md,
                  AppSpacing.sm,
                ),
                child: Row(
                  children: [
                    IconButton(
                      onPressed: () => Navigator.of(context).pop(),
                      icon: const DirectionalIcon(
                        PhosphorIconsRegular.arrowLeft,
                        size: 24,
                        color: AppColors.paper,
                      ),
                    ),
                    Expanded(
                      child: Text(
                        handle,
                        style: AppText.itemTitle,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    if (widget.userId.isNotEmpty)
                      PopupMenuButton<String>(
                        icon: const Icon(
                          PhosphorIconsRegular.dotsThreeVertical,
                          color: AppColors.paper,
                        ),
                        color: AppColors.surface,
                        onSelected: (value) {
                          if (value == 'mute') {
                            if (isMuted) {
                              feed?.unmuteUser(widget.userId);
                            } else {
                              feed?.muteUser(widget.userId);
                            }
                          } else if (value == 'block') {
                            if (isBlocked) {
                              feed?.unblockUser(widget.userId);
                            } else {
                              feed?.blockUser(widget.userId);
                              Navigator.of(context).pop();
                            }
                          }
                        },
                        itemBuilder: (_) => [
                          PopupMenuItem(
                            value: 'mute',
                            child: Text(
                              isMuted ? s.unmuteUser : s.muteUser,
                              style: AppText.body,
                            ),
                          ),
                          PopupMenuItem(
                            value: 'block',
                            child: Text(
                              isBlocked ? s.unblockUser : s.blockUser,
                              style: AppText.body.copyWith(
                                color: AppColors.alert,
                              ),
                            ),
                          ),
                        ],
                      ),
                  ],
                ),
              ),
            ),
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        if (avatarBytes != null)
                          ClipOval(
                            child: Image.memory(
                              avatarBytes,
                              width: 72,
                              height: 72,
                              fit: BoxFit.cover,
                            ),
                          )
                        else
                          Avatar(
                            name: displayName,
                            size: 72,
                          ),
                        const SizedBox(width: AppSpacing.lg),
                        Expanded(
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.spaceAround,
                            children: [
                              _Stat(
                                count: formatNumber(
                                  userPosts.length,
                                  digitMode: settings.digitMode,
                                  languageCode: lang,
                                ),
                                label: s.postsLabel,
                              ),
                              _Stat(
                                count: formatNumber(
                                  followers,
                                  digitMode: settings.digitMode,
                                  languageCode: lang,
                                ),
                                label: s.followersLabel,
                              ),
                              _Stat(
                                count: formatNumber(
                                  following,
                                  digitMode: settings.digitMode,
                                  languageCode: lang,
                                ),
                                label: s.followingLabel,
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: AppSpacing.md),
                    Text(displayName, style: AppText.itemTitle),
                    if (bio.isNotEmpty) ...[
                      const SizedBox(height: 4),
                      Text(bio, style: AppText.body),
                    ],
                    const SizedBox(height: AppSpacing.md),
                    if (widget.userId.isNotEmpty)
                      Row(
                        children: [
                          Expanded(
                            child: ElevatedButton(
                              key: const Key('user_profile_follow_btn'),
                              style: ElevatedButton.styleFrom(
                                backgroundColor: isFollowing
                                    ? AppColors.surface
                                    : AppColors.accent,
                                foregroundColor: isFollowing
                                    ? AppColors.paper
                                    : AppColors.ink,
                                side: isFollowing
                                    ? const BorderSide(color: AppColors.hairline)
                                    : null,
                              ),
                              onPressed: () => feed?.toggleFollow(widget.userId),
                              child: Text(isFollowing ? s.following : s.follow),
                            ),
                          ),
                          const SizedBox(width: AppSpacing.sm),
                          Expanded(
                            child: OutlinedButton(
                              key: const Key('user_profile_message_btn'),
                              style: OutlinedButton.styleFrom(
                                foregroundColor: AppColors.paper,
                                side: const BorderSide(color: AppColors.hairline),
                              ),
                              onPressed: () => Navigator.of(context).push(
                                MaterialPageRoute<void>(
                                  builder: (_) => DmChatScreen(
                                    peerId: widget.userId,
                                    peerName: displayName,
                                  ),
                                ),
                              ),
                              child: Text(s.messageUser),
                            ),
                          ),
                        ],
                      ),
                    const SizedBox(height: AppSpacing.lg),
                  ],
                ),
              ),
            ),
            SliverPadding(
              padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
              sliver: SliverGrid.builder(
                gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: 3,
                  mainAxisSpacing: 4,
                  crossAxisSpacing: 4,
                ),
                itemCount: userPosts.length,
                itemBuilder: (context, i) {
                  final post = userPosts[i];
                  final bytes = feed?.getCachedBlob(post.blobHash);
                  if (bytes != null) {
                    return Image.memory(bytes, fit: BoxFit.cover);
                  }
                  return MediaThumb(
                    seed: post.mediaSeeds.isNotEmpty ? post.mediaSeeds.first : i,
                    borderRadius: 4,
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Stat extends StatelessWidget {
  const _Stat({required this.count, required this.label});

  final String count;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Text(count, style: AppText.itemTitle),
        const SizedBox(height: 2),
        Text(label, style: AppText.caption),
      ],
    );
  }
}
