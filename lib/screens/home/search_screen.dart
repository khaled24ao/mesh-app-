import 'package:flutter/material.dart';
import 'package:phosphoricons_flutter/phosphoricons_flutter.dart';

import '../../app/app_scope.dart';
import '../../core/theme.dart';
import '../../l10n/app_localizations.dart';
import '../../widgets/avatar.dart';
import '../../widgets/common_widgets.dart';
import '../me/user_profile_screen.dart';
import 'post_card.dart';

/// Search people, #hashtags, and posts synced across the Mesh.
class SearchExploreScreen extends StatefulWidget {
  const SearchExploreScreen({super.key, this.initialQuery = ''});

  final String initialQuery;

  @override
  State<SearchExploreScreen> createState() => _SearchExploreScreenState();
}

class _SearchExploreScreenState extends State<SearchExploreScreen> {
  late final TextEditingController _queryCtrl;

  @override
  void initState() {
    super.initState();
    _queryCtrl = TextEditingController(text: widget.initialQuery);
  }

  @override
  void dispose() {
    _queryCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final s = S.of(context);
    final feed = AppScope.feedOf(context);
    final q = _queryCtrl.text;
    final people = feed?.searchProfiles(q) ?? const [];
    final posts = feed?.searchPosts(q) ?? const [];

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
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: AppSpacing.md,
                      ),
                      decoration: BoxDecoration(
                        color: AppColors.surface,
                        borderRadius: BorderRadius.circular(AppRadii.pill),
                        border: Border.all(color: AppColors.hairline),
                      ),
                      child: TextField(
                        key: const Key('search_input'),
                        controller: _queryCtrl,
                        autofocus: true,
                        style: AppText.body,
                        decoration: InputDecoration(
                          hintText: s.searchHint,
                          hintStyle: AppText.secondary.copyWith(
                            color: AppColors.muted,
                          ),
                          border: InputBorder.none,
                          icon: const Icon(
                            PhosphorIconsRegular.magnifyingGlass,
                            size: 18,
                            color: AppColors.muted,
                          ),
                        ),
                        onChanged: (_) => setState(() {}),
                      ),
                    ),
                  ),
                ],
              ),
            ),
            Expanded(
              child: (people.isEmpty && posts.isEmpty)
                  ? Center(
                      child: Text(
                        s.searchEmpty,
                        style: AppText.secondary.copyWith(color: AppColors.muted),
                      ),
                    )
                  : ListView(
                      children: [
                        if (people.isNotEmpty) ...[
                          Padding(
                            padding: const EdgeInsets.fromLTRB(
                              AppSpacing.lg,
                              AppSpacing.md,
                              AppSpacing.lg,
                              AppSpacing.sm,
                            ),
                            child: Text(s.searchPeople, style: AppText.caption),
                          ),
                          ...people.map(
                            (u) => ListTile(
                              leading: Avatar(
                                name: u.displayName,
                                size: 40,
                              ),
                              title: Text(u.displayName, style: AppText.itemTitle),
                              subtitle: Text(
                                u.handle,
                                style: AppText.secondary.copyWith(
                                  color: AppColors.muted,
                                ),
                              ),
                              onTap: () => Navigator.of(context).push(
                                MaterialPageRoute<void>(
                                  builder: (_) => UserProfileScreen(
                                    userId: u.userId,
                                    fallbackName: u.displayName,
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ],
                        if (posts.isNotEmpty) ...[
                          Padding(
                            padding: const EdgeInsets.fromLTRB(
                              AppSpacing.lg,
                              AppSpacing.md,
                              AppSpacing.lg,
                              AppSpacing.sm,
                            ),
                            child: Text(s.searchPosts, style: AppText.caption),
                          ),
                          ...posts.map(
                            (p) => Padding(
                              padding: const EdgeInsets.symmetric(
                                horizontal: AppSpacing.md,
                                vertical: AppSpacing.xs,
                              ),
                              child: Container(
                                decoration: BoxDecoration(
                                  color: AppColors.surface,
                                  borderRadius:
                                      BorderRadius.circular(AppRadii.card),
                                  border: Border.all(color: AppColors.hairline),
                                ),
                                child: PostCard(post: p),
                              ),
                            ),
                          ),
                        ],
                      ],
                    ),
            ),
          ],
        ),
      ),
    );
  }
}
