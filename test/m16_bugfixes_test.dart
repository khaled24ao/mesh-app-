import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';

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
  });
}
