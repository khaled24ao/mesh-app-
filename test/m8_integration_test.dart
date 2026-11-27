import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:mesh_app/app/feed_controller.dart';
import 'package:mesh_app/app/identity_controller.dart';
import 'package:mesh_app/app/nearby_controller.dart';
import 'package:mesh_app/data/memory_store.dart';
import 'package:mesh_app/domain/crypto.dart';
import 'package:mesh_app/domain/envelope.dart';
import 'package:mesh_app/domain/sync_protocol.dart';
import 'package:mesh_app/net/android_connectivity_monitor.dart';
import 'package:mesh_app/net/android_permissions.dart';
import 'package:mesh_app/net/connectivity_monitor.dart';
import 'package:mesh_app/net/in_memory_transport.dart';
import 'package:mesh_app/net/mesh_foreground_service.dart';
import 'package:mesh_app/net/parallel_transfer.dart';
import 'package:mesh_app/net/share_intent_bridge.dart';
import 'package:mesh_app/net/simulated_peer_transport.dart';
import 'package:mesh_app/net/wifi_direct_transport.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('M8 Integration & Hardening', () {
    test('AndroidConnectivityMonitor handles missing plugin gracefully',
        () async {
      final monitor = AndroidConnectivityMonitor(
        methodChannel: const MethodChannel('test/conn_missing'),
        eventChannel: const EventChannel('test/conn_missing_events'),
      );
      final state = await monitor.checkNow();
      expect(state, ConnectivityState.none);
      monitor.dispose();
    });

    test('AndroidConnectivityMonitor invokes checkNow on MethodChannel',
        () async {
      const channel = MethodChannel('test/conn_mock');
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(channel, (call) async {
        if (call.method == 'checkNow') return 'wifi';
        return null;
      });
      addTearDown(() {
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
            .setMockMethodCallHandler(channel, null);
      });

      final monitor = AndroidConnectivityMonitor(
        methodChannel: channel,
        eventChannel: const EventChannel('test/conn_mock_events'),
      );
      final state = await monitor.checkNow();
      expect(state, ConnectivityState.wifi);
      monitor.dispose();
    });

    test('AndroidPermissions mocked roundtrip', () async {
      const channel = MethodChannel('test/perms_mock');
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(channel, (call) async {
        if (call.method == 'hasMeshPermissions') return true;
        if (call.method == 'requestMeshPermissions') return true;
        if (call.method == 'hasAudioPermissions') return false;
        if (call.method == 'requestAudioPermissions') return true;
        return null;
      });
      addTearDown(() {
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
            .setMockMethodCallHandler(channel, null);
      });

      final perms = AndroidPermissions(channel: channel);
      expect(await perms.hasMeshPermissions(), isTrue);
      expect(await perms.requestMeshPermissions(), isTrue);
      expect(await perms.hasAudioPermissions(), isFalse);
      expect(await perms.requestAudioPermissions(), isTrue);
    });

    test('ShareIntentBridge consumeInitialShare returns null when no share',
        () async {
      final bridge = ShareIntentBridge(
        methodChannel: const MethodChannel('test/share_missing'),
        eventChannel: const EventChannel('test/share_missing_events'),
      );
      final item = await bridge.consumeInitialShare();
      expect(item, isNull);
      await bridge.dispose();
    });

    test('ShareIntentBridge parses shared media from MethodChannel', () async {
      const channel = MethodChannel('test/share_mock');
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(channel, (call) async {
        if (call.method == 'consumeInitialShare') {
          return {
            'path': '/data/cache/shared_123.mp4',
            'mimeType': 'video/mp4',
            'caption': 'Look at this',
          };
        }
        return null;
      });
      addTearDown(() {
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
            .setMockMethodCallHandler(channel, null);
      });

      final bridge = ShareIntentBridge(
        methodChannel: channel,
        eventChannel: const EventChannel('test/share_mock_events'),
      );
      final item = await bridge.consumeInitialShare();
      expect(item, isNotNull);
      expect(item!.path, '/data/cache/shared_123.mp4');
      expect(item.mimeType, 'video/mp4');
      expect(item.isVideo, isTrue);
      expect(item.caption, 'Look at this');
      await bridge.dispose();
    });

    test('FeedController.createPost with imageBytes stores blob and sets postType photo', () async {
      final store = MemoryStore();
      await store.init();
      final identity = IdentityController();
      await identity.init(store: store);
      final feed = FeedController(store: store, identity: identity);
      await feed.load();

      final fakeImage = Uint8List.fromList(List.generate(1000, (i) => i % 256));
      final post = await feed.createPost(
        caption: 'Photo post test',
        imageBytes: fakeImage,
      );

      expect(post.id, isNotEmpty);
      expect(feed.posts.any((p) => p.id == post.id), isTrue);

      final envs = await store.getEnvelopes(type: EnvelopeType.post);
      final env = envs.firstWhere((e) => e.id == post.id);
      expect(env.payload['postType'], 'photo');
      expect(env.payload['blobHash'], isNotEmpty);
      await store.close();
    });

    test('FeedController.createPost with isVideo true sets postType video', () async {
      final store = MemoryStore();
      await store.init();
      final identity = IdentityController();
      await identity.init(store: store);
      final feed = FeedController(store: store, identity: identity);
      await feed.load();

      final fakeVideo = Uint8List.fromList(List.generate(5000, (i) => i % 256));
      final post = await feed.createPost(
        caption: 'Video post test',
        imageBytes: fakeVideo,
        isVideo: true,
      );

      final envs = await store.getEnvelopes(type: EnvelopeType.post);
      final env = envs.firstWhere((e) => e.id == post.id);
      expect(env.payload['postType'], 'video');
      await store.close();
    });

    test('NearbyController setBackgroundSyncEnabled with mock foreground service', () async {
      final store = MemoryStore();
      await store.init();
      final identity = IdentityController();
      await identity.init(store: store);
      final transport = SimulatedPeerTransport();

      const fgChannel = MethodChannel('test/fg_m8_mock');
      var running = false;
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(fgChannel, (call) async {
        switch (call.method) {
          case 'start':
            running = true;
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
            .setMockMethodCallHandler(fgChannel, null);
      });

      final fg = MeshForegroundService(channel: fgChannel);
      final nearby = NearbyController(
        store: store,
        identity: identity,
        transport: transport,
        foregroundService: fg,
      );

      expect(nearby.isBackgroundSyncActive, isFalse);
      await nearby.setBackgroundSyncEnabled(true);
      expect(nearby.isBackgroundSyncActive, isTrue);
      await nearby.setBackgroundSyncEnabled(false);
      expect(nearby.isBackgroundSyncActive, isFalse);

      nearby.dispose();
      await store.close();
    });

    test('NearbyController startFastHotspot with mock WifiDirectBridge', () async {
      final store = MemoryStore();
      await store.init();
      final identity = IdentityController();
      await identity.init(store: store);
      final transport = SimulatedPeerTransport();

      const wdChannel = MethodChannel('test/wd_m8_mock');
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(wdChannel, (call) async {
        if (call.method == 'startLocalHotspot') {
          return {
            'ssid': 'Mesh_5G_Test',
            'passphrase': 'pass123',
            'is5GhzSupported': true,
          };
        }
        return true;
      });
      addTearDown(() {
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
            .setMockMethodCallHandler(wdChannel, null);
      });

      final wifiDirect = WifiDirectBridge(
        methodChannel: wdChannel,
        eventChannel: const EventChannel('test/wd_m8_events'),
      );
      final nearby = NearbyController(
        store: store,
        identity: identity,
        transport: transport,
        wifiDirect: wifiDirect,
      );

      final info = await nearby.startFastHotspot();
      expect(info, isNotNull);
      expect(info!.ssid, 'Mesh_5G_Test');
      expect(info.is5GhzSupported, isTrue);
      expect(nearby.activeHotspot, isNotNull);

      nearby.dispose();
      await store.close();
    });

    test('ParallelChunkTransfer skips already-stored chunks', () async {
      final store = MemoryStore();
      await store.init();
      final keys = await generateIdentityKeys();

      // Pre-store a chunk
      final chunkData = Uint8List.fromList([10, 20, 30]);
      final chunkHash = await sha256Hex(chunkData);
      await store.putChunk(chunkHash, chunkData);

      final transfer = ParallelChunkTransfer(
        store: store,
        keys: keys,
        maxStreams: 2,
      );

      final stats = await transfer.fetchChunks(
        chunkHashes: [chunkHash],
        openChannel: () async => throw StateError('Should not open channel'),
      );

      expect(stats.chunksTransferred, 0);
      expect(stats.streamsUsed, 0);
      await store.close();
    });

    test('SyncSession with extraWantChunks includes them in WANT_CHUNKS', () async {
      final storeA = MemoryStore();
      await storeA.init();
      final keysA = await generateIdentityKeys();

      // Put a chunk that peer B will request
      final chunkData = Uint8List.fromList(List.generate(100, (i) => i));
      final chunkHash = await sha256Hex(chunkData);
      await storeA.putChunk(chunkHash, chunkData);

      final storeB = MemoryStore();
      await storeB.init();
      final keysB = await generateIdentityKeys();

      final (chanA, chanB) = createInMemoryChannelPair(
        peerAId: keysA.userId,
        peerBId: keysB.userId,
      );

      // A runs normal sync (server side)
      final futureA = SyncSession(
        store: storeA,
        keys: keysA,
        incoming: chanA.incoming,
        send: chanA.send,
      ).run();

      // B requests extraWantChunks
      final resultB = await SyncSession(
        store: storeB,
        keys: keysB,
        incoming: chanB.incoming,
        send: chanB.send,
        extraWantChunks: [chunkHash],
      ).run();

      await futureA;

      expect(resultB.receivedChunks, 1);

      // B should have received the chunk
      expect(await storeB.hasChunk(chunkHash), isTrue);
      final retrieved = await storeB.getChunk(chunkHash);
      expect(retrieved, chunkData);

      await chanA.close();
      await chanB.close();
      await storeA.close();
      await storeB.close();
    });
  });
}
