import 'package:flutter/material.dart';

import '../core/constants.dart';
import '../core/theme.dart';
import '../screens/chats/chats_screen.dart';
import '../screens/home/home_screen.dart';
import '../screens/me/me_screen.dart';
import '../screens/nearby/nearby_screen.dart';
import '../screens/reels/reels_screen.dart';
import '../widgets/app_bottom_nav.dart';

class AppShell extends StatefulWidget {
  const AppShell({super.key});

  @override
  State<AppShell> createState() => _AppShellState();
}

class _AppShellState extends State<AppShell> {
  static const int _initialTab = 0; // Home
  static const int _reelsTabIndex = 1;

  late final PageController _pageController;
  int _currentIndex = _initialTab;

  @override
  void initState() {
    super.initState();
    _pageController = PageController(initialPage: _initialTab);
  }

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  void _onNavTap(int index) {
    if (index == _currentIndex) return;
    _pageController.animateToPage(
      index,
      duration: kRouteTransitionDuration,
      curve: Curves.easeOut,
    );
  }

  @override
  Widget build(BuildContext context) {
    final isReels = _currentIndex == _reelsTabIndex;
    final bottomNavPadding =
        kBottomNavHeight + MediaQuery.paddingOf(context).bottom;

    final appBody = Scaffold(
      backgroundColor: AppColors.ink,
      body: Stack(
        children: [
          Positioned.fill(
            bottom: isReels ? 0 : bottomNavPadding,
            child: PageView(
              controller: _pageController,
              onPageChanged: (index) {
                setState(() => _currentIndex = index);
              },
              children: const [
                HomeScreen(),
                ReelsScreen(),
                ChatsScreen(),
                NearbyScreen(),
                MeScreen(),
              ],
            ),
          ),
          Positioned(
            left: 0,
            right: 0,
            bottom: 0,
            child: AppBottomNav(
              currentIndex: _currentIndex,
              onTap: _onNavTap,
              isOverlay: isReels,
            ),
          ),
        ],
      ),
    );

    // Center inside a crisp mobile frame when previewed on desktop/Chrome wide screens.
    return ColoredBox(
      color: AppColors.outerBackdrop,
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 430),
          child: appBody,
        ),
      ),
    );
  }
}
