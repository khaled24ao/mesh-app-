import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';

import '../core/media_compressor.dart';
import '../data/models.dart';
import '../data/store.dart';
import '../domain/envelope.dart';
import 'identity_controller.dart';

/// Feed & media controller backed by [Store].
/// Merges signed envelopes from [Store] with initial mock items.
class FeedController extends ChangeNotifier {
  FeedController({required this._store, required this._identity}) {
    _sub = _store.watchEnvelopes().listen(_onEnvelope);
  }

  final Store _store;
  final IdentityController _identity;
  StreamSubscription<Envelope>? _sub;
  bool _disposed = false;

  final List<Post> _storedPosts = [];
  final List<StoryItem> _storedStories = [];
  final Map<String, Uint8List> _blobCache = {};
  final Set<String> _deletedIds = {};
  final Map<String, Set<String>> _likersByPost = {};
  final Map<String, List<PostComment>> _commentsByPost = {};
  final Map<String, UserProfile> _profiles = {};
  final Map<String, Set<String>> _followingByUser = {};
  final Map<String, Set<String>> _followersByUser = {};
  final List<ActivityItem> _activities = [];
  final Set<String> _bookmarkedIds = {};
  final Set<String> _blockedIds = {};
  final Set<String> _mutedIds = {};
  int _pinnedBytes = 0;
  int _cachedBytes = 0;

  List<Post> get posts {
    return _storedPosts
        .where(
          (p) =>
              !_deletedIds.contains(p.id) &&
              !_blockedIds.contains(p.authorId) &&
              !_mutedIds.contains(p.authorId),
        )
        .toList();
  }

  List<Post> get myPosts => posts
      .where((p) => p.authorId == _identity.userId && p.authorId.isNotEmpty)
      .toList();

  List<Post> get bookmarkedPosts =>
      posts.where((p) => _bookmarkedIds.contains(p.id)).toList();

  List<Post> get videoPosts =>
      posts.where((p) => p.type == PostType.video).toList();

  List<StoryItem> get activeStories {
    final now = DateTime.now().millisecondsSinceEpoch;
    return _storedStories
        .where(
          (s) =>
              !_deletedIds.contains(s.id) &&
              !_blockedIds.contains(s.authorId) &&
              !_mutedIds.contains(s.authorId) &&
              (s.expiresAt == null || s.expiresAt! > now),
        )
        .toList();
  }

  int get pinnedBytes => _pinnedBytes;
  int get cachedBytes => _cachedBytes;
  Set<String> get likedPostIds => {
    for (final e in _likersByPost.entries)
      if (e.value.contains(_identity.userId)) e.key,
  };
  Set<String> get bookmarkedIds => Set.unmodifiable(_bookmarkedIds);
  Set<String> get blockedIds => Set.unmodifiable(_blockedIds);
  Set<String> get mutedIds => Set.unmodifiable(_mutedIds);
  List<ActivityItem> get activities => List.unmodifiable(_activities);
  List<UserProfile> get allProfiles => _profiles.values.toList();

  bool isLiked(String postId) =>
      _likersByPost[postId]?.contains(_identity.userId) ?? false;

  int likeCountFor(Post post) =>
      post.likes + (_likersByPost[post.id]?.length ?? 0);

  List<PostComment> commentsFor(String postId) =>
      List.unmodifiable(_commentsByPost[postId] ?? const []);

  int commentCountFor(Post post) =>
      post.comments + (_commentsByPost[post.id]?.length ?? 0);

  bool isBookmarked(String postId) => _bookmarkedIds.contains(postId);
  bool isBlocked(String userId) => _blockedIds.contains(userId);
  bool isMuted(String userId) => _mutedIds.contains(userId);

  bool isFollowing(String targetUserId) =>
      _followingByUser[_identity.userId]?.contains(targetUserId) ?? false;

  int followersCount(String userId) => _followersByUser[userId]?.length ?? 0;
  int followingCount(String userId) => _followingByUser[userId]?.length ?? 0;

  UserProfile? profileFor(String userId) => _profiles[userId];

  Uint8List? getCachedBlob(String? hash) =>
      hash == null ? null : _blobCache[hash];

  Future<void> load() async {
    _storedPosts.clear();
    _storedStories.clear();
    _deletedIds.clear();
    _likersByPost.clear();
    _commentsByPost.clear();
    _profiles.clear();
    _followingByUser.clear();
    _followersByUser.clear();
    _activities.clear();

    // Load all envelopes oldest-first so state transitions (like->unlike, follow->unfollow) replay accurately.
    final all = await _store.getEnvelopes();
    for (final env in all.reversed) {
      await _applyEnvelope(env, notify: false);
    }
    await _refreshStorageStats();
    notifyListeners();
  }

  Future<void> _warmBlob(String? hash) async {
    if (hash == null || _blobCache.containsKey(hash)) return;
    final bytes = await _store.getBlob(hash);
    if (bytes != null) {
      _blobCache[hash] = bytes;
    }
  }

  /// Warms any newly synced blobs from [Store] into the in-memory cache and
  /// notifies listeners so photos, carousels, stories, and reels appear immediately.
  Future<void> refreshBlobs() async {
    var updated = false;
    for (final p in _storedPosts) {
      if (p.blobHash != null && !_blobCache.containsKey(p.blobHash)) {
        await _warmBlob(p.blobHash);
        if (_blobCache.containsKey(p.blobHash)) updated = true;
      }
      for (final h in p.blobHashes) {
        if (!_blobCache.containsKey(h)) {
          await _warmBlob(h);
          if (_blobCache.containsKey(h)) updated = true;
        }
      }
    }
    for (final s in _storedStories) {
      if (s.blobHash != null && !_blobCache.containsKey(s.blobHash)) {
        await _warmBlob(s.blobHash);
        if (_blobCache.containsKey(s.blobHash)) updated = true;
      }
    }
    for (final u in _profiles.values) {
      if (u.avatarBlobHash != null &&
          !_blobCache.containsKey(u.avatarBlobHash)) {
        await _warmBlob(u.avatarBlobHash);
        if (_blobCache.containsKey(u.avatarBlobHash)) updated = true;
      }
    }
    if (updated && !_disposed) {
      await _refreshStorageStats();
      notifyListeners();
    }
  }

  Future<void> _refreshStorageStats() async {
    _pinnedBytes = await _store.totalBlobBytes(pinnedOnly: true);
    _cachedBytes = await _store.totalBlobBytes(pinnedOnly: false);
  }

  void _onEnvelope(Envelope env) {
    _applyEnvelope(env, notify: true);
  }

  Future<void> _applyEnvelope(Envelope env, {required bool notify}) async {
    switch (env.type) {
      case EnvelopeType.post:
        final typeStr = (env.payload['postType'] as String?) ?? 'text';
        if (typeStr == 'group_msg') {
          break;
        }
        if (typeStr == 'story') {
          final story = _storyFromEnvelope(env);
          if (story != null && !_storedStories.any((s) => s.id == story.id)) {
            _storedStories.insert(0, story);
            await _warmBlob(story.blobHash);
            await _refreshStorageStats();
          }
        } else {
          final post = _postFromEnvelope(env);
          if (post != null && !_storedPosts.any((p) => p.id == post.id)) {
            _storedPosts.insert(0, post);
            _profiles.putIfAbsent(
              env.author,
              () => UserProfile(
                userId: env.author,
                displayName: post.author,
                handle:
                    '@${env.author.substring(0, env.author.length.clamp(0, 8))}',
                updatedAt: env.createdAt,
              ),
            );
            await _warmBlob(post.blobHash);
            for (final h in post.blobHashes) {
              await _warmBlob(h);
            }
            await _refreshStorageStats();
          }
        }
      case EnvelopeType.reaction:
        final targetId = env.payload['targetId'] as String?;
        final liked = env.payload['liked'] as bool? ?? true;
        if (targetId != null && targetId.isNotEmpty) {
          final set = _likersByPost.putIfAbsent(targetId, () => <String>{});
          if (liked) {
            set.add(env.author);
            _maybeAddActivity(
              env: env,
              type: ActivityType.like,
              targetPostId: targetId,
            );
          } else {
            set.remove(env.author);
          }
        }
      case EnvelopeType.comment:
        final targetId = env.payload['targetId'] as String?;
        final text = (env.payload['text'] as String?) ?? '';
        if (targetId != null && targetId.isNotEmpty && text.trim().isNotEmpty) {
          final list = _commentsByPost.putIfAbsent(targetId, () => []);
          if (!list.any((c) => c.id == env.id)) {
            list.add(
              PostComment(
                id: env.id,
                postId: targetId,
                authorId: env.author,
                authorName:
                    (env.payload['authorName'] as String?) ??
                    _profiles[env.author]?.displayName ??
                    env.author,
                text: text.trim(),
                createdAt: env.createdAt,
              ),
            );
            _maybeAddActivity(
              env: env,
              type: ActivityType.comment,
              targetPostId: targetId,
              previewText: text.trim(),
            );
          }
        }
      case EnvelopeType.delete:
        final targetId = env.payload['targetId'] as String?;
        if (targetId != null && targetId.isNotEmpty) {
          _deletedIds.add(targetId);
          _storedPosts.removeWhere(
            (p) => p.id == targetId && p.authorId == env.author,
          );
        }
      case EnvelopeType.follow:
        final targetId = env.payload['targetId'] as String?;
        final following = env.payload['following'] as bool? ?? true;
        if (targetId != null && targetId.isNotEmpty && targetId != env.author) {
          final followingSet = _followingByUser.putIfAbsent(
            env.author,
            () => <String>{},
          );
          final followersSet = _followersByUser.putIfAbsent(
            targetId,
            () => <String>{},
          );
          if (following) {
            followingSet.add(targetId);
            followersSet.add(env.author);
            if (targetId == _identity.userId &&
                env.author != _identity.userId) {
              _activities.insert(
                0,
                ActivityItem(
                  id: env.id,
                  type: ActivityType.follow,
                  actorId: env.author,
                  actorName: _profiles[env.author]?.displayName ?? env.author,
                  createdAt: env.createdAt,
                ),
              );
            }
          } else {
            followingSet.remove(targetId);
            followersSet.remove(env.author);
          }
        }
      case EnvelopeType.profile:
        final dn = (env.payload['displayName'] as String?) ?? env.author;
        final h =
            (env.payload['handle'] as String?) ??
            '@${env.author.substring(0, env.author.length.clamp(0, 8))}';
        final bio = (env.payload['bio'] as String?) ?? '';
        final avatarHash = env.payload['avatarBlobHash'] as String?;
        final encKeyStr = env.payload['encPublicKey'] as String?;
        List<int>? encKey;
        if (encKeyStr != null && encKeyStr.isNotEmpty) {
          try {
            encKey = base64Url.decode(encKeyStr);
          } catch (_) {}
        }
        final existing = _profiles[env.author];
        if (existing == null || env.createdAt >= existing.updatedAt) {
          _profiles[env.author] = UserProfile(
            userId: env.author,
            displayName: dn,
            handle: h,
            bio: bio,
            avatarBlobHash: avatarHash,
            encPublicKey: encKey ?? existing?.encPublicKey,
            updatedAt: env.createdAt,
          );
          if (avatarHash != null) {
            await _warmBlob(avatarHash);
          }
        }
      case EnvelopeType.dm:
      case EnvelopeType.ack:
        break;
    }
    if (notify && !_disposed) notifyListeners();
  }

  void _maybeAddActivity({
    required Envelope env,
    required ActivityType type,
    required String targetPostId,
    String previewText = '',
  }) {
    if (env.author == _identity.userId) return;
    final targetPost = _storedPosts
        .where((p) => p.id == targetPostId)
        .firstOrNull;
    if (targetPost == null || targetPost.authorId != _identity.userId) return;
    if (_activities.any((a) => a.id == env.id)) return;
    _activities.insert(
      0,
      ActivityItem(
        id: env.id,
        type: type,
        actorId: env.author,
        actorName:
            (env.payload['authorName'] as String?) ??
            _profiles[env.author]?.displayName ??
            env.author,
        targetPostId: targetPostId,
        previewText: previewText,
        createdAt: env.createdAt,
      ),
    );
  }

  Future<Post> createPost({
    required String caption,
    Uint8List? imageBytes,
    List<Uint8List>? multiImageBytes,
    bool isVideo = false,
    bool isStory = false,
  }) async {
    String? blobHash;
    final List<String> blobHashes = [];

    if (multiImageBytes != null && multiImageBytes.isNotEmpty) {
      for (final rawBytes in multiImageBytes) {
        if (rawBytes.isEmpty) continue;
        final bytes = await compressImageBytes(rawBytes);
        final manifest = await _store.putBlob(bytes, pinned: true);
        blobHashes.add(manifest.hash);
        _blobCache[manifest.hash] = bytes;
      }
      if (blobHashes.isNotEmpty) {
        blobHash = blobHashes.first;
      }
    } else if (imageBytes != null && imageBytes.isNotEmpty) {
      final bytes = isVideo ? imageBytes : await compressImageBytes(imageBytes);
      final manifest = await _store.putBlob(bytes, pinned: true);
      blobHash = manifest.hash;
      _blobCache[blobHash] = bytes;
    }

    final postType = isStory
        ? 'story'
        : (blobHashes.length > 1
              ? 'carousel'
              : (blobHash == null ? 'text' : (isVideo ? 'video' : 'photo')));

    final expiresAt = isStory
        ? DateTime.now().millisecondsSinceEpoch +
              const Duration(hours: 24).inMilliseconds
        : null;

    final env = await _identity.publish(
      store: _store,
      type: EnvelopeType.post,
      payload: {
        'authorName': _identity.displayName,
        'caption': caption.trim(),
        'postType': postType,
        // ignore: use_null_aware_elements
        if (blobHash != null) 'blobHash': blobHash,
        if (blobHashes.length > 1) 'blobHashes': blobHashes,
        // ignore: use_null_aware_elements
        if (expiresAt != null) 'expiresAt': expiresAt,
      },
    );

    if (isStory) {
      final story = _storyFromEnvelope(env)!;
      if (!_storedStories.any((s) => s.id == story.id)) {
        _storedStories.insert(0, story);
      }
      await _refreshStorageStats();
      notifyListeners();
      return _postFromEnvelope(env)!;
    }

    final post = _postFromEnvelope(env)!;
    if (!_storedPosts.any((p) => p.id == post.id)) {
      _storedPosts.insert(0, post);
    }
    await _refreshStorageStats();
    notifyListeners();
    return post;
  }

  Future<void> toggleLike(String postId) async {
    final wasLiked = isLiked(postId);
    final set = _likersByPost.putIfAbsent(postId, () => <String>{});
    if (wasLiked) {
      set.remove(_identity.userId);
    } else {
      set.add(_identity.userId);
    }
    notifyListeners();

    await _identity.publish(
      store: _store,
      type: EnvelopeType.reaction,
      payload: {'targetId': postId, 'liked': !wasLiked},
    );
  }

  Future<PostComment?> addComment(String postId, String text) async {
    final trimmed = text.trim();
    if (trimmed.isEmpty) return null;
    final env = await _identity.publish(
      store: _store,
      type: EnvelopeType.comment,
      payload: {
        'targetId': postId,
        'text': trimmed,
        'authorName': _identity.displayName,
      },
    );
    final comment = PostComment(
      id: env.id,
      postId: postId,
      authorId: env.author,
      authorName: _identity.displayName,
      text: trimmed,
      createdAt: env.createdAt,
    );
    final list = _commentsByPost.putIfAbsent(postId, () => []);
    if (!list.any((c) => c.id == comment.id)) {
      list.add(comment);
    }
    notifyListeners();
    return comment;
  }

  Future<void> deletePost(String postId) async {
    _deletedIds.add(postId);
    _storedPosts.removeWhere((p) => p.id == postId);
    notifyListeners();
    await _identity.publish(
      store: _store,
      type: EnvelopeType.delete,
      payload: {'targetId': postId},
    );
  }

  Future<void> toggleFollow(String targetUserId) async {
    if (targetUserId.isEmpty || targetUserId == _identity.userId) return;
    final wasFollowing = isFollowing(targetUserId);
    final followingSet = _followingByUser.putIfAbsent(
      _identity.userId,
      () => <String>{},
    );
    final followersSet = _followersByUser.putIfAbsent(
      targetUserId,
      () => <String>{},
    );
    if (wasFollowing) {
      followingSet.remove(targetUserId);
      followersSet.remove(_identity.userId);
    } else {
      followingSet.add(targetUserId);
      followersSet.add(_identity.userId);
    }
    notifyListeners();

    await _identity.publish(
      store: _store,
      type: EnvelopeType.follow,
      payload: {'targetId': targetUserId, 'following': !wasFollowing},
    );
  }

  void toggleBookmark(String postId) {
    if (_bookmarkedIds.contains(postId)) {
      _bookmarkedIds.remove(postId);
    } else {
      _bookmarkedIds.add(postId);
    }
    notifyListeners();
  }

  void blockUser(String userId) {
    if (userId.isEmpty || userId == _identity.userId) return;
    _blockedIds.add(userId);
    notifyListeners();
  }

  void unblockUser(String userId) {
    _blockedIds.remove(userId);
    notifyListeners();
  }

  void muteUser(String userId) {
    if (userId.isEmpty || userId == _identity.userId) return;
    _mutedIds.add(userId);
    notifyListeners();
  }

  void unmuteUser(String userId) {
    _mutedIds.remove(userId);
    notifyListeners();
  }

  List<Post> searchPosts(String query) {
    final q = query.trim().toLowerCase();
    if (q.isEmpty) return posts;
    return posts
        .where(
          (p) =>
              p.caption.toLowerCase().contains(q) ||
              p.author.toLowerCase().contains(q),
        )
        .toList();
  }

  List<UserProfile> searchProfiles(String query) {
    final q = query.trim().toLowerCase();
    final list = _profiles.values.where((u) => !_blockedIds.contains(u.userId));
    if (q.isEmpty) return list.toList();
    return list
        .where(
          (u) =>
              u.displayName.toLowerCase().contains(q) ||
              u.handle.toLowerCase().contains(q) ||
              u.bio.toLowerCase().contains(q),
        )
        .toList();
  }

  Future<int> clearDownloadedCache() async {
    final freed = await _store.clearUnpinnedBlobs();
    await _refreshStorageStats();
    notifyListeners();
    return freed;
  }

  StoryItem? _storyFromEnvelope(Envelope env) {
    final p = env.payload;
    final blobHash = p['blobHash'] as String?;
    final expiresAt = p['expiresAt'] as int?;
    return StoryItem(
      id: env.id,
      name: (p['authorName'] as String?) ?? env.author,
      timeAgo: 'دلوقتي',
      mediaSeed: env.id.hashCode,
      isOwn: false,
      blobHash: blobHash,
      authorId: env.author,
      expiresAt: expiresAt,
    );
  }

  Post? _postFromEnvelope(Envelope env) {
    final p = env.payload;
    final caption = (p['caption'] as String?) ?? '';
    final blobHash = p['blobHash'] as String?;
    final rawHashes = p['blobHashes'];
    final blobHashes = rawHashes is List
        ? rawHashes.map((e) => e.toString()).toList()
        : const <String>[];
    final typeStr = (p['postType'] as String?) ?? 'text';
    final postType = switch (typeStr) {
      'photo' => PostType.photo,
      'video' => PostType.video,
      'carousel' => PostType.carousel,
      _ => PostType.text,
    };
    final mediaCount = blobHashes.isNotEmpty
        ? blobHashes.length
        : (blobHash != null ? 1 : 0);
    return Post(
      id: env.id,
      author: (p['authorName'] as String?) ?? env.author,
      authorId: env.author,
      subline: 'دلوقتي',
      type: postType,
      mediaSeeds: List.generate(mediaCount, (i) => i),
      caption: caption,
      likes: 0,
      comments: 0,
      nearbyCount: 1,
      blobHash: blobHash,
      blobHashes: blobHashes,
    );
  }

  @override
  void dispose() {
    _disposed = true;
    _sub?.cancel();
    super.dispose();
  }
}
