import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:mesh_app/app/app_scope.dart';
import 'package:mesh_app/app/settings_controller.dart';
import 'package:mesh_app/core/theme.dart';
import 'package:mesh_app/domain/envelope.dart';
import 'package:mesh_app/l10n/app_localizations.dart';
import 'package:mesh_app/net/connectivity_monitor.dart';
import 'package:mesh_app/net/network_mode_controller.dart';
import 'package:mesh_app/net/relay.dart';
import 'package:mesh_app/screens/settings/settings_screen.dart';

class _FakeRelay implements Relay {
  @override
  bool get isConfigured => true;

  @override
  Future<List<Envelope>> pullEnvelopes(Map<String, int> sinceHeads) async =>
      const [];

  @override
  Future<void> pushEnvelopes(List<Envelope> envelopes) async {}
}

void main() {
  group('SettingsController network preferences', () {
    test('defaults and persists networkMode, allowMobileData, shareWithNearby',
        () async {
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();
      final s1 = SettingsController(prefs);

      expect(s1.networkMode, NetworkMode.askWhenInternetAvailable);
      expect(s1.allowMobileData, isFalse);
      expect(s1.shareWithNearby, isTrue);

      s1.setNetworkMode(NetworkMode.offlineOnly);
      s1.setAllowMobileData(true);
      s1.setShareWithNearby(false);

      final s2 = SettingsController(prefs);
      expect(s2.networkMode, NetworkMode.offlineOnly);
      expect(s2.allowMobileData, isTrue);
      expect(s2.shareWithNearby, isFalse);

      await s2.clearAllData();
      expect(s2.networkMode, NetworkMode.askWhenInternetAvailable);
      expect(s2.allowMobileData, isFalse);
      expect(s2.shareWithNearby, isTrue);
    });
  });

  group('NullRelay', () {
    test('isConfigured is false and pull returns empty', () async {
      const relay = NullRelay();
      expect(relay.isConfigured, isFalse);
      await relay.pushEnvelopes(const []);
      expect(await relay.pullEnvelopes(const {}), isEmpty);
    });
  });

  group('NetworkModeController', () {
    test('offlineOnly never allows online even on wifi', () {
      final settings = SettingsController()
        ..setNetworkMode(NetworkMode.offlineOnly);
      final conn =
          MockConnectivityMonitor(initialState: ConnectivityState.wifi);
      final nm = NetworkModeController(
        settings: settings,
        connectivity: conn,
        relay: _FakeRelay(),
      );

      expect(nm.hasPermittedConnectivity, isTrue);
      expect(nm.shouldPromptForInternet, isFalse);
      expect(nm.isOnlineAllowed, isFalse);
      expect(nm.canUseRelay, isFalse);

      nm.dispose();
      conn.dispose();
      settings.dispose();
    });

    test('useInternetAutomatically allows wifi, gates cellular on allowMobileData',
        () {
      final settings = SettingsController()
        ..setNetworkMode(NetworkMode.useInternetAutomatically);
      final conn =
          MockConnectivityMonitor(initialState: ConnectivityState.cellular);
      final nm = NetworkModeController(
        settings: settings,
        connectivity: conn,
        relay: _FakeRelay(),
      );

      // Cellular blocked by default
      expect(nm.hasPermittedConnectivity, isFalse);
      expect(nm.isOnlineAllowed, isFalse);

      // Enable mobile data -> allowed
      settings.setAllowMobileData(true);
      expect(nm.hasPermittedConnectivity, isTrue);
      expect(nm.isOnlineAllowed, isTrue);
      expect(nm.canUseRelay, isTrue);

      nm.dispose();
      conn.dispose();
      settings.dispose();
    });

    test('askWhenInternetAvailable prompts once and resets on disconnect',
        () async {
      final settings = SettingsController()
        ..setNetworkMode(NetworkMode.askWhenInternetAvailable);
      final conn =
          MockConnectivityMonitor(initialState: ConnectivityState.none);
      final nm = NetworkModeController(
        settings: settings,
        connectivity: conn,
        relay: _FakeRelay(),
      );

      expect(nm.shouldPromptForInternet, isFalse);
      expect(nm.isOnlineAllowed, isFalse);

      // Wi-Fi connects -> should prompt
      conn.setState(ConnectivityState.wifi);
      await pumpEventQueue();
      expect(nm.shouldPromptForInternet, isTrue);
      expect(nm.isOnlineAllowed, isFalse);

      // User approves
      nm.approveOnlineSession();
      expect(nm.shouldPromptForInternet, isFalse);
      expect(nm.isOnlineAllowed, isTrue);
      expect(nm.canUseRelay, isTrue);

      // Disconnect -> resets approval
      conn.setState(ConnectivityState.none);
      await pumpEventQueue();
      expect(nm.isOnlineAllowed, isFalse);
      conn.setState(ConnectivityState.wifi);
      await pumpEventQueue();
      expect(nm.shouldPromptForInternet, isTrue);

      // User declines
      nm.declineOnlineSession();
      expect(nm.shouldPromptForInternet, isFalse);
      expect(nm.isOnlineAllowed, isFalse);

      nm.dispose();
      conn.dispose();
      settings.dispose();
    });

    test('isLocalMeshActive mirrors shareWithNearby setting', () {
      final settings = SettingsController();
      final conn = MockConnectivityMonitor();
      final nm = NetworkModeController(
        settings: settings,
        connectivity: conn,
      );

      expect(nm.isLocalMeshActive, isTrue);
      settings.setShareWithNearby(false);
      expect(nm.isLocalMeshActive, isFalse);

      nm.dispose();
      conn.dispose();
      settings.dispose();
    });
  });

  group('SettingsScreen Network Mode UI', () {
    testWidgets('renders network mode controls in EN & AR without overflow',
        (tester) async {
      for (final lang in ['ar', 'en']) {
        final settings = SettingsController()..setLocale(lang);
        await tester.pumpWidget(
          MediaQuery(
            data: const MediaQueryData(
              size: Size(360, 780),
              textScaler: TextScaler.linear(1.3),
            ),
            child: AppScope(
              settings: settings,
              child: MaterialApp(
                locale: Locale(lang),
                supportedLocales: S.supportedLocales,
                localizationsDelegates: const [
                  S.delegate,
                  GlobalMaterialLocalizations.delegate,
                  GlobalWidgetsLocalizations.delegate,
                  GlobalCupertinoLocalizations.delegate,
                ],
                theme: buildAppTheme(languageCode: lang),
                home: const SettingsScreen(),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.byKey(const Key('settings_network_mode_row')),
            findsOneWidget);
        expect(
            find.byKey(const Key('settings_mobile_data_row')), findsOneWidget);
        expect(find.byKey(const Key('settings_share_nearby_row')),
            findsOneWidget);
        expect(tester.takeException(), isNull);
        settings.dispose();
      }
    });
  });
}
