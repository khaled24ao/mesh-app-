import 'dart:async';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import '../app/app_scope.dart';
import '../core/constants.dart';
import '../core/theme.dart';
import '../l10n/app_localizations.dart';
import '../net/android_permissions.dart';
import '../net/network_mode_controller.dart';
import '../net/share_intent_bridge.dart';
import '../screens/chats/chats_screen.dart';
import '../screens/home/composer_sheet.dart';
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
  final ShareIntentBridge _shareBridge = ShareIntentBridge();
  final AndroidPermissions _permissions = AndroidPermissions();
  StreamSubscription<SharedMediaItem>? _shareSub;
  NetworkModeController? _networkMode;
  int _currentIndex = _initialTab;

  @override
  void initState() {
    super.initState();
    _pageController = PageController(initialPage: _initialTab);
    _initNativeHooks();
  }

  Future<void> _initNativeHooks() async {
    if (!kIsWeb && Platform.isAndroid) {
      await _permissions.requestMeshPermissions();
      if (mounted) {
        final nearby = AppScope.nearbyOf(context);
        nearby?.setAutoSync(true);
        unawaited(nearby?.startDiscovery());
      }
      _shareBridge.startListening();
      _shareSub = _shareBridge.onShared.listen(_openSharedComposer);
      final initial = await _shareBridge.consumeInitialShare();
      if (initial != null && mounted) {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (mounted) _openSharedComposer(initial);
        });
      }
    }
  }

  Future<void> _openSharedComposer(SharedMediaItem item) async {
    try {
      final bytes = await File(item.path).readAsBytes();
      if (!mounted) return;
      await showModalBottomSheet<bool>(
        context: context,
        isScrollControlled: true,
        backgroundColor: AppColors.surface,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
        ),
        builder: (_) => ComposerSheet(
          initialMediaBytes: bytes,
          initialIsVideo: item.isVideo,
          initialCaption: item.caption,
        ),
      );
    } catch (_) {
      // Ignore unreadable shared file.
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final nm = AppScope.networkModeOf(context);
    if (nm != _networkMode) {
      _networkMode?.removeListener(_onNetworkModeChanged);
      _networkMode = nm;
      _networkMode?.addListener(_onNetworkModeChanged);
    }
  }

  void _onNetworkModeChanged() {
    if (mounted) setState(() {});
  }

  @override
  void dispose() {
    _networkMode?.removeListener(_onNetworkModeChanged);
    _shareSub?.cancel();
    _shareBridge.dispose();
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
          if (_networkMode?.shouldPromptForInternet == true)
            Positioned(
              left: AppSpacing.md,
              right: AppSpacing.md,
              top: MediaQuery.paddingOf(context).top + AppSpacing.sm,
              child: _OnlinePromptBanner(
                onStayOffline: () => _networkMode?.declineOnlineSession(),
                onGoOnline: () => _networkMode?.approveOnlineSession(),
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

class _OnlinePromptBanner extends StatelessWidget {
  const _OnlinePromptBanner({
    required this.onStayOffline,
    required this.onGoOnline,
  });

  final VoidCallback onStayOffline;
  final VoidCallback onGoOnline;

  @override
  Widget build(BuildContext context) {
    final s = S.of(context);
    return Material(
      color: AppColors.surface,
      borderRadius: BorderRadius.circular(AppRadii.card),
      elevation: 6,
      child: Container(
        key: const Key('online_prompt_banner'),
        padding: const EdgeInsets.all(AppSpacing.md),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(AppRadii.card),
          border: Border.all(color: AppColors.accent, width: 1),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(s.onlinePromptTitle, style: AppText.itemTitle),
            const SizedBox(height: 2),
            Text(s.onlinePromptBody, style: AppText.secondary),
            const SizedBox(height: AppSpacing.sm),
            Row(
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                TextButton(
                  onPressed: onStayOffline,
                  child: Text(
                    s.stayOffline,
                    style: AppText.secondary.copyWith(color: AppColors.muted),
                  ),
                ),
                const SizedBox(width: AppSpacing.sm),
                ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.accent,
                    foregroundColor: AppColors.ink,
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppSpacing.md,
                      vertical: 8,
                    ),
                  ),
                  onPressed: onGoOnline,
                  child: Text(s.goOnline),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
