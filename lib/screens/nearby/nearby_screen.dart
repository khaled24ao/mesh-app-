import 'dart:math';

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

class NearbyScreen extends StatefulWidget {
  const NearbyScreen({super.key});

  @override
  State<NearbyScreen> createState() => _NearbyScreenState();
}

class _NearbyScreenState extends State<NearbyScreen>
    with AutomaticKeepAliveClientMixin {
  int _filterIndex = 0; // 0: All, 1: Hosts, 2: Sharing
  late final List<NearbyDevice> _devices;

  @override
  bool get wantKeepAlive => true;

  @override
  void initState() {
    super.initState();
    _devices = NearbyRepository.getDevices();
  }

  List<NearbyDevice> get _filteredDevices {
    if (_filterIndex == 1) {
      return _devices.where((d) => d.isHost).toList();
    }
    if (_filterIndex == 2) {
      return _devices.where((d) => d.isSharing).toList();
    }
    return _devices;
  }

  @override
  Widget build(BuildContext context) {
    super.build(context);
    final s = S.of(context);
    final settings = AppScope.settingsOf(context);
    final lang = Localizations.localeOf(context).languageCode;
    final topPad = MediaQuery.paddingOf(context).top;
    final list = _filteredDevices;
    final hostsCount = _devices.where((d) => d.isHost).length;
    final sharingCount = _devices.where((d) => d.isSharing).length;

    return CustomScrollView(
      slivers: [
        SliverToBoxAdapter(
          child: Padding(
            padding: EdgeInsets.fromLTRB(
              AppSpacing.lg,
              topPad + AppSpacing.md,
              AppSpacing.lg,
              AppSpacing.sm,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                ScreenTitle(s.nearbyTitle),
                const SizedBox(height: 2),
                Text(
                  applyDigits(
                    s.nearbySubtitle(7, hostsCount),
                    digitMode: settings.digitMode,
                    languageCode: lang,
                  ),
                  style: AppText.secondary,
                ),
              ],
            ),
          ),
        ),
        SliverToBoxAdapter(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.lg,
              AppSpacing.sm,
              AppSpacing.lg,
              AppSpacing.md,
            ),
            child: Container(
              height: 290,
              decoration: BoxDecoration(
                color: AppColors.surface,
                borderRadius: BorderRadius.circular(AppRadii.card),
                border: Border.all(color: AppColors.hairline, width: 1),
              ),
              child: RepaintBoundary(
                child: CustomPaint(
                  painter: _NearbyDiagramPainter(devices: _devices),
                  child: const SizedBox.expand(),
                ),
              ),
            ),
          ),
        ),
        SliverToBoxAdapter(
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
            decoration: const BoxDecoration(
              border: Border(
                bottom: BorderSide(color: AppColors.hairline, width: 1),
              ),
            ),
            child: Row(
              children: [
                _SegmentTab(
                  label: applyDigits(
                    s.filterAll(7),
                    digitMode: settings.digitMode,
                    languageCode: lang,
                  ),
                  selected: _filterIndex == 0,
                  onTap: () => setState(() => _filterIndex = 0),
                ),
                const SizedBox(width: AppSpacing.xl),
                _SegmentTab(
                  label: applyDigits(
                    s.filterHosts(hostsCount),
                    digitMode: settings.digitMode,
                    languageCode: lang,
                  ),
                  selected: _filterIndex == 1,
                  onTap: () => setState(() => _filterIndex = 1),
                ),
                const SizedBox(width: AppSpacing.xl),
                _SegmentTab(
                  label: applyDigits(
                    s.filterSharing(sharingCount),
                    digitMode: settings.digitMode,
                    languageCode: lang,
                  ),
                  selected: _filterIndex == 2,
                  onTap: () => setState(() => _filterIndex = 2),
                ),
              ],
            ),
          ),
        ),
        SliverList.builder(
          itemCount: list.length,
          itemBuilder: (context, index) =>
              _NearbyDeviceRow(device: list[index]),
        ),
        SliverToBoxAdapter(
          child: Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: AppSpacing.lg,
              vertical: AppSpacing.lg,
            ),
            child: Center(
              child: Text(
                applyDigits(
                  s.lastSyncFooter(s.relativeMinutes(3)),
                  digitMode: settings.digitMode,
                  languageCode: lang,
                ),
                style: AppText.caption,
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _SegmentTab extends StatelessWidget {
  const _SegmentTab({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      behavior: HitTestBehavior.opaque,
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: AppSpacing.md),
        decoration: BoxDecoration(
          border: Border(
            bottom: BorderSide(
              color: selected ? AppColors.accent : Colors.transparent,
              width: 2,
            ),
          ),
        ),
        child: Text(
          label,
          style: AppText.secondary.copyWith(
            color: selected ? AppColors.paper : AppColors.muted,
            fontWeight: selected ? FontWeight.w600 : FontWeight.w400,
          ),
        ),
      ),
    );
  }
}

class _NearbyDeviceRow extends StatelessWidget {
  const _NearbyDeviceRow({required this.device});

  final NearbyDevice device;

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 68,
      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
      decoration: const BoxDecoration(
        border: Border(bottom: BorderSide(color: AppColors.hairline, width: 1)),
      ),
      child: Row(
        children: [
          Avatar(
            name: device.name,
            size: 44,
            icon: device.isHost ? PhosphorIconsRegular.hardDrives : null,
          ),
          const SizedBox(width: AppSpacing.md),
          Expanded(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  device.name,
                  style: AppText.listTitle,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: 2),
                Text(
                  device.subline,
                  style: AppText.caption,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ),
          ),
          const SizedBox(width: AppSpacing.sm),
          if (device.isHost) ...[
            const HostTag(),
            const SizedBox(width: AppSpacing.sm),
          ],
          SignalBars(level: device.signalLevel),
        ],
      ),
    );
  }
}

class _NearbyDiagramPainter extends CustomPainter {
  const _NearbyDiagramPainter({required this.devices});

  final List<NearbyDevice> devices;

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final maxRadius = min(size.width, size.height) * 0.45;
    final radii = [maxRadius * 0.34, maxRadius * 0.67, maxRadius];
    const labels = ['10م', '30م', '100م'];

    final ringPaint = Paint()
      ..color = AppColors.hairline
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.0;

    for (var i = 0; i < radii.length; i++) {
      final r = radii[i];
      canvas.drawCircle(center, r, ringPaint);

      final tp = TextPainter(
        text: TextSpan(text: labels[i], style: AppText.bubbleTime),
        textDirection: TextDirection.rtl,
      )..layout();
      tp.paint(canvas, Offset(center.dx - tp.width / 2, center.dy - r + 3));
    }

    // 3 thin 1px accent lines at 40% opacity from center to nearest devices/hosts.
    final linePaint = Paint()
      ..color = AppColors.accent.withValues(alpha: 0.40)
      ..strokeWidth = 1.0;

    for (final d in devices.take(3)) {
      final pos = Offset(
        center.dx + d.xFactor * maxRadius,
        center.dy + d.yFactor * maxRadius,
      );
      canvas.drawLine(center, pos, linePaint);
    }

    // Extra 2 small paper dots (total 5 phones + 2 hosts = 7 devices in range)
    final phonePaint = Paint()
      ..color = AppColors.paper
      ..style = PaintingStyle.fill;

    final hostPaint = Paint()
      ..color = AppColors.ink
      ..style = PaintingStyle.fill;

    final hostBorder = Paint()
      ..color = AppColors.accent
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.5;

    for (final d in devices) {
      final pos = Offset(
        center.dx + d.xFactor * maxRadius,
        center.dy + d.yFactor * maxRadius,
      );
      if (d.isHost) {
        final rect = RRect.fromRectAndRadius(
          Rect.fromCenter(center: pos, width: 16, height: 16),
          const Radius.circular(AppRadii.hostSquare),
        );
        canvas.drawRRect(rect, hostPaint);
        canvas.drawRRect(rect, hostBorder);
      } else {
        canvas.drawCircle(pos, 5, phonePaint);
      }
    }

    // Two additional background phones to match 5 phones + 2 hosts = 7 total.
    const extraPhones = [Offset(-0.42, -0.52), Offset(0.54, 0.48)];
    for (final offset in extraPhones) {
      final pos = Offset(
        center.dx + offset.dx * maxRadius,
        center.dy + offset.dy * maxRadius,
      );
      canvas.drawCircle(pos, 5, phonePaint);
    }

    // Center = solid accent dot 14px (me)
    final mePaint = Paint()
      ..color = AppColors.accent
      ..style = PaintingStyle.fill;
    canvas.drawCircle(center, 7, mePaint);
  }

  @override
  bool shouldRepaint(covariant _NearbyDiagramPainter oldDelegate) => false;
}
