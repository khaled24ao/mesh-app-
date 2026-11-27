import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';

import 'package:mesh_app/app/identity_controller.dart';
import 'package:mesh_app/app/nearby_controller.dart';
import 'package:mesh_app/data/memory_store.dart';
import 'package:mesh_app/domain/crypto.dart';
import 'package:mesh_app/domain/envelope.dart';
import 'package:mesh_app/domain/sync_protocol.dart';
import 'package:mesh_app/net/in_memory_transport.dart';
import 'package:mesh_app/net/simulated_peer_transport.dart';

void main() {
  group('SyncFrame', () {
    test('encode and decode round-trips', () {
      const frame = SyncFrame(
        type: SyncFrameType.hello,
        body: {'v': 1, 'userId': 'abc123'},
      );
      final encoded = frame.encode();
      final decoded = SyncFrame.decode(encoded);
      expect(decoded.type, SyncFrameType.hello);
      expect(decoded.body['v'], 1);
      expect(decoded.body['userId'], 'abc123');
    });

    test('rejects frame exceeding kMaxFrameBytes', () {
      final huge = 'a' * (kMaxFrameBytes + 100);
      final frame = SyncFrame(
        type: SyncFrameType.objects,
        body: {'data': huge},
      );
      expect(() => frame.encode(), throwsArgumentError);
    });

    test('rejects truncated or mismatched length', () {
      expect(
        () => SyncFrame.decode(Uint8List.fromList([0, 0])),
        throwsFormatException,
      );
      expect(
        () => SyncFrame.decode(Uint8List.fromList([0, 0, 0, 10, 1, 2])),
        throwsFormatException,
      );
    });
  });

  group('SyncSession over InMemoryTransport', () {
    test('exchanges missing signed envelopes bidirectionally', () async {
      final storeA = MemoryStore();
      final storeB = MemoryStore();
      await storeA.init();
      await storeB.init();

      final keysA = await generateIdentityKeys();
      final keysB = await generateIdentityKeys();

      // Peer A authors 2 posts
      final a1 = await Envelope.createAndSign(
        keys: keysA,
        seq: 1,
        prev: null,
        type: EnvelopeType.post,
        payload: {'caption': 'A1'},
      );
      final a2 = await Envelope.createAndSign(
        keys: keysA,
        seq: 2,
        prev: a1.id,
        type: EnvelopeType.post,
        payload: {'caption': 'A2'},
      );
      await storeA.putEnvelope(a1, skipVerify: true);
      await storeA.putEnvelope(a2, skipVerify: true);

      // Peer B authors 1 post
      final b1 = await Envelope.createAndSign(
        keys: keysB,
        seq: 1,
        prev: null,
        type: EnvelopeType.post,
        payload: {'caption': 'B1'},
      );
      await storeB.putEnvelope(b1, skipVerify: true);

      final (chanA, chanB) = createInMemoryChannelPair(
        peerAId: keysA.userId,
        peerBId: keysB.userId,
      );

      final results = await Future.wait([
        SyncSession(
          store: storeA,
          keys: keysA,
          incoming: chanA.incoming,
          send: chanA.send,
        ).run(),
        SyncSession(
          store: storeB,
          keys: keysB,
          incoming: chanB.incoming,
          send: chanB.send,
        ).run(),
      ]);

      expect(results[0].receivedEnvelopes, 1); // A got B1
      expect(results[1].receivedEnvelopes, 2); // B got A1, A2
      expect(results[0].rejectedEnvelopes, 0);
      expect(results[1].rejectedEnvelopes, 0);

      expect(await storeA.getEnvelope(b1.id), isNotNull);
      expect(await storeB.getEnvelope(a1.id), isNotNull);
      expect(await storeB.getEnvelope(a2.id), isNotNull);

      await chanA.close();
      await chanB.close();
      await storeA.close();
      await storeB.close();
    });
  });

  group('SimulatedPeerTransport & NearbyController', () {
    test('discovers simulated peer and syncs its envelopes into local Store',
        () async {
      final localStore = MemoryStore();
      await localStore.init();
      final identity = IdentityController();
      await identity.init(store: localStore);

      final transport = SimulatedPeerTransport();
      await transport.addSimulatedPeer(
        displayName: 'هوست - عمارة 14',
        isHost: true,
        seedCaptions: ['منشور تجريبي 1', 'منشور تجريبي 2'],
      );

      final nearby = NearbyController(
        store: localStore,
        identity: identity,
        transport: transport,
      );

      await nearby.startDiscovery();
      await pumpEventQueue();

      expect(nearby.isDiscovering, isTrue);
      expect(nearby.peers.length, 1);
      expect(nearby.peers.first.isHost, isTrue);

      final result = await nearby.syncWithPeer(nearby.peers.first);
      expect(result.receivedEnvelopes, 2);
      expect(result.rejectedEnvelopes, 0);
      expect(nearby.lastSyncResult?.receivedEnvelopes, 2);

      final allPosts = await localStore.getEnvelopes(type: EnvelopeType.post);
      expect(allPosts.length, 2);

      await nearby.stopDiscovery();
      nearby.dispose();
      await transport.dispose();
      await localStore.close();
    });
  });
}
