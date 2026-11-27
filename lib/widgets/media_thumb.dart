import 'package:flutter/material.dart';

import '../app/app_scope.dart';
import '../core/formatting.dart';
import '../core/theme.dart';

/// Single media placeholder widget used across Reels, Videos, Home, Chats, and Me.
/// Accepts an optional [assetPath] so real images/video posters can replace the
/// placeholder later by changing only this widget.
class MediaThumb extends StatelessWidget {
  const MediaThumb({
    super.key,
    required this.seed,
    this.assetPath,
    this.width,
    this.height,
    this.borderRadius = AppRadii.thumb,
    this.duration,
    this.child,
  });

  final int seed;
  final String? assetPath;
  final double? width;
  final double? height;
  final double borderRadius;
  final String? duration;
  final Widget? child;

  static const List<_TonePreset> _tones = [
    // Night street / amber sodium lights
    _TonePreset(
      top: Color(0xFF131922),
      bottom: Color(0xFF281F18),
      glowA: Color(0x40F59E0B),
      glowB: Color(0x2E19C9B0),
      silhouette: Color(0x55090B0E),
    ),
    // Rooftop dusk / sunset violet-peach
    _TonePreset(
      top: Color(0xFF1F1B2E),
      bottom: Color(0xFF3A2429),
      glowA: Color(0x45FB7185),
      glowB: Color(0x30FBBF24),
      silhouette: Color(0x55100D14),
    ),
    // Night football / stadium floodlights
    _TonePreset(
      top: Color(0xFF0E1F1D),
      bottom: Color(0xFF162825),
      glowA: Color(0x4019C9B0),
      glowB: Color(0x2EF3F4F6),
      silhouette: Color(0x5508100F),
    ),
    // Kitchen / warm tungsten cafe
    _TonePreset(
      top: Color(0xFF241B14),
      bottom: Color(0xFF34261B),
      glowA: Color(0x45FBBF24),
      glowB: Color(0x28F97316),
      silhouette: Color(0x55120D09),
    ),
    // Midnight street / cool slate & headlights
    _TonePreset(
      top: Color(0xFF111622),
      bottom: Color(0xFF1C2333),
      glowA: Color(0x3838BDF8),
      glowB: Color(0x2CE2E8F0),
      silhouette: Color(0x55090C12),
    ),
    // Study desk / lamp & notebook
    _TonePreset(
      top: Color(0xFF181B24),
      bottom: Color(0xFF242936),
      glowA: Color(0x36818CF8),
      glowB: Color(0x2819C9B0),
      silhouette: Color(0x550D1016),
    ),
  ];

  @override
  Widget build(BuildContext context) {
    final tone = _tones[seed.abs() % _tones.length];
    final radius = BorderRadius.circular(borderRadius);

    Widget content;
    if (assetPath != null && assetPath!.isNotEmpty) {
      content = Image.asset(
        assetPath!,
        width: width,
        height: height,
        fit: BoxFit.cover,
      );
    } else {
      content = RepaintBoundary(
        child: CustomPaint(
          painter: _AtmosphericMediaPainter(tone: tone, seed: seed),
          child: const SizedBox.expand(),
        ),
      );
    }

    return ClipRRect(
      borderRadius: radius,
      child: SizedBox(
        width: width,
        height: height,
        child: Stack(
          fit: StackFit.expand,
          children: [
            content,
            ?child,
            if (duration != null)
              PositionedDirectional(
                bottom: AppSpacing.sm,
                start: AppSpacing.sm,
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 7,
                    vertical: 3,
                  ),
                  decoration: BoxDecoration(
                    color: const Color(0xCC0B0D11),
                    borderRadius: BorderRadius.circular(6),
                  ),
                  child: Text(
                    applyDigits(
                      duration!,
                      digitMode: AppScope.settingsOf(context).digitMode,
                      languageCode: Localizations.localeOf(context)
                          .languageCode,
                    ),
                    style: AppText.bubbleTime.copyWith(
                      color: AppColors.paper,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _TonePreset {
  const _TonePreset({
    required this.top,
    required this.bottom,
    required this.glowA,
    required this.glowB,
    required this.silhouette,
  });

  final Color top;
  final Color bottom;
  final Color glowA;
  final Color glowB;
  final Color silhouette;
}

class _AtmosphericMediaPainter extends CustomPainter {
  const _AtmosphericMediaPainter({required this.tone, required this.seed});

  final _TonePreset tone;
  final int seed;

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;

    // 1. Rich vertical atmospheric gradient base
    final bgPaint = Paint()
      ..shader = LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [tone.top, tone.bottom],
      ).createShader(rect);
    canvas.drawRect(rect, bgPaint);

    // 2. Soft radial light blooms (streetlights / sunset / screen glow)
    final shiftX = ((seed % 5) - 2) * 0.08;
    final centerA = Offset(size.width * (0.28 + shiftX), size.height * 0.30);
    final radiusA = size.shortestSide * 0.55;
    final glowAPaint = Paint()
      ..shader = RadialGradient(
        colors: [tone.glowA, tone.glowA.withValues(alpha: 0)],
      ).createShader(Rect.fromCircle(center: centerA, radius: radiusA));
    canvas.drawCircle(centerA, radiusA, glowAPaint);

    final centerB = Offset(size.width * (0.74 - shiftX), size.height * 0.62);
    final radiusB = size.shortestSide * 0.45;
    final glowBPaint = Paint()
      ..shader = RadialGradient(
        colors: [tone.glowB, tone.glowB.withValues(alpha: 0)],
      ).createShader(Rect.fromCircle(center: centerB, radius: radiusB));
    canvas.drawCircle(centerB, radiusB, glowBPaint);

    // 3. Subtle horizon/foreground silhouette band for depth
    final silPaint = Paint()..color = tone.silhouette;
    final path = Path()
      ..moveTo(0, size.height * 0.72)
      ..quadraticBezierTo(
        size.width * 0.35,
        size.height * (0.64 + (seed % 3) * 0.03),
        size.width * 0.65,
        size.height * 0.70,
      )
      ..quadraticBezierTo(
        size.width * 0.85,
        size.height * 0.74,
        size.width,
        size.height * 0.67,
      )
      ..lineTo(size.width, size.height)
      ..lineTo(0, size.height)
      ..close();
    canvas.drawPath(path, silPaint);
  }

  @override
  bool shouldRepaint(covariant _AtmosphericMediaPainter oldDelegate) {
    return oldDelegate.seed != seed || oldDelegate.tone.top != tone.top;
  }
}
