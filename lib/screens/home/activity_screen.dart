import 'package:flutter/material.dart';
import 'package:phosphoricons_flutter/phosphoricons_flutter.dart';

import '../../app/app_scope.dart';
import '../../app/feed_controller.dart';
import '../../core/theme.dart';
import '../../data/models.dart';
import '../../l10n/app_localizations.dart';
import '../../widgets/avatar.dart';
import '../../widgets/common_widgets.dart';
import '../me/user_profile_screen.dart';

/// Notifications & social activity feed (likes, comments, new followers).
class ActivityScreen extends StatefulWidget {
  const ActivityScreen({super.key});

  @override
  State<ActivityScreen> createState() => _ActivityScreenState();
}

class _ActivityScreenState extends State<ActivityScreen> {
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
    final items = _feed?.activities ?? const [];

    return Scaffold(
      backgroundColor: AppColors.ink,
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.sm,
                AppSpacing.md,
                AppSpacing.lg,
                AppSpacing.md,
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
                  const SizedBox(width: AppSpacing.xs),
                  Expanded(child: ScreenTitle(s.activityTitle)),
                ],
              ),
            ),
            const HairlineDivider(),
            Expanded(
              child: items.isEmpty
                  ? Center(
                      child: Text(
                        s.activityEmpty,
                        style: AppText.secondary.copyWith(color: AppColors.muted),
                      ),
                    )
                  : ListView.separated(
                      padding: const EdgeInsets.all(AppSpacing.lg),
                      itemCount: items.length,
                      separatorBuilder: (_, _) =>
                          const SizedBox(height: AppSpacing.md),
                      itemBuilder: (context, i) {
                        final item = items[i];
                        final subtitle = switch (item.type) {
                          ActivityType.like => s.activityLiked,
                          ActivityType.comment =>
                            s.activityCommented(item.previewText),
                          ActivityType.follow => s.activityFollowed,
                        };
                        final icon = switch (item.type) {
                          ActivityType.like => PhosphorIconsFill.heart,
                          ActivityType.comment => PhosphorIconsFill.chatCircle,
                          ActivityType.follow => PhosphorIconsFill.userPlus,
                        };
                        return InkWell(
                          onTap: () => Navigator.of(context).push(
                            MaterialPageRoute<void>(
                              builder: (_) => UserProfileScreen(
                                userId: item.actorId,
                                fallbackName: item.actorName,
                              ),
                            ),
                          ),
                          child: Row(
                            children: [
                              Avatar(
                                name: item.actorName,
                                size: 42,
                              ),
                              const SizedBox(width: AppSpacing.md),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(item.actorName, style: AppText.itemTitle),
                                    Text(
                                      subtitle,
                                      style: AppText.secondary.copyWith(
                                        color: AppColors.muted,
                                      ),
                                      maxLines: 2,
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                  ],
                                ),
                              ),
                              Icon(icon, size: 18, color: AppColors.accent),
                            ],
                          ),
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
