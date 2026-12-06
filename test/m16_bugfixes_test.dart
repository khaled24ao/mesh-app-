import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';

import 'package:mesh_app/app/chats_controller.dart';
import 'package:mesh_app/app/feed_controller.dart';
import 'package:mesh_app/app/identity_controller.dart';
import 'package:mesh_app/data/memory_store.dart';
import 'package:mesh_app/domain/sync_protocol.dart';
import 'package:mesh_app/net/in_memory_transport.dart';

void main() {
  group('M16 Bugfixes (Story + icon & Cross-device Blob Sync)', () {
    test('Published story has isOwn=false so + button is never duplicated',
        () async {
      final store = MemoryStore();
      await store.init();
      final identity = IdentityController();
      await identity.init(store: store);
      final feed = FeedController(store: store, identity: identity);
      await feed.load();

      await feed.createPost(
        caption: 'Story 1',
        imageBytes: Uint8List.fromList([1, 2, 3, 4]),
        isStory: true,
      );

      expect(feed.activeStories.length, 1);
      expect(feed.activeStories.first.isOwn, isFalse);

      feed.dispose();
      await Future<void>.delayed(Duration.zero);
      await store.close();
    });

    test('SyncSession transfers BlobManifest + chunks and FeedController.refreshBlobs warms them',
        () async {
      final storeA = MemoryStore();
      final storeB = MemoryStore();
      await storeA.init();
      await storeB.init();

      final idA = IdentityController();
      final idB = IdentityController();
      await idA.init(store: storeA);
      await idB.init(store: storeB);

      final feedA = FeedController(store: storeA, identity: idA);
      final feedB = FeedController(store: storeB, identity: idB);
      await feedA.load();
      await feedB.load();

      final photoBytes = Uint8List.fromList(List.generate(512, (i) => i % 255));
      final post = await feedA.createPost(
        caption: 'Photo from A',
        imageBytes: photoBytes,
      );

      final (chA, chB) = createInMemoryChannelPair();
      final resA = SyncSession(
        store: storeA,
        keys: idA.keys!,
        incoming: chA.incoming,
        send: chA.send,
      ).run();
      final resB = SyncSession(
        store: storeB,
        keys: idB.keys!,
        incoming: chB.incoming,
        send: chB.send,
      ).run();

      await Future.wait([resA, resB]);
      await feedB.refreshBlobs();

      expect(feedB.posts.any((p) => p.id == post.id), isTrue);
      expect(feedB.getCachedBlob(post.blobHash), photoBytes);

      feedA.dispose();
      feedB.dispose();
      await Future<void>.delayed(Duration.zero);
      await storeA.close();
      await storeB.close();
    });

    test('End-to-end DM with image blob & encPublicKey syncs and decrypts on peer B',
        () async {
      final storeA = MemoryStore();
      final storeB = MemoryStore();
      await storeA.init();
      await storeB.init();

      final idA = IdentityController();
      final idB = IdentityController();
      await idA.init(store: storeA);
      await idB.init(store: storeB);
      await idB.updateProfile(displayName: 'Bob', store: storeB);

      final chatsA = ChatsController(store: storeA, identity: idA);
      final chatsB = ChatsController(store: storeB, identity: idB);
      final feedA = FeedController(store: storeA, identity: idA);
      await chatsA.load();
      await chatsB.load();
      await feedA.load();

      // First sync: A learns B's profile + encPublicKey.
      final (ch1A, ch1B) = createInMemoryChannelPair();
      final s1 = await Future.wait([
        SyncSession(
          store: storeA,
          keys: idA.keys!,
          incoming: ch1A.incoming,
          send: ch1A.send,
        ).run(),
        SyncSession(
          store: storeB,
          keys: idB.keys!,
          incoming: ch1B.incoming,
          send: ch1B.send,
        ).run(),
      ]);
      expect(s1[0].peerEncPublicKey, idB.keys!.encPublicKey);
      expect(feedA.profileFor(idB.userId)?.encPublicKey, idB.keys!.encPublicKey);

      // A sends an encrypted DM with an image blob to B using B's synced key.
      final imgBytes = Uint8List.fromList([9, 8, 7, 6, 5, 4]);
      await chatsA.sendDm(
        peerId: idB.userId,
        peerEncPublicKey: feedA.profileFor(idB.userId)!.encPublicKey!,
        text: 'Photo',
        kind: 'image',
        mediaBytes: imgBytes,
      );

      // Second sync: B receives DM + image blob chunks and decrypts it.
      final (ch2A, ch2B) = createInMemoryChannelPair();
      await Future.wait([
        SyncSession(
          store: storeA,
          keys: idA.keys!,
          incoming: ch2A.incoming,
          send: ch2A.send,
        ).run(),
        SyncSession(
          store: storeB,
          keys: idB.keys!,
          incoming: ch2B.incoming,
          send: ch2B.send,
        ).run(),
      ]);
      await chatsB.load();

      final received = chatsB.dmsForPeer(idA.userId);
      expect(received.length, 1);
      expect(received.first.kind, 'image');
      expect(chatsB.getCachedBlob(received.first.blobHash), imgBytes);

      chatsA.dispose();
      chatsB.dispose();
      feedA.dispose();
      await Future<void>.delayed(Duration.zero);
      await storeA.close();
      await storeB.close();
    });
  });
}
