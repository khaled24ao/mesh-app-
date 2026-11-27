import 'package:flutter/material.dart';
import '../core/theme.dart';

enum AvatarRingState { none, inRange, lastSeen, storyUnseen }

class Avatar extends StatelessWidget {
  const Avatar({
    super.key,
    required this.name,
    this.size = 44,
    this.ringState = AvatarRingState.none,
    this.showOnlineDot = false,
    this.icon,
  });

  final String name;
  final double size;
  final AvatarRingState ringState;
  final bool showOnlineDot;
  final IconData? icon;

  static const List<Color> _palette = [
    Color(0xFF1F3A3D),
    Color(0xFF3A2C3E),
    Color(0xFF253247),
    Color(0xFF3D2E28),
    Color(0xFF273B30),
    Color(0xFF2E3242),
  ];

  Color _bgForName(String value) {
    var hash = 0;
    for (final code in value.codeUnits) {
      hash = (hash * 31 + code) & 0x7fffffff;
    }
    return _palette[hash % _palette.length];
  }

  String _initial(String value) {
    final trimmed = value.trim();
    if (trimmed.isEmpty) return '؟';
    return trimmed.characters.first;
  }

  @override
  Widget build(BuildContext context) {
    final hasRing = ringState != AvatarRingState.none;

    final inner = Container(
      width: size,
      height: size,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: _bgForName(name),
        shape: BoxShape.circle,
      ),
      child: icon != null
          ? Icon(icon, size: size * 0.46, color: AppColors.paper)
          : Text(
              _initial(name),
              style: AppText.listTitle.copyWith(
                fontSize: size * 0.38,
                color: AppColors.paper,
              ),
            ),
    );

    Widget avatar = inner;
    if (ringState == AvatarRingState.storyUnseen) {
      avatar = Container(
        padding: const EdgeInsets.all(2.5),
        decoration: const BoxDecoration(
          shape: BoxShape.circle,
          gradient: AppColors.storyRing,
        ),
        child: Container(
          padding: const EdgeInsets.all(2),
          decoration: const BoxDecoration(
            color: AppColors.ink,
            shape: BoxShape.circle,
          ),
          child: inner,
        ),
      );
    } else if (hasRing) {
      final ringColor = ringState == AvatarRingState.inRange
          ? AppColors.accent
          : AppColors.hairline;
      avatar = Container(
        padding: const EdgeInsets.all(2.5),
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          border: Border.all(
            color: ringColor,
            width: ringState == AvatarRingState.inRange ? 2.0 : 1.5,
          ),
        ),
        child: inner,
      );
    }

    if (!showOnlineDot) {
      return avatar;
    }

    return Stack(
      clipBehavior: Clip.none,
      children: [
        avatar,
        PositionedDirectional(
          bottom: 0,
          end: 0,
          child: Container(
            width: 12,
            height: 12,
            decoration: BoxDecoration(
              color: AppColors.online,
              shape: BoxShape.circle,
              border: Border.all(color: AppColors.ink, width: 2.2),
            ),
          ),
        ),
      ],
    );
  }
}
