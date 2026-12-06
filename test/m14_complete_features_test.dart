import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:mesh_app/app/app_scope.dart';
import 'package:mesh_app/app/chats_controller.dart';
import 'package:mesh_app/app/identity_controller.dart';
import 'package:mesh_app/app/nearby_controller.dart';
import 'package:mesh_app/app/settings_controller.dart';
import 'package:mesh_app/app/voice_controller.dart';
import 'package:mesh_app/data/memory_store.dart';
import 'package:mesh_app/l10n/app_localizations.dart';
import 'package:mesh_app/net/relay.dart';
import 'package:mesh_app/net/simulated_peer_transport.dart';
import 'package:mesh_app/widgets/mesh_identity_qr_sheet.dart';
import 'package:mesh_app/widgets/share_post_sheet.dart';

void main() {
  group('M14 Auto-Sync, SOS, Connect Sheet & Relay', () {
    test('NearbyController sendMeshBroadcast stores alert group_msg', () async {
      final store = MemoryStore();
      await store.init();
      final identity = IdentityController();
      await identity.init(store: store);
      final chats = ChatsController(store: store, identity: identity);
      await chats.load();

      final transport = SimulatedPeerTransport();
      final nearby = NearbyController(
        store: store,
        identity: identity,
        transport: transport,
      );

      await nearby.sendMeshBroadcast('Need water at gate 2');
      await Future<void>.delayed(Duration.zero);
      expect(
        chats.groupMessages.any((m) => m.text.contains('Need water at gate 2')),
        isTrue,
      );

      nearby.dispose();
      chats.dispose();
      await store.close();
    });

    test('VoiceController playVoiceNoteBytes streams ADPCM frames', () async {
      final identity = IdentityController();
      final voice = VoiceController(identity: identity);
      await voice.playVoiceNoteBytes(Uint8List(328));
      expect(voice.audioEngine, isNotNull);
      voice.dispose();
    });

    test('ConfiguredRelay handles unconfigured/unreachable gracefully', () async {
      final relay = ConfiguredRelay(endpointUrl: '');
      expect(relay.isConfigured, isFalse);
      expect(await relay.pullEnvelopes({}), isEmpty);
    });

    testWidgets('showMeshConnectSheet and showSharePostSheet open cleanly',
        (tester) async {
      final store = MemoryStore();
      await store.init();
      final identity = IdentityController();
      await identity.init(store: store);
      final settings = SettingsController()..setLocale('en');

      await tester.pumpWidget(
        AppScope(
          settings: settings,
          store: store,
          identity: identity,
          child: MaterialApp(
            localizationsDelegates: S.localizationsDelegates,
            supportedLocales: S.supportedLocales,
            locale: const Locale('en'),
            home: Builder(
              builder: (context) => Scaffold(
                body: Column(
                  children: [
                    ElevatedButton(
                      onPressed: () => showMeshConnectSheet(context),
                      child: const Text('QR'),
                    ),
                    ElevatedButton(
                      onPressed: () => showSharePostSheet(
                        context,
                        author: 'Ali',
                        caption: 'Hello Mesh',
                      ),
                      child: const Text('Share'),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      );

      await tester.tap(find.text('QR'));
      await tester.pumpAndSettle();
      expect(find.text('Copy backup key'), findsOneWidget);
      Navigator.of(tester.element(find.text('Copy backup key'))).pop();
      await tester.pumpAndSettle();

      await tester.tap(find.text('Share'));
      await tester.pumpAndSettle();
      expect(find.text('Hello Mesh'), findsOneWidget);

      await store.close();
    });
  });
}
