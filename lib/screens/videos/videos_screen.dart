import 'dart:async';

import 'package:flutter/material.dart';
import 'package:phosphoricons_flutter/phosphoricons_flutter.dart';

import '../../app/app_scope.dart';
import '../../core/formatting.dart';
import '../../core/theme.dart';
import '../../data/mock_data.dart';
import '../../data/models.dart';
import '../../l10n/app_localizations.dart';
import '../../widgets/avatar.dart';
import '../../widgets/common_widgets.dart';
import '../../widgets/media_thumb.dart';
import '../../widgets/mesh_video_player.dart';
import '../home/composer_sheet.dart';
import '../home/search_screen.dart';

class VideosScreen extends StatefulWidget {
  const VideosScreen({super.key});

  @override
  State<VideosScreen> createState() => _VideosScreenState();
}

class _VideosScreenState extends State<VideosScreen> {
  String _selectedCategory = VideosRepository.categories.first;
  late List<VideoItem> _videos;
  final Map<String, Timer> _timers = {};

  @override
  void initState() {
    super.initState();
    _videos = List.of(VideosRepository.getVideos());
  }

  @override
  void dispose() {
    for (final t in _timers.values) {
      t.cancel();
    }
    super.dispose();
  }

  void _startDownload(int index) {
    final item = _videos[index];
    if (item.downloadState != VideoDownloadState.idle) return;

    setState(() {
      _videos[index] = VideoItem(
        id: item.id,
        title: item.title,
        meta: item.meta,
        duration: item.duration,
        category: item.category,
        mediaSeed: item.mediaSeed,
        downloadState: VideoDownloadState.downloading,
        progress: 0.35,
      );
    });

    _timers[item.id] = Timer(const Duration(milliseconds: 950), () {
      if (!mounted) return;
      setState(() {
        _videos[index] = VideoItem(
          id: item.id,
          title: item.title,
          meta: item.meta,
          duration: item.duration,
          category: item.category,
          mediaSeed: item.mediaSeed,
          downloadState: VideoDownloadState.downloaded,
          progress: 1.0,
        );
      });
    });
  }

  String _localizedCategory(S s, String raw) {
    switch (raw) {
      case 'الكل':
        return s.categoryAll;
      case 'أفلام قصيرة':
        return s.categoryShortFilms;
      case 'كورة':
        return s.categorySports;
      case 'تعليم':
        return s.categoryEducation;
      case 'مطبخ':
        return s.categoryKitchen;
      default:
        return raw;
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = S.of(context);
    final settings = AppScope.settingsOf(context);
    final lang = Localizations.localeOf(context).languageCode;
    final feed = AppScope.feedOf(context);
    final realVideos = (feed?.videoPosts ?? const [])
        .map(
          (p) => VideoItem(
            id: p.id,
            title: p.caption.isNotEmpty ? p.caption : p.author,
            meta: p.author,
            duration: p.duration ?? '0:30',
            category: VideosRepository.categories.first,
            mediaSeed: p.id.hashCode,
            downloadState: VideoDownloadState.downloaded,
          ),
        )
        .toList();
    final sourceVideos = feed != null ? realVideos : _videos;
    final featured = feed != null
        ? (sourceVideos.isNotEmpty ? sourceVideos.first : null)
        : VideosRepository.getFeaturedVideo();
    final filtered = _selectedCategory == VideosRepository.categories.first
        ? sourceVideos
        : sourceVideos.where((v) => v.category == _selectedCategory).toList();

    return Scaffold(
      backgroundColor: AppColors.ink,
      body: SafeArea(
        child: CustomScrollView(
          slivers: [
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(
                  AppSpacing.lg,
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
                    CircleOutlineButton(
                      onTap: () {
                        if (AppScope.feedOf(context) == null) return;
                        showModalBottomSheet<bool>(
                          context: context,
                          isScrollControlled: true,
                          backgroundColor: AppColors.surface,
                          shape: const RoundedRectangleBorder(
                            borderRadius: BorderRadius.vertical(
                              top: Radius.circular(AppRadii.sheetTop),
                            ),
                          ),
                          builder: (_) =>
                              const ComposerSheet(initialIsVideo: true),
                        );
                      },
                    ),
                    const SizedBox(width: AppSpacing.md),
                    Expanded(child: ScreenTitle(s.videosTitle)),
                    IconButton(
                      onPressed: () => Navigator.of(context).push(
                        MaterialPageRoute<void>(
                          builder: (_) => const SearchExploreScreen(),
                        ),
                      ),
                      icon: const Icon(
                        PhosphorIconsRegular.magnifyingGlass,
                        size: 24,
                        color: AppColors.paper,
                      ),
                    ),
                  ],
                ),
              ),
            ),
            SliverToBoxAdapter(
              child: SizedBox(
                height: 36,
                child: ListView.separated(
                  scrollDirection: Axis.horizontal,
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppSpacing.lg,
                  ),
                  itemCount: VideosRepository.categories.length,
                  separatorBuilder: (_, _) =>
                      const SizedBox(width: AppSpacing.sm),
                  itemBuilder: (context, index) {
                    final cat = VideosRepository.categories[index];
                    return PillChip(
                      label: _localizedCategory(s, cat),
                      selected: cat == _selectedCategory,
                      onTap: () => setState(() => _selectedCategory = cat),
                    );
                  },
                ),
              ),
            ),
            if (featured != null)
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.all(AppSpacing.lg),
                  child: GestureDetector(
                  onTap: () => _openVideoPlayer(context, featured),
                  child: Container(
                    decoration: BoxDecoration(
                      color: AppColors.surface,
                      borderRadius: BorderRadius.circular(AppRadii.card),
                      border: Border.all(color: AppColors.hairline, width: 1),
                    ),
                    clipBehavior: Clip.antiAlias,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        AspectRatio(
                          aspectRatio: 16 / 9,
                          child: MediaThumb(
                            seed: featured.mediaSeed,
                            borderRadius: 0,
                            duration: featured.duration,
                            child: Stack(
                              children: [
                                Center(
                                  child: Container(
                                    width: 52,
                                    height: 52,
                                    alignment: Alignment.center,
                                    decoration: const BoxDecoration(
                                      color: Color(0x990B0D11),
                                      shape: BoxShape.circle,
                                    ),
                                    child: const Icon(
                                      PhosphorIconsFill.play,
                                      size: 24,
                                      color: AppColors.paper,
                                    ),
                                  ),
                                ),
                                Positioned(
                                  left: 0,
                                  right: 0,
                                  bottom: 0,
                                  child: Container(
                                    height: 3,
                                    color: AppColors.hairline,
                                    alignment: AlignmentDirectional.centerStart,
                                    child: FractionallySizedBox(
                                      widthFactor: 0.35,
                                      child: Container(color: AppColors.accent),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                        Padding(
                          padding: const EdgeInsets.all(AppSpacing.md),
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Avatar(name: 'كريم', size: 38),
                              const SizedBox(width: AppSpacing.md),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      featured.title,
                                      style: AppText.featuredTitle,
                                      maxLines: 2,
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                    const SizedBox(height: 4),
                                    Text(
                                      applyDigits(
                                        featured.meta,
                                        digitMode: settings.digitMode,
                                        languageCode: lang,
                                      ),
                                      style: AppText.caption,
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
            const SliverToBoxAdapter(child: HairlineDivider()),
            SliverList.builder(
              itemCount: filtered.length,
              itemBuilder: (context, index) {
                final item = filtered[index];
                final rawIndex = _videos.indexWhere((e) => e.id == item.id);
                return _CompactVideoRow(
                  item: item,
                  onDownloadTap: () => _startDownload(rawIndex),
                  onTap: () => _openVideoPlayer(context, item),
                );
              },
            ),
          ],
        ),
      ),
    );
  }

  void _openVideoPlayer(BuildContext context, VideoItem item) {
    final feed = AppScope.feedOf(context);
    final post = feed?.videoPosts.where((p) => p.id == item.id).firstOrNull;
    final bytes = feed?.getCachedBlob(post?.blobHash);
    if (bytes == null) return;
    showDialog<void>(
      context: context,
      builder: (_) => Dialog(
        backgroundColor: AppColors.ink,
        child: AspectRatio(
          aspectRatio: 9 / 16,
          child: MeshVideoPlayer(
            videoBytes: bytes,
            fallbackSeed: item.mediaSeed,
            autoPlay: true,
          ),
        ),
      ),
    );
  }
}

class _CompactVideoRow extends StatelessWidget {
  const _CompactVideoRow({
    required this.item,
    required this.onDownloadTap,
    required this.onTap,
  });

  final VideoItem item;
  final VoidCallback onDownloadTap;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.lg,
          vertical: AppSpacing.md,
        ),
        decoration: const BoxDecoration(
          border: Border(
            bottom: BorderSide(color: AppColors.hairline, width: 1),
          ),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            MediaThumb(
              seed: item.mediaSeed,
              width: 168,
              height: 94,
              duration: item.duration,
            ),
            const SizedBox(width: AppSpacing.md),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    item.title,
                    style: AppText.compactTitle,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: 6),
                  Text(
                    applyDigits(
                      item.meta,
                      digitMode: AppScope.settingsOf(context).digitMode,
                      languageCode: Localizations.localeOf(context)
                          .languageCode,
                    ),
                    style: AppText.micro,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
              ),
            ),
            const SizedBox(width: AppSpacing.sm),
            _TrailingDownloadState(
              state: item.downloadState,
              progress: item.progress,
              onTap: onDownloadTap,
            ),
          ],
        ),
      ),
    );
  }
}

class _TrailingDownloadState extends StatelessWidget {
  const _TrailingDownloadState({
    required this.state,
    required this.progress,
    required this.onTap,
  });

  final VideoDownloadState state;
  final double progress;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final s = S.of(context);
    final settings = AppScope.settingsOf(context);
    final lang = Localizations.localeOf(context).languageCode;

    if (state == VideoDownloadState.downloading) {
      final pct = (progress * 100).round();
      return Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          SizedBox(
            width: 24,
            height: 24,
            child: CircularProgressIndicator(
              value: progress,
              strokeWidth: 2.5,
              color: AppColors.accent,
              backgroundColor: AppColors.hairline,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            '${formatNumber(pct, digitMode: settings.digitMode, languageCode: lang)}%',
            style: AppText.bubbleTime,
          ),
        ],
      );
    }

    if (state == VideoDownloadState.downloaded) {
      return Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(
            PhosphorIconsFill.checkCircle,
            size: 24,
            color: AppColors.accent,
          ),
          const SizedBox(height: 4),
          Text(
            s.downloaded,
            style: AppText.bubbleTime.copyWith(color: AppColors.accent),
          ),
        ],
      );
    }

    return IconButton(
      onPressed: onTap,
      icon: const Icon(
        PhosphorIconsRegular.downloadSimple,
        size: 24,
        color: AppColors.muted,
      ),
      padding: EdgeInsets.zero,
      constraints: const BoxConstraints(),
    );
  }
}
