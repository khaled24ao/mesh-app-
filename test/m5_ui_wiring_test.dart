import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:phosphoricons_flutter/phosphoricons_flutter.dart';

import 'package:mesh_app/app/chats_controller.dart';
import 'package:mesh_app/app/feed_controller.dart';
import 'package:mesh_app/app/identity_controller.dart';
import 'package:mesh_app/app/nearby_controller.dart';
import 'package:mesh_app/app/settings_controller.dart';
import 'package:mesh_app/data/memory_store.dart';
import 'package:mesh_app/domain/crypto.dart';
import 'package:mesh_app/domain/envelope.dart';
import 'package:mesh_app/main.dart';
import 'package:mesh_app/net/simulated_peer_transport.dart';
import 'package:mesh_app/widgets/app_bottom_nav.dart';

void main() {
  group('M5 UI Wiring & Composer', () {
    testWidgets('HomeScreen displays FeedController posts and Composer creates post',
        (tester) async {
      final store = MemoryStore();
      await store.init();
      final identity = IdentityController();
      await identity.init(store: store);
      final feed = FeedController(store: store, identity: identity);
      await feed.load();
      final settings = SettingsController()..setLocale('en');

      await tester.pumpWidget(
        MeshApp(
          settings: settings,
          store: store,
          identity: identity,
          feed: feed,
        ),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));

      // Tap '+' create button on HomeTopBar to open ComposerSheet.
      await tester.tap(find.byIcon(PhosphorIconsRegular.plus).first);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));

      expect(find.text('New Post'), findsOneWidget);

      // Enter text and post.
      await tester.enterText(find.byType(TextField), 'Hello from Mesh M5!');
      await tester.pump();
      await tester.tap(find.text('Post'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));

      expect(find.text('Hello from Mesh M5!'), findsOneWidget);

      feed.dispose();
      await store.close();
    });

    testWidgets('ChatsScreen displays real encrypted DMs and delivery status',
        (tester) async {
      final store = MemoryStore();
      await store.init();
      final identity = IdentityController();
      await identity.init(store: store);
      final chats = ChatsController(store: store, identity: identity);
      await chats.load();
      final settings = SettingsController()..setLocale('en');

      final peerKeys = await generateIdentityKeys();
      final dm = await chats.sendDm(
        peerId: peerKeys.userId,
        peerEncPublicKey: peerKeys.encPublicKey,
        text: 'Encrypted hello M5',
      );

      await tester.pumpWidget(
        MeshApp(
          settings: settings,
          store: store,
          identity: identity,
          chats: chats,
        ),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));

      // Switch to Messages tab.
      final nav = find.byType(AppBottomNav);
      await tester.tap(find.descendant(of: nav, matching: find.text('Messages')));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));

      expect(find.text('Encrypted hello M5'), findsOneWidget);
      // Pending clock icon should be shown before ack.
      expect(find.byIcon(PhosphorIconsRegular.clock), findsWidgets);

      // Now simulate ack arriving from peer.
      await tester.runAsync(() async {
        final ack = await Envelope.createAndSign(
          keys: peerKeys,
          seq: 1,
          prev: null,
          type: EnvelopeType.ack,
          payload: {'ofId': dm.id},
        );
        await store.putEnvelope(ack, skipVerify: true);
        await pumpEventQueue();
      });
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));

      // Delivered double-check icon should now appear.
      expect(find.byIcon(PhosphorIconsBold.checks), findsOneWidget);

      chats.dispose();
      await store.close();
    });

    testWidgets('NearbyScreen displays NearbyController peers and syncs on tap',
        (tester) async {
      final store = MemoryStore();
      await store.init();
      final identity = IdentityController();
      await identity.init(store: store);
      final transport = SimulatedPeerTransport();
      await transport.addSimulatedPeer(
        displayName: 'Live Peer 42',
        isHost: true,
        seedCaptions: ['Live synced post'],
      );
      final nearby = NearbyController(
        store: store,
        identity: identity,
        transport: transport,
      );
      await nearby.startDiscovery();
      final feed = FeedController(store: store, identity: identity);
      await feed.load();
      final settings = SettingsController()..setLocale('en');

      await tester.pumpWidget(
        MeshApp(
          settings: settings,
          store: store,
          identity: identity,
          feed: feed,
          nearby: nearby,
        ),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));

      // Switch to Nearby tab.
      final nav = find.byType(AppBottomNav);
      await tester.tap(find.descendant(of: nav, matching: find.text('Nearby')));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));

      expect(find.text('Live Peer 42'), findsOneWidget);

      // Tap the live peer row to sync.
      await tester.ensureVisible(find.text('Live Peer 42'));
      await tester.pump();
      await tester.tap(find.text('Live Peer 42'));
      await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 150)));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));

      expect(find.text('Synced with Live Peer 42'), findsOneWidget);
      expect(nearby.lastSyncResult?.receivedEnvelopes, 1);

      await nearby.stopDiscovery();
      nearby.dispose();
      feed.dispose();
      await transport.dispose();
      await store.close();
    });

    testWidgets('MeScreen reflects IdentityController and SettingsController',
        (tester) async {
      final store = MemoryStore();
      await store.init();
      final identity = IdentityController();
      await identity.init(store: store);
      identity.updateProfile(displayName: 'Tarek Mesh', handle: '@tarek_m');
      final feed = FeedController(store: store, identity: identity);
      await feed.load();
      final settings = SettingsController()..setLocale('en');

      await tester.pumpWidget(
        MeshApp(
          settings: settings,
          store: store,
          identity: identity,
          feed: feed,
        ),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));

      // Switch to Me tab.
      final nav = find.byType(AppBottomNav);
      await tester.tap(find.descendant(of: nav, matching: find.text('Me')));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));

      expect(find.text('Tarek Mesh'), findsOneWidget);
      expect(find.text('@tarek_m'), findsOneWidget);

      feed.dispose();
      await store.close();
    });
  });
}
