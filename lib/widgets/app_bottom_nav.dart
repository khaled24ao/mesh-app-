import 'package:flutter/material.dart';
import 'package:phosphoricons_flutter/phosphoricons_flutter.dart';

import '../app/app_scope.dart';
import '../core/constants.dart';
import '../core/formatting.dart';
import '../core/theme.dart';
import '../l10n/app_localizations.dart';

class AppBottomNav extends StatelessWidget {
  const AppBottomNav({
    super.key,
    required this.currentIndex,
    required this.onTap,
    this.isOverlay = false,
  });

  final int currentIndex;
  final ValueChanged<int> onTap;
  final bool isOverlay;

  @override
  Widget build(BuildContext context) {
    final s = S.of(context);
    final settings = AppScope.settingsOf(context);
    final lang = Localizations.localeOf(context).languageCode;
    final bottomInset = MediaQuery.paddingOf(context).bottom;

    final tabs = [
      _NavTabSpec(
        label: s.navHome,
        inactiveIcon: PhosphorIconsRegular.house,
        activeIcon: PhosphorIconsFill.house,
      ),
      _NavTabSpec(
        label: s.navReels,
        inactiveIcon: PhosphorIconsRegular.filmStrip,
        activeIcon: PhosphorIconsFill.filmStrip,
      ),
      _NavTabSpec(
        label: s.navChats,
        inactiveIcon: PhosphorIconsRegular.chatCircle,
        activeIcon: PhosphorIconsFill.chatCircle,
        badge: formatNumber(
          3,
          digitMode: settings.digitMode,
          languageCode: lang,
        ),
      ),
      _NavTabSpec(
        label: s.navNearby,
        inactiveIcon: PhosphorIconsRegular.broadcast,
        activeIcon: PhosphorIconsFill.broadcast,
      ),
      _NavTabSpec(
        label: s.navMe,
        inactiveIcon: PhosphorIconsRegular.user,
        activeIcon: PhosphorIconsFill.user,
      ),
    ];

    return Container(
      height: kBottomNavHeight + bottomInset,
      padding: EdgeInsets.only(bottom: bottomInset),
      decoration: BoxDecoration(
        color: isOverlay ? Colors.transparent : AppColors.ink,
        gradient: isOverlay ? AppColors.videoScrim : null,
        border: isOverlay
            ? null
            : const Border(
                top: BorderSide(color: AppColors.hairline, width: 1),
              ),
      ),
      child: Row(
        children: List.generate(tabs.length, (index) {
          final tab = tabs[index];
          final active = index == currentIndex;
          final color = active
              ? AppColors.accent
              : (isOverlay
                    ? AppColors.paper.withValues(alpha: 0.72)
                    : AppColors.muted);

          return Expanded(
            child: InkWell(
              onTap: () => onTap(index),
              splashColor: Colors.transparent,
              highlightColor: Colors.transparent,
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  AnimatedContainer(
                    duration: const Duration(milliseconds: 180),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: active && !isOverlay
                          ? AppColors.accentSoft
                          : Colors.transparent,
                      borderRadius: BorderRadius.circular(AppRadii.pill),
                    ),
                    child: Stack(
                      clipBehavior: Clip.none,
                      children: [
                        Icon(
                          active ? tab.activeIcon : tab.inactiveIcon,
                          size: 22,
                          color: color,
                        ),
                        if (tab.badge != null)
                          PositionedDirectional(
                            top: -4,
                            end: -8,
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 5,
                                vertical: 1,
                              ),
                              decoration: BoxDecoration(
                                color: AppColors.accent,
                                shape: BoxShape.circle,
                                border: Border.all(
                                  color: AppColors.ink,
                                  width: 1.5,
                                ),
                              ),
                              child: Text(
                                tab.badge!,
                                style: AppText.bubbleTime.copyWith(
                                  color: AppColors.ink,
                                  fontWeight: FontWeight.w700,
                                  fontSize: 10,
                                ),
                              ),
                            ),
                          ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    tab.label,
                    style: AppText.micro.copyWith(
                      color: active ? AppColors.paper : color,
                      fontWeight: active ? FontWeight.w600 : FontWeight.w400,
                      fontSize: 11,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
              ),
            ),
          );
        }),
      ),
    );
  }
}

class _NavTabSpec {
  const _NavTabSpec({
    required this.label,
    required this.inactiveIcon,
    required this.activeIcon,
    this.badge,
  });

  final String label;
  final IconData inactiveIcon;
  final IconData activeIcon;
  final String? badge;
}
