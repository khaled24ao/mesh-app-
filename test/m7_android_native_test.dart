import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:mesh_app/app/identity_controller.dart';
import 'package:mesh_app/app/nearby_controller.dart';
import 'package:mesh_app/data/memory_store.dart';
import 'package:mesh_app/domain/crypto.dart';
import 'package:mesh_app/domain/envelope.dart';
import 'package:mesh_app/net/android_nsd_discovery.dart';
import 'package:mesh_app/net/lan_transport.dart';
import 'package:mesh_app/net/mesh_foreground_service.dart';
import 'package:mesh_app/net/native_voice_engine.dart';
import 'package:mesh_app/net/transport.dart';
import 'package:mesh_app/net/voice_transport.dart';
import 'package:mesh_app/net/wifi_direct_transport.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('M7 Android Native Platform Bridges', () {
    test('AndroidNsdDiscovery handles missing plugin gracefully', () async {
      final nsd = AndroidNsdDiscovery(
        methodChannel: const MethodChannel('test/nsd_missing'),
        eventChannel: const EventChannel('test/nsd_missing_events'),
      );
      final started = await nsd.start(peerId: 'p1', displayName: 'Test');
      expect(started, isFalse);
      expect(await nsd.getPeers(), isEmpty);
      await nsd.dispose();
    });

    test('AndroidNsdDiscovery invokes start/getPeers/stop on MethodChannel',
        () async {
      const channel = MethodChannel('test/nsd_mock');
      final calls = <String>[];

      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(channel, (call) async {
        calls.add(call.method);
        if (call.method == 'start') return true;
        if (call.method == 'getPeers') {
          return [
            {
              'peerId': 'PEER_ABC',
              'displayName': 'Youssef',
              'address': '192.168.1.42:45454',
              'signalLevel': 3,
              'isHost': true,
            },
          ];
        }
        return true;
      });
      addTearDown(() {
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
            .setMockMethodCallHandler(channel, null);
      });

      final nsd = AndroidNsdDiscovery(
        methodChannel: channel,
        eventChannel: const EventChannel('test/nsd_mock_events'),
      );
      expect(
        await nsd.start(peerId: 'LOCAL', displayName: 'Khaled', port: 45454),
        isTrue,
      );
      final peers = await nsd.getPeers();
      expect(peers, hasLength(1));
      expect(peers.first.peerId, 'PEER_ABC');
      expect(peers.first.displayName, 'Youssef');
      expect(peers.first.address, '192.168.1.42:45454');
      expect(peers.first.isHost, isTrue);

      await nsd.stop();
      expect(calls, ['start', 'getPeers', 'stop']);
    });

    test('WifiDirectBridge startLocalHotspot parses 5GHz hotspot info',
        () async {
      const channel = MethodChannel('test/wifi_direct_mock');
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(channel, (call) async {
        if (call.method == 'startLocalHotspot') {
          return {
            'ssid': 'AndroidShare_5G',
            'passphrase': 'secret123',
            'is5GhzSupported': true,
          };
        }
        return true;
      });
      addTearDown(() {
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
            .setMockMethodCallHandler(channel, null);
      });

      final bridge = WifiDirectBridge(
        methodChannel: channel,
        eventChannel: const EventChannel('test/wifi_direct_events_mock'),
      );
      final info = await bridge.startLocalHotspot();
      expect(info, isNotNull);
      expect(info!.ssid, 'AndroidShare_5G');
      expect(info.passphrase, 'secret123');
      expect(info.is5GhzSupported, isTrue);
      expect(bridge.activeHotspot, isNotNull);

      await bridge.stopLocalHotspot();
      expect(bridge.activeHotspot, isNull);
    });

    test('MeshForegroundService start/update/isRunning/stop', () async {
      const channel = MethodChannel('test/fg_mock');
      var running = false;
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(channel, (call) async {
        switch (call.method) {
          case 'start':
            running = true;
            return true;
          case 'update':
            return true;
          case 'stop':
            running = false;
            return true;
          case 'isRunning':
            return running;
          default:
            return null;
        }
      });
      addTearDown(() {
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
            .setMockMethodCallHandler(channel, null);
      });

      final fg = MeshForegroundService(channel: channel);
      expect(await fg.isRunning(), isFalse);
      expect(await fg.start(title: 'Mesh', text: 'Active'), isTrue);
      expect(await fg.isRunning(), isTrue);
      expect(await fg.update(title: 'Mesh', text: '2 peers'), isTrue);
      expect(await fg.stop(), isTrue);
      expect(await fg.isRunning(), isFalse);
    });

    test('NativeVoiceAudioEngine invokes native audio methods', () async {
      const channel = MethodChannel('test/voice_mock');
      final calls = <String>[];
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(channel, (call) async {
        calls.add(call.method);
        return true;
      });
      addTearDown(() {
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
            .setMockMethodCallHandler(channel, null);
      });

      final engine = NativeVoiceAudioEngine(
        methodChannel: channel,
        eventChannel: const EventChannel('test/voice_events_mock'),
      );
      await engine.startCapture();
      await engine.setMuted(true);
      await engine.setSpeaker(true);
      await engine.playFrame(Uint8List.fromList([1, 2, 3, 4]));
      await engine.stopCapture();
      await engine.dispose();

      expect(
        calls,
        [
          'startCapture',
          'setMuted',
          'setSpeaker',
          'playFrame',
          'stopCapture',
          'stopCapture',
        ],
      );
    });

    test('createPlatformVoiceAudioEngine returns SimulatedVoiceAudioEngine in test',
        () {
      final engine = createPlatformVoiceAudioEngine();
      expect(engine, isA<SimulatedVoiceAudioEngine>());
    });

    test('Real TCP LanTransport + NearbyController syncs envelopes over loopback',
        () async {
      const port = 45459;

      // Peer A (server listening on loopback)
      final storeA = MemoryStore();
      await storeA.init();
      final keysA = await generateIdentityKeys();
      final identityA = IdentityController();
      await identityA.init(store: storeA);

      final envA = await Envelope.createAndSign(
        keys: keysA,
        seq: 1,
        prev: null,
        type: EnvelopeType.post,
        payload: {'authorName': 'PeerA', 'caption': 'Hello over real TCP!'},
      );
      await storeA.putEnvelope(envA, skipVerify: true);

      final transportA = createLanTransport(
        port: port,
        peerId: keysA.userId,
        displayName: 'PeerA',
      );
      final nearbyA = NearbyController(
        store: storeA,
        identity: identityA,
        transport: transportA,
      );
      await nearbyA.startDiscovery();

      // Peer B (client connecting to 127.0.0.1:45459)
      final storeB = MemoryStore();
      await storeB.init();
      final identityB = IdentityController();
      await identityB.init(store: storeB);

      final transportB = createLanTransport(
        port: 45460,
        peerId: identityB.keys!.userId,
        displayName: 'PeerB',
      );
      final nearbyB = NearbyController(
        store: storeB,
        identity: identityB,
        transport: transportB,
      );

      final result = await nearbyB.syncWithPeer(PeerEndpoint(
        peerId: keysA.userId,
        displayName: 'PeerA',
        address: '127.0.0.1:$port',
        kind: TransportKind.lan,
      ));

      expect(result.receivedEnvelopes, greaterThanOrEqualTo(1));
      final synced = await storeB.getEnvelopes(type: EnvelopeType.post);
      expect(
        synced.any((e) => e.payload['caption'] == 'Hello over real TCP!'),
        isTrue,
      );

      await nearbyA.stopDiscovery();
      await nearbyB.stopDiscovery();
      nearbyA.dispose();
      nearbyB.dispose();
      await storeA.close();
      await storeB.close();
    });
  });
}
