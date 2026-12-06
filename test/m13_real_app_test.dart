import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:mesh_app/app/app_scope.dart';
import 'package:mesh_app/app/feed_controller.dart';
import 'package:mesh_app/app/identity_controller.dart';
import 'package:mesh_app/app/settings_controller.dart';
import 'package:mesh_app/data/memory_store.dart';
import 'package:mesh_app/l10n/app_localizations.dart';
import 'package:mesh_app/screens/onboarding/onboarding_screen.dart';
import 'package:mesh_app/widgets/mesh_video_player.dart';

void main() {
  group('M13 Real App Readiness', () {
    test('Store.clearAll wipes all envelopes and blobs', () async {
      final store = MemoryStore();
      await store.init();
      final identity = IdentityController();
      await identity.init(store: store);
      final feed = FeedController(store: store, identity: identity);
      await feed.load();

      await feed.createPost(
        caption: 'To wipe',
        imageBytes: Uint8List.fromList([1, 2, 3, 4]),
      );
      expect(feed.posts.length, 1);

      await store.clearAll();
      await feed.load();
      expect(feed.posts, isEmpty);
      expect(await store.totalBlobBytes(), 0);

      feed.dispose();
      await store.close();
    });

    testWidgets('OnboardingScreen saves profile and marks onboardingDone',
        (tester) async {
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();
      final settings = SettingsController(prefs)..setLocale('en');
      expect(settings.onboardingDone, isFalse);

      final store = MemoryStore();
      await store.init();
      final identity = IdentityController();
      await identity.init(store: store);

      await tester.pumpWidget(
        AppScope(
          settings: settings,
          store: store,
          identity: identity,
          child: const MaterialApp(
            localizationsDelegates: S.localizationsDelegates,
            supportedLocales: S.supportedLocales,
            locale: Locale('en'),
            home: OnboardingScreen(),
          ),
        ),
      );
      await tester.pump();

      await tester.enterText(
        find.byKey(const Key('onboarding_name_input')),
        'Omar Ali',
      );
      await tester.enterText(
        find.byKey(const Key('onboarding_handle_input')),
        'omar_ali',
      );
      await tester.pump();

      await tester.ensureVisible(
        find.byKey(const Key('onboarding_start_btn')),
      );
      await tester.tap(find.byKey(const Key('onboarding_start_btn')));
      await tester.pumpAndSettle();

      expect(settings.onboardingDone, isTrue);
      expect(identity.displayName, 'Omar Ali');
      expect(identity.handle, '@omar_ali');

      await store.close();
    });

    testWidgets('MeshVideoPlayer falls back cleanly when no native player exists',
        (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: SizedBox(
              width: 200,
              height: 200,
              child: MeshVideoPlayer(
                videoBytes: Uint8List.fromList([0, 1, 2, 3]),
                fallbackSeed: 42,
              ),
            ),
          ),
        ),
      );
      await tester.pump();
      expect(find.byType(MeshVideoPlayer), findsOneWidget);
    });
  });
}
