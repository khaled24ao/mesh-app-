import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:mesh_app/app/app_lock_gate.dart';
import 'package:mesh_app/app/app_scope.dart';
import 'package:mesh_app/app/feed_controller.dart';
import 'package:mesh_app/app/identity_controller.dart';
import 'package:mesh_app/app/settings_controller.dart';
import 'package:mesh_app/data/memory_store.dart';
import 'package:mesh_app/domain/crypto.dart';
import 'package:mesh_app/domain/transport_cipher.dart';
import 'package:mesh_app/l10n/app_localizations.dart';
import 'package:mesh_app/net/relay.dart';
import 'package:mesh_app/screens/settings/settings_screen.dart';

void main() {
  group('M12 Security, Backup, Settings & Relay', () {
    test('Identity exportBackupToken and restoreFromBackupToken roundtrip',
        () async {
      final store = MemoryStore();
      await store.init();
      final id1 = IdentityController();
      await id1.init(store: store);
      await id1.updateProfile(
        displayName: 'Youssef',
        handle: '@youssef_mesh',
        bio: 'Dokki neighbor',
        store: store,
      );

      final token = id1.exportBackupToken();
      expect(token, isNotEmpty);

      final id2 = IdentityController();
      final ok = await id2.restoreFromBackupToken(token, store: store);
      expect(ok, isTrue);
      expect(id2.userId, id1.userId);
      expect(id2.displayName, 'Youssef');
      expect(id2.handle, '@youssef_mesh');
      expect(id2.bio, 'Dokki neighbor');
      expect(await id2.restoreFromBackupToken('bad-token'), isFalse);

      await store.close();
    });

    test('TransportCipher encrypts/decrypts and rejects tampered bytes',
        () async {
      final alice = await generateIdentityKeys();
      final bob = await generateIdentityKeys();

      final cAlice = await TransportCipher.fromKeyAgreement(
        myEncKeyPair: alice.toEncKeyPair(),
        peerEncPublicKey: bob.encPublicKey,
      );
      final cBob = await TransportCipher.fromKeyAgreement(
        myEncKeyPair: bob.toEncKeyPair(),
        peerEncPublicKey: alice.encPublicKey,
      );

      final plain = Uint8List.fromList([1, 2, 3, 4, 5, 6]);
      final sealed = await cAlice.encryptFrame(plain);
      final opened = await cBob.decryptFrame(sealed);
      expect(opened, plain);

      sealed[sealed.length - 1] ^= 0xFF;
      expect(() => cBob.decryptFrame(sealed), throwsException);
    });

    test('SettingsController persists PIN, notifications, cacheLimit & relay',
        () async {
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();
      final s1 = SettingsController(prefs);
      s1.setNotifyDms(false);
      s1.setNotifyNearby(false);
      s1.setCacheLimitMb(250);
      s1.setAppLockPin('4321');
      s1.setRelayUrl('https://relay.mesh.local');

      final s2 = SettingsController(prefs);
      expect(s2.notifyDms, isFalse);
      expect(s2.notifyNearby, isFalse);
      expect(s2.cacheLimitMb, 250);
      expect(s2.hasAppLock, isTrue);
      expect(s2.verifyAppLockPin('4321'), isTrue);
      expect(s2.verifyAppLockPin('0000'), isFalse);
      expect(s2.relayUrl, 'https://relay.mesh.local');

      final relay = ConfiguredRelay(endpointUrl: s2.relayUrl);
      expect(relay.isConfigured, isTrue);
    });

    testWidgets('AppLockGate unlocks on PIN & SettingsScreen opens real sheets',
        (tester) async {
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();
      final settings = SettingsController(prefs)..setLocale('en');
      settings.setAppLockPin('1234');

      final store = MemoryStore();
      await store.init();
      final identity = IdentityController();
      await identity.init(store: store);
      final feed = FeedController(store: store, identity: identity);
      await feed.load();

      await tester.pumpWidget(
        AppScope(
          settings: settings,
          store: store,
          identity: identity,
          feed: feed,
          child: const MaterialApp(
            localizationsDelegates: S.localizationsDelegates,
            supportedLocales: S.supportedLocales,
            locale: Locale('en'),
            home: AppLockGate(child: SettingsScreen()),
          ),
        ),
      );
      await tester.pump();

      expect(find.byKey(const Key('app_lock_pin_input')), findsOneWidget);
      await tester.enterText(find.byKey(const Key('app_lock_pin_input')), '9999');
      await tester.tap(find.byKey(const Key('app_lock_unlock_btn')));
      await tester.pump();
      expect(find.text('Incorrect PIN'), findsOneWidget);

      await tester.enterText(find.byKey(const Key('app_lock_pin_input')), '1234');
      await tester.tap(find.byKey(const Key('app_lock_unlock_btn')));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('settings_privacy_row')), findsOneWidget);

      await tester.drag(find.byType(CustomScrollView), const Offset(0, -300));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('settings_storage_row')));
      await tester.pumpAndSettle();
      expect(find.text('Cache limit'), findsOneWidget);

      feed.dispose();
      await store.close();
    });
  });
}
