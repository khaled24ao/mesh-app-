import 'dart:math';

import 'package:flutter/material.dart';
import 'package:phosphoricons_flutter/phosphoricons_flutter.dart';

import '../../app/app_scope.dart';
import '../../app/nearby_controller.dart';
import '../../core/formatting.dart';
import '../../core/theme.dart';
import '../../data/mock_data.dart';
import '../../data/models.dart';
import '../../l10n/app_localizations.dart';
import '../../net/transport.dart';
import '../../widgets/avatar.dart';
import '../../widgets/common_widgets.dart';
import '../../widgets/mesh_identity_qr_sheet.dart';

class NearbyScreen extends StatefulWidget {
  const NearbyScreen({super.key});

  @override
  State<NearbyScreen> createState() => _NearbyScreenState();
}

class _NearbyScreenState extends State<NearbyScreen>
    with AutomaticKeepAliveClientMixin {
  int _filterIndex = 0; // 0: All, 1: Hosts, 2: Sharing
  late final List<NearbyDevice> _mockDevices;
  NearbyController? _nearby;

  @override
  bool get wantKeepAlive => true;

  @override
  void initState() {
    super.initState();
    _mockDevices = NearbyRepository.getDevices();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final nearby = AppScope.nearbyOf(context);
    if (nearby != _nearby) {
      _nearby?.removeListener(_onNearbyChanged);
      _nearby = nearby;
      _nearby?.addListener(_onNearbyChanged);
    }
  }

  void _onNearbyChanged() {
    if (mounted) setState(() {});
  }

  @override
  void dispose() {
    _nearby?.removeListener(_onNearbyChanged);
    super.dispose();
  }

  List<NearbyDevice> get _devices {
    final nearby = _nearby;
    if (nearby == null) return _mockDevices;
    final peers = nearby.peers;
    final liveDevices = <NearbyDevice>[];
    for (var i = 0; i < peers.length; i++) {
      final p = peers[i];
      final angle = (i * 1.3) + 0.5;
      final dist = 0.25 + ((i % 3) * 0.22);
      liveDevices.add(
        NearbyDevice(
          id: p.peerId,
          name: p.displayName,
          subline: p.address,
          signalLevel: p.signalLevel,
          isHost: p.isHost,
          isSharing: true,
          xFactor: cos(angle) * dist,
          yFactor: sin(angle) * dist,
        ),
      );
    }
    return liveDevices;
  }

  Future<void> _openBroadcastDialog(BuildContext context) async {
    final ctrl = TextEditingController();
    final s = S.of(context);
    await showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppColors.surface,
        title: const Text('SOS / Broadcast', style: AppText.itemTitle),
        content: TextField(
          controller: ctrl,
          style: AppText.body,
          decoration: InputDecoration(hintText: s.typeMessage),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: Text(s.settingsCancel),
          ),
          ElevatedButton(
            onPressed: () async {
              await _nearby?.sendMeshBroadcast(ctrl.text);
              if (ctx.mounted) Navigator.pop(ctx);
            },
            child: Text(s.composerPost),
          ),
        ],
      ),
    );
  }

  Future<void> _syncPeer(String peerId) async {
    final nearby = _nearby;
    if (nearby == null) return;
    PeerEndpoint? target;
    for (final p in nearby.peers) {
      if (p.peerId == peerId) {
        target = p;
        break;
      }
    }
    if (target == null) return;
    await nearby.syncWithPeer(target);
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(S.of(context).syncedJustNow(target.displayName)),
        backgroundColor: AppColors.surface,
      ),
    );
  }

  List<NearbyDevice> get _filteredDevices {
    final all = _devices;
    if (_filterIndex == 1) {
      return all.where((d) => d.isHost).toList();
    }
    if (_filterIndex == 2) {
      return all.where((d) => d.isSharing).toList();
    }
    return all;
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
                    s.nearbySubtitle(_devices.length, hostsCount),
                    digitMode: settings.digitMode,
                    languageCode: lang,
                  ),
                  style: AppText.secondary,
                ),
                const SizedBox(height: AppSpacing.sm),
                Wrap(
                  spacing: AppSpacing.sm,
                  runSpacing: AppSpacing.xs,
                  children: [
                    _QuickActionChip(
                      key: const Key('hotspot_pill'),
                      icon: PhosphorIconsRegular.wifiHigh,
                      label: _nearby?.activeHotspot != null
                          ? s.fastHotspotActive
                          : s.fastHotspot,
                      active: _nearby?.activeHotspot != null,
                      onTap: () async {
                        final nearby = _nearby;
                        if (nearby == null) return;
                        if (nearby.activeHotspot != null) {
                          await nearby.stopFastHotspot();
                        } else {
                          await nearby.startFastHotspot();
                        }
                      },
                    ),
                    _QuickActionChip(
                      key: const Key('background_mesh_pill'),
                      icon: PhosphorIconsRegular.broadcast,
                      label: s.backgroundMesh,
                      active: _nearby?.isBackgroundSyncActive ?? false,
                      onTap: () async {
                        final nearby = _nearby;
                        if (nearby == null) return;
                        await nearby.setBackgroundSyncEnabled(
                          !nearby.isBackgroundSyncActive,
                        );
                      },
                    ),
                    _QuickActionChip(
                      key: const Key('mesh_qr_pill'),
                      icon: PhosphorIconsRegular.qrCode,
                      label: 'Mesh ID',
                      active: false,
                      onTap: () => showMeshConnectSheet(context),
                    ),
                    _QuickActionChip(
                      key: const Key('mesh_sos_pill'),
                      icon: PhosphorIconsRegular.megaphone,
                      label: 'SOS',
                      active: false,
                      onTap: () => _openBroadcastDialog(context),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
        if (_nearby?.activeHotspot != null)
          SliverToBoxAdapter(
            child: Container(
              margin: const EdgeInsets.fromLTRB(
                AppSpacing.lg,
                0,
                AppSpacing.lg,
                AppSpacing.sm,
              ),
              padding: const EdgeInsets.all(AppSpacing.md),
              decoration: BoxDecoration(
                color: AppColors.surface,
                borderRadius: BorderRadius.circular(AppRadii.card),
                border: Border.all(color: AppColors.accent, width: 1),
              ),
              child: Row(
                children: [
                  const Icon(
                    PhosphorIconsFill.broadcast,
                    color: AppColors.accent,
                    size: 20,
                  ),
                  const SizedBox(width: AppSpacing.sm),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          _nearby!.activeHotspot!.ssid,
                          style: AppText.bodySemiBold,
                        ),
                        if (_nearby!.activeHotspot!.passphrase.isNotEmpty)
                          Text(
                            _nearby!.activeHotspot!.passphrase,
                            style: AppText.micro.copyWith(color: AppColors.accent),
                          ),
                      ],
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
                    s.filterAll(_devices.length),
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
          itemBuilder: (context, index) {
            final d = list[index];
            final isSyncing = _nearby?.isSyncingPeer(d.id) ?? false;
            return _NearbyDeviceRow(
              device: d,
              isSyncing: isSyncing,
              onTap: () => _syncPeer(d.id),
            );
          },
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

class _QuickActionChip extends StatelessWidget {
  const _QuickActionChip({
    super.key,
    required this.icon,
    required this.label,
    required this.active,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final bool active;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.md,
          vertical: 6,
        ),
        decoration: BoxDecoration(
          color: active ? AppColors.accent : AppColors.raised,
          borderRadius: BorderRadius.circular(AppRadii.pill),
          border: Border.all(
            color: active ? AppColors.accent : AppColors.hairline,
            width: 1,
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 14, color: active ? AppColors.ink : AppColors.paper),
            const SizedBox(width: 4),
            Text(
              label,
              style: AppText.caption.copyWith(
                color: active ? AppColors.ink : AppColors.paper,
                fontWeight: active ? FontWeight.w600 : FontWeight.w400,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _NearbyDeviceRow extends StatelessWidget {
  const _NearbyDeviceRow({
    required this.device,
    this.isSyncing = false,
    this.onTap,
  });

  final NearbyDevice device;
  final bool isSyncing;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      child: Container(
        height: 68,
        padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
        decoration: const BoxDecoration(
          border: Border(
            bottom: BorderSide(color: AppColors.hairline, width: 1),
          ),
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
            if (isSyncing) ...[
              const SizedBox(
                width: 16,
                height: 16,
                child: CircularProgressIndicator(
                  strokeWidth: 2,
                  color: AppColors.accent,
                ),
              ),
              const SizedBox(width: AppSpacing.sm),
            ] else if (device.isHost) ...[
              const HostTag(),
              const SizedBox(width: AppSpacing.sm),
            ],
            SignalBars(level: device.signalLevel),
          ],
        ),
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
