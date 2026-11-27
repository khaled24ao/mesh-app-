import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:mesh_app/app/app_scope.dart';
import 'package:mesh_app/app/feed_controller.dart';
import 'package:mesh_app/app/identity_controller.dart';
import 'package:mesh_app/app/settings_controller.dart';
import 'package:mesh_app/data/memory_store.dart';
import 'package:mesh_app/data/models.dart';
import 'package:mesh_app/domain/crypto.dart';
import 'package:mesh_app/domain/envelope.dart';
import 'package:mesh_app/l10n/app_localizations.dart';
import 'package:mesh_app/screens/home/activity_screen.dart';
import 'package:mesh_app/screens/home/comments_sheet.dart';
import 'package:mesh_app/screens/home/search_screen.dart';
import 'package:mesh_app/screens/me/edit_profile_screen.dart';
import 'package:mesh_app/screens/me/user_profile_screen.dart';

void main() {
  group('M9 Social Engine', () {
    test('Reactions, comments, bookmarks, and delete round-trip through Store',
        () async {
      final store = MemoryStore();
      await store.init();
      final identity = IdentityController();
      await identity.init(store: store);
      final feed = FeedController(store: store, identity: identity);
      await feed.load();

      final post = await feed.createPost(caption: 'Hello #mesh');
      expect(feed.likeCountFor(post), 0);
      expect(feed.isLiked(post.id), isFalse);

      await feed.toggleLike(post.id);
      expect(feed.isLiked(post.id), isTrue);
      expect(feed.likeCountFor(post), 1);

      await feed.addComment(post.id, 'Awesome post!');
      expect(feed.commentCountFor(post), 1);
      expect(feed.commentsFor(post.id).first.text, 'Awesome post!');

      feed.toggleBookmark(post.id);
      expect(feed.isBookmarked(post.id), isTrue);
      expect(feed.bookmarkedPosts.any((p) => p.id == post.id), isTrue);

      // Reload into a fresh FeedController to verify Store replay.
      final feed2 = FeedController(store: store, identity: identity);
      await feed2.load();
      expect(feed2.isLiked(post.id), isTrue);
      expect(feed2.commentsFor(post.id).length, 1);

      await feed2.deletePost(post.id);
      expect(feed2.posts.any((p) => p.id == post.id), isFalse);

      feed.dispose();
      feed2.dispose();
      await store.close();
    });

    test('Follow, profile sync, block/mute, search, and activity feed',
        () async {
      final store = MemoryStore();
      await store.init();
      final identity = IdentityController();
      await identity.init(store: store);
      final feed = FeedController(store: store, identity: identity);
      await feed.load();

      await identity.updateProfile(
        displayName: 'Khaled Mesh',
        handle: 'khaled_mesh',
        bio: 'Building offline social',
        store: store,
      );
      expect(identity.handle, '@khaled_mesh');
      expect(identity.bio, 'Building offline social');

      final myPost = await feed.createPost(caption: 'Check #offline tech');

      // Simulate a peer creating a profile, post, like, comment, and follow.
      final peerKeys = await generateIdentityKeys();
      final envProfile = await Envelope.createAndSign(
        keys: peerKeys,
        seq: 1,
        prev: null,
        type: EnvelopeType.profile,
        payload: {
          'displayName': 'Sara Peer',
          'handle': '@sara_p',
          'bio': 'Cairo node',
        },
      );
      await store.putEnvelope(envProfile, skipVerify: true);

      final envPost = await Envelope.createAndSign(
        keys: peerKeys,
        seq: 2,
        prev: envProfile.id,
        type: EnvelopeType.post,
        payload: {
          'authorName': 'Sara Peer',
          'caption': 'Peer #cairo update',
          'postType': 'text',
        },
      );
      await store.putEnvelope(envPost, skipVerify: true);

      final envLike = await Envelope.createAndSign(
        keys: peerKeys,
        seq: 3,
        prev: envPost.id,
        type: EnvelopeType.reaction,
        payload: {'targetId': myPost.id, 'liked': true},
      );
      await store.putEnvelope(envLike, skipVerify: true);

      final envComment = await Envelope.createAndSign(
        keys: peerKeys,
        seq: 4,
        prev: envLike.id,
        type: EnvelopeType.comment,
        payload: {
          'targetId': myPost.id,
          'text': 'Nice!',
          'authorName': 'Sara Peer',
        },
      );
      await store.putEnvelope(envComment, skipVerify: true);

      final envFollow = await Envelope.createAndSign(
        keys: peerKeys,
        seq: 5,
        prev: envComment.id,
        type: EnvelopeType.follow,
        payload: {'targetId': identity.userId, 'following': true},
      );
      await store.putEnvelope(envFollow, skipVerify: true);

      await Future<void>.delayed(const Duration(milliseconds: 50));

      // Activities should record follow, comment, and like.
      expect(feed.activities.length, 3);
      expect(feed.activities.any((a) => a.type == ActivityType.follow), isTrue);
      expect(feed.activities.any((a) => a.type == ActivityType.comment), isTrue);
      expect(feed.activities.any((a) => a.type == ActivityType.like), isTrue);

      // Search people & posts.
      expect(feed.searchProfiles('sara').length, 1);
      expect(feed.searchPosts('#cairo').length, 1);

      // Follow peer.
      await feed.toggleFollow(peerKeys.userId);
      expect(feed.isFollowing(peerKeys.userId), isTrue);
      expect(feed.followersCount(peerKeys.userId), 1);

      // Mute hides peer posts from feed.
      feed.muteUser(peerKeys.userId);
      expect(feed.posts.any((p) => p.authorId == peerKeys.userId), isFalse);
      feed.unmuteUser(peerKeys.userId);
      expect(feed.posts.any((p) => p.authorId == peerKeys.userId), isTrue);

      // Block hides peer posts from feed.
      feed.blockUser(peerKeys.userId);
      expect(feed.posts.any((p) => p.authorId == peerKeys.userId), isFalse);

      feed.dispose();
      await store.close();
    });

    testWidgets('M9 UI screens render and interact cleanly', (tester) async {
      final store = MemoryStore();
      await store.init();
      final identity = IdentityController();
      await identity.init(store: store);
      final feed = FeedController(store: store, identity: identity);
      await feed.load();
      final post = await feed.createPost(caption: 'UI test #mesh');
      final settings = SettingsController()..setLocale('en');

      Widget wrap(Widget child) => AppScope(
            settings: settings,
            store: store,
            identity: identity,
            feed: feed,
            child: MaterialApp(
              key: UniqueKey(),
              localizationsDelegates: S.localizationsDelegates,
              supportedLocales: S.supportedLocales,
              locale: const Locale('en'),
              home: child,
            ),
          );

      // 1. CommentsSheet
      await tester.pumpWidget(wrap(Scaffold(body: CommentsSheet(postId: post.id))));
      await tester.pump();
      await tester.enterText(
        find.byKey(const Key('comment_input')),
        'First comment!',
      );
      await tester.tap(find.byKey(const Key('comment_send_btn')));
      await tester.pumpAndSettle();
      expect(find.text('First comment!'), findsOneWidget);

      // 2. EditProfileScreen (pushed so pop returns cleanly)
      await tester.pumpWidget(
        wrap(
          Scaffold(
            body: Builder(
              builder: (ctx) => ElevatedButton(
                key: const Key('open_edit_btn'),
                onPressed: () => Navigator.of(ctx).push(
                  MaterialPageRoute<void>(
                    builder: (_) => const EditProfileScreen(),
                  ),
                ),
                child: const Text('Open'),
              ),
            ),
          ),
        ),
      );
      await tester.tap(find.byKey(const Key('open_edit_btn')));
      await tester.pumpAndSettle();
      await tester.enterText(
        find.byKey(const Key('edit_profile_bio')),
        'Mesh Pioneer',
      );
      await tester.tap(find.byKey(const Key('edit_profile_save_btn')));
      await tester.pumpAndSettle();
      expect(identity.bio, 'Mesh Pioneer');

      // 3. UserProfileScreen Follow button
      await tester.pumpWidget(
        wrap(const UserProfileScreen(userId: 'peer-123', fallbackName: 'Omar')),
      );
      await tester.pump();
      await tester.tap(find.byKey(const Key('user_profile_follow_btn')));
      await tester.pumpAndSettle();
      expect(feed.isFollowing('peer-123'), isTrue);

      // 4. ActivityScreen & SearchExploreScreen
      await tester.pumpWidget(wrap(const ActivityScreen()));
      await tester.pump();
      expect(find.text('Activity'), findsOneWidget);

      await tester.pumpWidget(wrap(const SearchExploreScreen()));
      await tester.pump();
      await tester.enterText(find.byKey(const Key('search_input')), '#mesh');
      await tester.pump();
      expect(find.text('UI test #mesh'), findsOneWidget);

      feed.dispose();
      await store.close();
    });
  });
}
