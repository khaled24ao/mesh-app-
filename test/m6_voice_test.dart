import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:mesh_app/app/identity_controller.dart';
import 'package:mesh_app/app/settings_controller.dart';
import 'package:mesh_app/app/voice_controller.dart';
import 'package:mesh_app/data/memory_store.dart';
import 'package:mesh_app/domain/voice_protocol.dart';
import 'package:mesh_app/main.dart';
import 'package:mesh_app/net/in_memory_transport.dart';
import 'package:mesh_app/net/voice_transport.dart';
import 'package:mesh_app/widgets/app_bottom_nav.dart';

void main() {
  group('VoiceProtocol (pure Dart)', () {
    test('VoiceSignalFrame encode and decode round-trips', () {
      const frame = VoiceSignalFrame(
        type: VoicePacketType.offer,
        senderId: 'user-abc',
        body: {'displayName': 'Khaled'},
      );
      final encoded = frame.encode();
      expect(VoiceAudioFrame.isAudioFrame(encoded), isFalse);

      final decoded = VoiceSignalFrame.decode(encoded);
      expect(decoded.type, VoicePacketType.offer);
      expect(decoded.senderId, 'user-abc');
      expect(decoded.body['displayName'], 'Khaled');
    });

    test('VoiceAudioFrame encode and decode round-trips with 0x02 tag', () {
      final audio = Uint8List.fromList(List.generate(60, (i) => i));
      final frame = VoiceAudioFrame(
        seq: 42,
        timestampMs: 1700000000000,
        audioBytes: audio,
      );
      final encoded = frame.encode();
      expect(VoiceAudioFrame.isAudioFrame(encoded), isTrue);

      final decoded = VoiceAudioFrame.decode(encoded);
      expect(decoded.seq, 42);
      expect(decoded.timestampMs, 1700000000000);
      expect(decoded.audioBytes, audio);
    });

    test('VoiceCodecConfig defaults to 24 kbps / 20ms (60 bytes/frame)', () {
      const config = VoiceCodecConfig();
      expect(config.bytesPerFrame, 60);
    });
  });

  group('VoiceController 1-on-1 & Voice Rooms', () {
    test('1-on-1 call signaling and audio frame exchange over InMemoryChannel',
        () async {
      final storeA = MemoryStore();
      final storeB = MemoryStore();
      await storeA.init();
      await storeB.init();

      final idA = IdentityController()..updateProfile(displayName: 'Khaled');
      final idB = IdentityController()..updateProfile(displayName: 'Karim');
      await idA.init(store: storeA);
      await idB.init(store: storeB);

      final engineA = SimulatedVoiceAudioEngine();
      final engineB = SimulatedVoiceAudioEngine();

      final voiceA = VoiceController(identity: idA, audioEngine: engineA);
      final voiceB = VoiceController(identity: idB, audioEngine: engineB);

      final (chanA, chanB) = createInMemoryChannelPair(
        peerAId: idA.userId,
        peerBId: idB.userId,
      );
      voiceA.attachChannel(chanA);
      voiceB.attachChannel(chanB);

      // A calls B.
      await voiceA.startCall(peerId: idB.userId, peerName: 'Karim');
      await pumpEventQueue();

      expect(voiceA.callState, VoiceCallState.ringingOut);
      expect(voiceB.callState, VoiceCallState.ringingIn);
      expect(voiceB.activePeerName, 'Khaled');

      // B accepts.
      await voiceB.acceptCall();
      await pumpEventQueue();

      expect(voiceA.callState, VoiceCallState.connected);
      expect(voiceB.callState, VoiceCallState.connected);

      // Let 20ms simulated audio frames flow.
      await Future<void>.delayed(const Duration(milliseconds: 90));
      await pumpEventQueue();

      expect(voiceA.sentAudioFrames, greaterThan(0));
      expect(voiceB.receivedAudioFrames, greaterThan(0));
      expect(engineB.playedFrames, isNotEmpty);

      // A hangs up.
      await voiceA.endCall();
      await pumpEventQueue();

      expect(voiceA.callState, VoiceCallState.ended);
      expect(voiceB.callState, VoiceCallState.ended);

      voiceA.dispose();
      voiceB.dispose();
      await chanA.close();
      await chanB.close();
      await storeA.close();
      await storeB.close();
    });

    test('Voice Room join, mute toggle, and leave', () async {
      final store = MemoryStore();
      await store.init();
      final id = IdentityController()..updateProfile(displayName: 'Menna');
      await id.init(store: store);

      final voice = VoiceController(identity: id);
      await voice.joinRoom(roomId: 'room1', roomName: 'Building 14');

      expect(voice.isInRoom, isTrue);
      expect(voice.participants.length, 1);
      expect(voice.participants.first.displayName, 'Menna');
      expect(voice.participants.first.isMuted, isFalse);

      await voice.toggleMute();
      expect(voice.isMuted, isTrue);
      expect(voice.participants.first.isMuted, isTrue);

      await voice.leaveRoom();
      expect(voice.isInRoom, isFalse);
      expect(voice.participants, isEmpty);

      voice.dispose();
      await store.close();
    });
  });

  group('VoiceRoomSheet UI', () {
    testWidgets('tapping Voice Room pill opens VoiceRoomSheet with controls',
        (tester) async {
      final store = MemoryStore();
      await store.init();
      final identity = IdentityController()..updateProfile(displayName: 'Khaled');
      await identity.init(store: store);
      final voice = VoiceController(identity: identity);
      final settings = SettingsController()..setLocale('en');

      await tester.pumpWidget(
        MeshApp(
          settings: settings,
          store: store,
          identity: identity,
          voice: voice,
        ),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));

      // Switch to Messages tab.
      final nav = find.byType(AppBottomNav);
      await tester.tap(find.descendant(of: nav, matching: find.text('Messages')));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));

      // Tap Voice Room pill.
      await tester.tap(find.byKey(const Key('voice_room_pill')));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));

      expect(find.text('Live mesh audio · 24 kbps'), findsOneWidget);
      expect(find.text('Mute'), findsOneWidget);
      expect(find.text('Leave'), findsOneWidget);

      // Tap Mute -> should switch to Unmute.
      await tester.tap(find.text('Mute'));
      await tester.pump();
      expect(find.text('Unmute'), findsOneWidget);

      // Tap Leave -> closes sheet and leaves room.
      await tester.tap(find.text('Leave'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));
      expect(voice.isInRoom, isFalse);

      voice.dispose();
      await store.close();
    });
  });
}
