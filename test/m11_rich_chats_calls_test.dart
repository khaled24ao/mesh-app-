import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:mesh_app/app/app_scope.dart';
import 'package:mesh_app/app/chats_controller.dart';
import 'package:mesh_app/app/feed_controller.dart';
import 'package:mesh_app/app/identity_controller.dart';
import 'package:mesh_app/app/settings_controller.dart';
import 'package:mesh_app/app/voice_controller.dart';
import 'package:mesh_app/data/memory_store.dart';
import 'package:mesh_app/l10n/app_localizations.dart';
import 'package:mesh_app/screens/chats/dm_chat_screen.dart';
import 'package:mesh_app/screens/group_chat/group_chat_screen.dart';

final _kTinyPng = Uint8List.fromList(<int>[
  0x89, 0x50, 0x4E, 0x47, 0x0D, 0x0A, 0x1A, 0x0A, 0x00, 0x00, 0x00, 0x0D,
  0x49, 0x48, 0x44, 0x52, 0x00, 0x00, 0x00, 0x01, 0x00, 0x00, 0x00, 0x01,
  0x08, 0x06, 0x00, 0x00, 0x00, 0x1F, 0x15, 0xC4, 0x89, 0x00, 0x00, 0x00,
  0x0A, 0x49, 0x44, 0x41, 0x54, 0x78, 0x9C, 0x63, 0x00, 0x01, 0x00, 0x00,
  0x05, 0x00, 0x01, 0x0D, 0x0A, 0x2D, 0xB4, 0x00, 0x00, 0x00, 0x00, 0x49,
  0x45, 0x4E, 0x44, 0xAE, 0x42, 0x60, 0x82,
]);

void main() {
  group('M11 Rich Chats, Voice Notes & Calls', () {
    test('DM supports image blob, voice note, and reply metadata roundtrip',
        () async {
      final store = MemoryStore();
      await store.init();
      final identity = IdentityController();
      await identity.init(store: store);
      final chats = ChatsController(store: store, identity: identity);
      await chats.load();

      final imgDm = await chats.sendDm(
        peerId: identity.userId,
        peerEncPublicKey: identity.keys!.encPublicKey,
        text: 'Photo',
        kind: 'image',
        mediaBytes: _kTinyPng,
        replyToSender: 'Nour',
        replyToText: 'Send pic',
      );
      expect(imgDm.kind, 'image');
      expect(imgDm.blobHash, isNotNull);
      expect(chats.getCachedBlob(imgDm.blobHash), isNotNull);

      final voiceDm = await chats.sendDm(
        peerId: identity.userId,
        peerEncPublicKey: identity.keys!.encPublicKey,
        text: 'Voice note',
        kind: 'voice',
        mediaBytes: Uint8List(320),
        voiceDuration: '0:02',
      );
      expect(voiceDm.kind, 'voice');
      expect(voiceDm.voiceDuration, '0:02');

      final chats2 = ChatsController(store: store, identity: identity);
      await chats2.load();
      expect(chats2.dmsForPeer(identity.userId).length, 2);
      expect(chats2.dmsForPeer(identity.userId).first.replyToText, 'Send pic');

      chats.dispose();
      chats2.dispose();
      await store.close();
    });

    test('Group messages persist in Store and stay excluded from FeedController',
        () async {
      final store = MemoryStore();
      await store.init();
      final identity = IdentityController();
      await identity.init(store: store);
      final feed = FeedController(store: store, identity: identity);
      await feed.load();
      final chats = ChatsController(store: store, identity: identity);
      await chats.load();

      await chats.sendGroupMessage(text: 'Hello street!');
      expect(chats.groupMessages.length, 1);
      expect(chats.groupMessages.first.text, 'Hello street!');
      expect(
        feed.posts.any((p) => p.caption == 'Hello street!'),
        isFalse,
      );

      final chats2 = ChatsController(store: store, identity: identity);
      await chats2.load();
      expect(chats2.groupMessages.length, 1);

      feed.dispose();
      chats.dispose();
      chats2.dispose();
      await store.close();
    });

    testWidgets('DmChatScreen sends DM & opens VoiceCallSheet; GroupChatScreen persists',
        (tester) async {
      final store = MemoryStore();
      await store.init();
      final identity = IdentityController();
      await identity.init(store: store);
      final chats = ChatsController(store: store, identity: identity);
      await chats.load();
      final voice = VoiceController(identity: identity);
      final settings = SettingsController()..setLocale('en');

      await tester.pumpWidget(
        AppScope(
          settings: settings,
          store: store,
          identity: identity,
          chats: chats,
          voice: voice,
          child: MaterialApp(
            key: UniqueKey(),
            localizationsDelegates: S.localizationsDelegates,
            supportedLocales: S.supportedLocales,
            locale: const Locale('en'),
            home: DmChatScreen(
              peerId: identity.userId,
              peerName: 'Karim',
            ),
          ),
        ),
      );
      await tester.pump();

      await tester.enterText(find.byKey(const Key('dm_input_field')), 'Hey Karim');
      await tester.pump();
      await tester.tap(find.byKey(const Key('dm_send_btn')));
      await tester.pumpAndSettle();
      expect(find.text('Hey Karim'), findsOneWidget);

      await tester.tap(find.byKey(const Key('dm_call_btn')));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('voice_call_status')), findsOneWidget);
      await tester.tap(find.text('End'));
      await tester.pumpAndSettle();

      await tester.pumpWidget(
        AppScope(
          settings: settings,
          store: store,
          identity: identity,
          chats: chats,
          voice: voice,
          child: MaterialApp(
            key: UniqueKey(),
            localizationsDelegates: S.localizationsDelegates,
            supportedLocales: S.supportedLocales,
            locale: const Locale('en'),
            home: const GroupChatScreen(),
          ),
        ),
      );
      await tester.pump();
      await tester.enterText(find.byType(TextField), 'Mesh group test');
      await tester.pump();
      await tester.testTextInput.receiveAction(TextInputAction.done);
      await tester.pumpAndSettle();
      expect(chats.groupMessages.any((m) => m.text == 'Mesh group test'), isTrue);

      voice.dispose();
      chats.dispose();
      await store.close();
    });
  });
}
