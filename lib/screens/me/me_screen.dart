import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:phosphoricons_flutter/phosphoricons_flutter.dart';

import '../../app/app_scope.dart';
import '../../app/feed_controller.dart';
import '../../core/constants.dart';
import '../../core/formatting.dart';
import '../../core/theme.dart';
import '../../data/mock_data.dart';
import '../../l10n/app_localizations.dart';
import '../../widgets/avatar.dart';
import '../../widgets/common_widgets.dart';
import '../../widgets/media_thumb.dart';
import '../settings/settings_screen.dart';
import 'edit_profile_screen.dart';

class MeScreen extends StatefulWidget {
  const MeScreen({super.key});

  @override
  State<MeScreen> createState() => _MeScreenState();
}

class _MeScreenState extends State<MeScreen>
    with AutomaticKeepAliveClientMixin {
  bool _runInBackground = true;
  bool _hostMode = false;
  double _downloadedGb = MeRepository.downloadedFromOthersGb;
  int _batteryPercent = MeRepository.batteryPercent;
  FeedController? _feed;

  @override
  void initState() {
    super.initState();
    _loadBattery();
  }

  Future<void> _loadBattery() async {
    if (kIsWeb || !Platform.isAndroid) return;
    try {
      const ch = MethodChannel('com.example.mesh_app/connectivity');
      final level = await ch.invokeMethod<int>('getBatteryLevel');
      if (mounted && level != null && level > 0) {
        setState(() => _batteryPercent = level);
      }
    } catch (_) {}
  }

  @override
  bool get wantKeepAlive => true;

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

  Future<void> _clearDownloaded() async {
    await _feed?.clearDownloadedCache();
    if (!mounted) return;
    setState(() {
      _downloadedGb = 0.0;
    });
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(S.of(context).clearDownloadedDone),
        backgroundColor: AppColors.surface,
      ),
    );
  }

  void _openEditProfile() {
    Navigator.of(context).push(
      PageRouteBuilder<void>(
        transitionDuration: kRouteTransitionDuration,
        pageBuilder: (context, _, _) => const EditProfileScreen(),
      ),
    );
  }

  void _openSettings() {
    Navigator.of(context).push(
      PageRouteBuilder<void>(
        transitionDuration: kRouteTransitionDuration,
        pageBuilder: (context, _, _) => const SettingsScreen(),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    super.build(context);
    final s = S.of(context);
    final settings = AppScope.settingsOf(context);
    final identity = AppScope.identityOf(context);
    final lang = Localizations.localeOf(context).languageCode;
    final topPad = MediaQuery.paddingOf(context).top;
    final uploads = _feed == null ? MeRepository.getMyUploads() : const [];
    final myPosts = _feed?.myPosts ?? const [];
    final nearbyDevices = _feed != null
        ? (AppScope.nearbyOf(context)?.peers.length ?? 0)
        : MeRepository.deviceCount;
    final sharedCount = _feed != null
        ? '${myPosts.length}'
        : MeRepository.sharedToday;
    final pinnedGb = (_feed?.pinnedBytes ?? 0) / (1024 * 1024 * 1024);
    final cachedGb = (_feed?.cachedBytes ?? 0) / (1024 * 1024 * 1024);
    final myGb = _feed != null ? pinnedGb : (MeRepository.myVideosGb + pinnedGb);
    final othersGb = _feed != null ? cachedGb : (_downloadedGb + cachedGb);
    final usedTotal = myGb + othersGb;
    final myRatio = (myGb / MeRepository.totalStorageGb).clamp(0.01, 1.0);
    final othersRatio = (othersGb / MeRepository.totalStorageGb).clamp(0.0, 1.0);
    final displayName = identity?.displayName ?? MeRepository.name;
    final displayHandle = identity?.handle ?? MeRepository.handle;
    final batteryColor = _batteryPercent < 20
        ? AppColors.alert
        : AppColors.paper;

    return CustomScrollView(
      slivers: [
        SliverToBoxAdapter(
          child: Padding(
            padding: EdgeInsets.fromLTRB(
              AppSpacing.lg,
              topPad + AppSpacing.md,
              AppSpacing.lg,
              AppSpacing.md,
            ),
            child: Row(
              children: [
                Expanded(child: ScreenTitle(s.meTitle)),
                IconButton(
                  key: const Key('me_settings_btn'),
                  onPressed: _openSettings,
                  icon: const Icon(
                    PhosphorIconsRegular.gearSix,
                    size: 24,
                    color: AppColors.paper,
                  ),
                ),
              ],
            ),
          ),
        ),
        SliverToBoxAdapter(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.lg,
              AppSpacing.xs,
              AppSpacing.lg,
              AppSpacing.lg,
            ),
            child: Container(
              padding: const EdgeInsets.all(AppSpacing.lg),
              decoration: BoxDecoration(
                color: AppColors.surface,
                borderRadius: BorderRadius.circular(AppRadii.card),
                border: Border.all(color: AppColors.hairline, width: 1),
              ),
              child: Row(
                children: [
                  if (_feed?.getCachedBlob(identity?.avatarBlobHash) != null)
                    ClipOval(
                      child: Image.memory(
                        _feed!.getCachedBlob(identity!.avatarBlobHash)!,
                        width: 64,
                        height: 64,
                        fit: BoxFit.cover,
                      ),
                    )
                  else
                    Avatar(
                      name: displayName,
                      size: 64,
                      showOnlineDot: true,
                    ),
                  const SizedBox(width: AppSpacing.md),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(displayName, style: AppText.profileName),
                        Text(displayHandle, style: AppText.secondary),
                        if ((identity?.bio ?? '').isNotEmpty) ...[
                          const SizedBox(height: 2),
                          Text(
                            identity!.bio,
                            style: AppText.caption,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ],
                      ],
                    ),
                  ),
                  GestureDetector(
                    key: const Key('me_edit_profile_btn'),
                    onTap: _openEditProfile,
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: AppSpacing.lg,
                        vertical: 8,
                      ),
                      decoration: BoxDecoration(
                        color: AppColors.raised,
                        borderRadius: BorderRadius.circular(AppRadii.pill),
                        border: Border.all(color: AppColors.hairline, width: 1),
                      ),
                      child: Text(s.editProfile, style: AppText.secondaryPaper),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
        SliverToBoxAdapter(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.lg,
              AppSpacing.xs,
              AppSpacing.lg,
              AppSpacing.sm,
            ),
            child: Text(s.networkSection, style: AppText.caption),
          ),
        ),
        SliverToBoxAdapter(
          child: Container(
            margin: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
            decoration: BoxDecoration(
              color: AppColors.surface,
              borderRadius: BorderRadius.circular(AppRadii.card),
              border: Border.all(color: AppColors.hairline, width: 1),
            ),
            child: Column(
              children: [
                SectionRow(
                  title: s.shareVideosTitle,
                  value: settings.shareWithNearby,
                  onChanged: settings.setShareWithNearby,
                ),
                SectionRow(
                  title: s.runBackgroundTitle,
                  value: _runInBackground,
                  onChanged: (v) => setState(() => _runInBackground = v),
                ),
                SectionRow(
                  title: s.hostModeTitle,
                  subtitle: s.hostModeSub,
                  value: _hostMode,
                  showDivider: false,
                  onChanged: (v) => setState(() => _hostMode = v),
                ),
              ],
            ),
          ),
        ),
        SliverToBoxAdapter(
          child: Container(
            padding: const EdgeInsets.symmetric(vertical: AppSpacing.lg),
            decoration: const BoxDecoration(
              border: Border(
                bottom: BorderSide(color: AppColors.hairline, width: 1),
              ),
            ),
            child: Row(
              children: [
                Expanded(
                  child: _StatColumn(
                    value: formatNumber(
                      nearbyDevices,
                      digitMode: settings.digitMode,
                      languageCode: lang,
                    ),
                    label: s.statDevices,
                  ),
                ),
                Container(width: 1, height: 32, color: AppColors.hairline),
                Expanded(
                  child: _StatColumn(
                    value: applyDigits(
                      sharedCount,
                      digitMode: settings.digitMode,
                      languageCode: lang,
                    ),
                    label: s.statSharedToday,
                  ),
                ),
                Container(width: 1, height: 32, color: AppColors.hairline),
                Expanded(
                  child: _StatColumn(
                    value:
                        '${formatNumber(_batteryPercent, digitMode: settings.digitMode, languageCode: lang)}%',
                    label: s.statBattery,
                    valueColor: batteryColor,
                  ),
                ),
              ],
            ),
          ),
        ),
        SliverToBoxAdapter(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.lg,
              AppSpacing.lg,
              AppSpacing.lg,
              AppSpacing.sm,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                ClipRRect(
                  borderRadius: BorderRadius.circular(AppRadii.pill),
                  child: SizedBox(
                    height: 8,
                    child: Row(
                      children: [
                        Expanded(
                          flex: (myRatio * 1000).round().clamp(1, 1000),
                          child: Container(color: AppColors.accent),
                        ),
                        if (othersGb > 0)
                          Expanded(
                            flex: (othersRatio * 1000).round().clamp(1, 1000),
                            child: Container(
                              color: AppColors.paper.withValues(alpha: 0.30),
                            ),
                          ),
                        Expanded(
                          flex: ((1.0 - myRatio - othersRatio) * 1000)
                              .round()
                              .clamp(1, 1000),
                          child: Container(color: AppColors.hairline),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: AppSpacing.sm),
                Text(
                  applyDigits(
                    s.storageSummary(
                      usedTotal.toStringAsFixed(1),
                      MeRepository.totalStorageGb.round(),
                    ),
                    digitMode: settings.digitMode,
                    languageCode: lang,
                  ),
                  style: AppText.caption,
                ),
              ],
            ),
          ),
        ),
        SliverToBoxAdapter(
          child: SectionRow(
            title: s.clearDownloaded,
            onTap: _clearDownloaded,
            trailing: const DirectionalIcon(
              PhosphorIconsRegular.caretRight,
              size: 18,
              color: AppColors.muted,
            ),
          ),
        ),
        if ((_feed?.bookmarkedPosts ?? const []).isNotEmpty) ...[
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.lg,
                AppSpacing.lg,
                AppSpacing.lg,
                AppSpacing.sm,
              ),
              child: Text(s.savedTab, style: AppText.caption),
            ),
          ),
          SliverPadding(
            padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
            sliver: SliverGrid.builder(
              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 3,
                mainAxisSpacing: 2,
                crossAxisSpacing: 2,
                childAspectRatio: 1,
              ),
              itemCount: _feed!.bookmarkedPosts.length,
              itemBuilder: (context, index) {
                final bp = _feed!.bookmarkedPosts[index];
                final bytes = _feed?.getCachedBlob(bp.blobHash);
                if (bytes != null) {
                  return Image.memory(bytes, fit: BoxFit.cover);
                }
                return MediaThumb(
                  seed: bp.mediaSeeds.isNotEmpty ? bp.mediaSeeds.first : index,
                  borderRadius: 4,
                );
              },
            ),
          ),
        ],
        SliverToBoxAdapter(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.lg,
              AppSpacing.lg,
              AppSpacing.lg,
              AppSpacing.sm,
            ),
            child: Text(s.myUploadsTitle, style: AppText.caption),
          ),
        ),
        if (_feed != null)
          SliverPadding(
            padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
            sliver: SliverGrid.builder(
              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 3,
                mainAxisSpacing: 2,
                crossAxisSpacing: 2,
                childAspectRatio: 1,
              ),
              itemCount: myPosts.length,
              itemBuilder: (context, index) {
                final post = myPosts[index];
                final bytes = _feed?.getCachedBlob(post.blobHash);
                if (bytes != null) {
                  return ClipRRect(
                    borderRadius: BorderRadius.circular(4),
                    child: Image.memory(bytes, fit: BoxFit.cover),
                  );
                }
                return Container(
                  padding: const EdgeInsets.all(6),
                  decoration: BoxDecoration(
                    color: AppColors.surface,
                    borderRadius: BorderRadius.circular(4),
                    border: Border.all(color: AppColors.hairline),
                  ),
                  child: Center(
                    child: Text(
                      post.caption,
                      style: AppText.micro,
                      maxLines: 3,
                      overflow: TextOverflow.ellipsis,
                      textAlign: TextAlign.center,
                    ),
                  ),
                );
              },
            ),
          )
        else
          SliverPadding(
            padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
            sliver: SliverGrid.builder(
              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 3,
                mainAxisSpacing: 2,
                crossAxisSpacing: 2,
                childAspectRatio: 9 / 16,
              ),
              itemCount: uploads.length,
              itemBuilder: (context, index) {
              final u = uploads[index];
              return MediaThumb(
                seed: u.mediaSeed,
                borderRadius: 4,
                child: PositionedDirectional(
                  bottom: 6,
                  start: 6,
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(
                        PhosphorIconsRegular.play,
                        size: 12,
                        color: AppColors.paper,
                      ),
                      const SizedBox(width: 3),
                      Text(
                        applyDigits(
                          u.viewsLabel,
                          digitMode: settings.digitMode,
                          languageCode: lang,
                        ),
                        style: AppText.bubbleTime.copyWith(
                          color: AppColors.paper,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
        ),
        const SliverToBoxAdapter(child: SizedBox(height: AppSpacing.xl)),
      ],
    );
  }
}

class _StatColumn extends StatelessWidget {
  const _StatColumn({
    required this.value,
    required this.label,
    this.valueColor,
  });

  final String value;
  final String label;
  final Color? valueColor;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Text(
          value,
          style: AppText.itemTitle.copyWith(
            color: valueColor ?? AppColors.paper,
          ),
        ),
        const SizedBox(height: 2),
        Text(label, style: AppText.micro),
      ],
    );
  }
}
