import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'app/app_lock_gate.dart';
import 'app/app_scope.dart';
import 'app/chats_controller.dart';
import 'app/feed_controller.dart';
import 'app/identity_controller.dart';
import 'app/nearby_controller.dart';
import 'app/settings_controller.dart';
import 'app/voice_controller.dart';
import 'core/constants.dart';
import 'core/theme.dart';
import 'data/store.dart';
import 'data/store_factory.dart';
import 'l10n/app_localizations.dart';
import 'net/connectivity_monitor_factory.dart';
import 'net/mesh_foreground_service.dart';
import 'net/native_voice_engine.dart';
import 'net/network_mode_controller.dart';
import 'net/relay.dart';
import 'net/relay_sync_service.dart';
import 'net/transport_factory.dart';
import 'net/wifi_direct_transport.dart';
import 'screens/onboarding/onboarding_screen.dart';
import 'shell/app_shell.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  SystemChrome.setPreferredOrientations([DeviceOrientation.portraitUp]);
  SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
  SystemChrome.setSystemUIOverlayStyle(
    const SystemUiOverlayStyle(
      statusBarColor: Colors.transparent,
      statusBarIconBrightness: Brightness.light,
      statusBarBrightness: Brightness.dark,
      systemNavigationBarColor: AppColors.ink,
      systemNavigationBarIconBrightness: Brightness.light,
    ),
  );

  final prefs = await SharedPreferences.getInstance();
  final settings = SettingsController(prefs);

  // --- M1: Store + Identity + Feed + Chats ---
  final store = createPlatformStore();
  await store.init();

  final identity = IdentityController(
    secureStorage: const FlutterSecureStorage(),
  );
  await identity.init(store: store);

  final feed = FeedController(store: store, identity: identity);
  await feed.load();

  final chats = ChatsController(store: store, identity: identity);
  await chats.load();

  // --- M2/M8: Network Mode (real Android ConnectivityMonitor on device) ---
  final connectivity = createPlatformConnectivityMonitor();
  final networkMode = NetworkModeController(
    settings: settings,
    connectivity: connectivity,
    relay: ConfiguredRelay(endpointUrl: settings.relayUrl),
  );

  Future<void> onSyncedData() async {
    await feed.refreshBlobs();
    await chats.load();
  }

  final relaySync = RelaySyncService(
    store: store,
    identity: identity,
    settings: settings,
    networkMode: networkMode,
    onDataReceived: onSyncedData,
  )..start();

  // --- M3/M7: Nearby & Sync (Android LAN/mDNS + Wi-Fi Direct + Foreground) ---
  final transport = createPlatformTransport(
    peerId: identity.keys?.userId ?? '',
    displayName: identity.displayName,
  );
  final wifiDirect = WifiDirectBridge();
  final foregroundService = MeshForegroundService();
  final nearby = NearbyController(
    store: store,
    identity: identity,
    transport: transport,
    wifiDirect: wifiDirect,
    foregroundService: foregroundService,
    onDataReceived: onSyncedData,
  );

  // --- M6/M7: Voice Calls & Rooms (Native AudioRecord/AudioTrack on Android) ---
  final voice = VoiceController(
    identity: identity,
    audioEngine: createPlatformVoiceAudioEngine(),
  );

  runApp(
    MeshApp(
      settings: settings,
      store: store,
      identity: identity,
      feed: feed,
      chats: chats,
      networkMode: networkMode,
      nearby: nearby,
      voice: voice,
      relaySync: relaySync,
    ),
  );
}

class MeshApp extends StatefulWidget {
  const MeshApp({
    super.key,
    this.settings,
    this.store,
    this.identity,
    this.feed,
    this.chats,
    this.networkMode,
    this.nearby,
    this.voice,
    this.relaySync,
  });

  final SettingsController? settings;
  final Store? store;
  final IdentityController? identity;
  final FeedController? feed;
  final ChatsController? chats;
  final NetworkModeController? networkMode;
  final NearbyController? nearby;
  final VoiceController? voice;
  final RelaySyncService? relaySync;

  @override
  State<MeshApp> createState() => _MeshAppState();
}

class _MeshAppState extends State<MeshApp> {
  late final SettingsController _settings;
  late final bool _ownsSettings;

  @override
  void initState() {
    super.initState();
    _ownsSettings = widget.settings == null;
    _settings = widget.settings ?? SettingsController();
  }

  @override
  void dispose() {
    if (_ownsSettings) {
      _settings.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AppScope(
      settings: _settings,
      store: widget.store,
      identity: widget.identity,
      feed: widget.feed,
      chats: widget.chats,
      networkMode: widget.networkMode,
      nearby: widget.nearby,
      voice: widget.voice,
      relaySync: widget.relaySync,
      child: ListenableBuilder(
        listenable: _settings,
        builder: (context, _) {
          final effectiveLocale = _settings.resolveLocale(
            WidgetsBinding.instance.platformDispatcher.locales,
          );
          return MaterialApp(
            title: kAppName,
            debugShowCheckedModeBanner: false,
            theme: buildAppTheme(languageCode: effectiveLocale.languageCode),
            locale: _settings.locale,
            supportedLocales: S.supportedLocales,
            localizationsDelegates: const [
              S.delegate,
              GlobalMaterialLocalizations.delegate,
              GlobalWidgetsLocalizations.delegate,
              GlobalCupertinoLocalizations.delegate,
            ],
            localeListResolutionCallback: (locales, supported) {
              return _settings.resolveLocale(locales);
            },
            builder: (context, child) {
              final mq = MediaQuery.of(context);
              return MediaQuery(
                data: mq.copyWith(
                  textScaler: TextScaler.linear(_settings.textScaleFactor),
                ),
                child: child ?? const SizedBox.shrink(),
              );
            },
            home: AppLockGate(
              child: _settings.onboardingDone
                  ? const AppShell()
                  : const OnboardingScreen(),
            ),
          );
        },
      ),
    );
  }
}
