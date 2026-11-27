import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:mesh_app/app/app_scope.dart';
import 'package:mesh_app/app/feed_controller.dart';
import 'package:mesh_app/app/identity_controller.dart';
import 'package:mesh_app/app/settings_controller.dart';
import 'package:mesh_app/data/memory_store.dart';
import 'package:mesh_app/data/models.dart';
import 'package:mesh_app/l10n/app_localizations.dart';
import 'package:mesh_app/screens/home/post_card.dart';
import 'package:mesh_app/screens/reels/reels_screen.dart';

// 1x1 transparent PNG bytes.
final _kTinyPng = Uint8List.fromList(<int>[
  0x89, 0x50, 0x4E, 0x47, 0x0D, 0x0A, 0x1A, 0x0A, 0x00, 0x00, 0x00, 0x0D,
  0x49, 0x48, 0x44, 0x52, 0x00, 0x00, 0x00, 0x01, 0x00, 0x00, 0x00, 0x01,
  0x08, 0x06, 0x00, 0x00, 0x00, 0x1F, 0x15, 0xC4, 0x89, 0x00, 0x00, 0x00,
  0x0A, 0x49, 0x44, 0x41, 0x54, 0x78, 0x9C, 0x63, 0x00, 0x01, 0x00, 0x00,
  0x05, 0x00, 0x01, 0x0D, 0x0A, 0x2D, 0xB4, 0x00, 0x00, 0x00, 0x00, 0x49,
  0x45, 0x4E, 0x44, 0xAE, 0x42, 0x60, 0x82,
]);

void main() {
  group('M10 Real Media, Carousel, Stories & Reels', () {
    test('Carousel post stores multiple pinned blobs and reloads from Store',
        () async {
      final store = MemoryStore();
      await store.init();
      final identity = IdentityController();
      await identity.init(store: store);
      final feed = FeedController(store: store, identity: identity);
      await feed.load();

      final img1 = Uint8List.fromList([..._kTinyPng, 1]);
      final img2 = Uint8List.fromList([..._kTinyPng, 2]);
      final post = await feed.createPost(
        caption: 'Multi photo!',
        multiImageBytes: [img1, img2],
      );

      expect(post.type, PostType.carousel);
      expect(post.blobHashes.length, 2);
      expect(feed.getCachedBlob(post.blobHashes[0]), isNotNull);
      expect(feed.getCachedBlob(post.blobHashes[1]), isNotNull);

      final feed2 = FeedController(store: store, identity: identity);
      await feed2.load();
      final reloaded = feed2.posts.firstWhere((p) => p.id == post.id);
      expect(reloaded.type, PostType.carousel);
      expect(reloaded.blobHashes.length, 2);

      feed.dispose();
      feed2.dispose();
      await store.close();
    });

    test('24h Stories appear in activeStories and stay out of feed posts',
        () async {
      final store = MemoryStore();
      await store.init();
      final identity = IdentityController();
      await identity.init(store: store);
      final feed = FeedController(store: store, identity: identity);
      await feed.load();

      await feed.createPost(
        caption: 'My 24h story',
        imageBytes: _kTinyPng,
        isStory: true,
      );

      expect(feed.activeStories.length, 1);
      expect(feed.activeStories.first.blobHash, isNotNull);
      expect(feed.activeStories.first.expiresAt, isNotNull);
      // Story envelopes with postType 'story' create a StoryItem, but
      // _postFromEnvelope still maps them as 'text' (the switch default).
      // The story was inserted into _storedStories, not _storedPosts, so it
      // must NOT appear in the main feed via _storedPosts. However
      // createPost for stories also calls _postFromEnvelope which yields a
      // Post that IS NOT inserted into _storedPosts (the isStory branch
      // returns early). So the story caption should not appear in posts.
      final storyInPosts =
          feed.posts.where((p) => p.caption == 'My 24h story').toList();
      expect(storyInPosts, isEmpty);

      // Dispose feed BEFORE closing store to avoid stream firing after dispose.
      feed.dispose();
      // Allow any pending microtasks to drain before closing.
      await Future<void>.delayed(Duration.zero);
      await store.close();
    });

    testWidgets('PostCard renders real Image.memory and ReelsScreen shows real videos',
        (tester) async {
      final store = MemoryStore();
      await store.init();
      final identity = IdentityController();
      await identity.init(store: store);
      final feed = FeedController(store: store, identity: identity);
      await feed.load();
      final settings = SettingsController()..setLocale('en');

      final photoPost = await feed.createPost(
        caption: 'Real photo',
        imageBytes: _kTinyPng,
      );
      await feed.createPost(
        caption: 'Real reel video',
        imageBytes: _kTinyPng,
        isVideo: true,
      );
      // videoPosts includes both real Store-backed posts and mock posts from
      // HomeRepository. We only care that our real video post is among them.
      expect(feed.videoPosts.any((p) => p.caption == 'Real reel video'), isTrue);

      await tester.pumpWidget(
        AppScope(
          settings: settings,
          store: store,
          identity: identity,
          feed: feed,
          child: MaterialApp(
            localizationsDelegates: S.localizationsDelegates,
            supportedLocales: S.supportedLocales,
            locale: const Locale('en'),
            home: Scaffold(
              body: SingleChildScrollView(child: PostCard(post: photoPost)),
            ),
          ),
        ),
      );
      await tester.pump();
      expect(find.byType(Image), findsOneWidget);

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
            home: Scaffold(body: ReelsScreen()),
          ),
        ),
      );
      await tester.pump();
      expect(find.text('Real reel video'), findsOneWidget);

      feed.dispose();
      await store.close();
    });
  });
}
