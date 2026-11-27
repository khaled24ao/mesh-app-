import 'dart:async';

import 'package:flutter/foundation.dart';

import '../data/mock_data.dart';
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

  final List<Post> _storedPosts = [];
  final Map<String, Uint8List> _blobCache = {};
  final Set<String> _likedPostIds = {};
  int _pinnedBytes = 0;
  int _cachedBytes = 0;

  List<Post> get posts => [..._storedPosts, ...HomeRepository.getPosts()];
  int get pinnedBytes => _pinnedBytes;
  int get cachedBytes => _cachedBytes;
  Set<String> get likedPostIds => _likedPostIds;

  Uint8List? getCachedBlob(String? hash) =>
      hash == null ? null : _blobCache[hash];

  Future<void> load() async {
    final envelopes = await _store.getEnvelopes(type: EnvelopeType.post);
    _storedPosts.clear();
    for (final env in envelopes) {
      final post = _postFromEnvelope(env);
      if (post != null) {
        _storedPosts.add(post);
        await _warmBlob(post.blobHash);
      }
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

  Future<void> _refreshStorageStats() async {
    _pinnedBytes = await _store.totalBlobBytes(pinnedOnly: true);
    _cachedBytes = await _store.totalBlobBytes(pinnedOnly: false);
  }

  void _onEnvelope(Envelope env) {
    if (env.type == EnvelopeType.post) {
      final post = _postFromEnvelope(env);
      if (post != null && !_storedPosts.any((p) => p.id == post.id)) {
        _storedPosts.insert(0, post);
        _warmBlob(post.blobHash).then((_) => notifyListeners());
        _refreshStorageStats().then((_) => notifyListeners());
      }
    }
  }

  Future<Post> createPost({
    required String caption,
    Uint8List? imageBytes,
    bool isVideo = false,
  }) async {
    String? blobHash;
    if (imageBytes != null && imageBytes.isNotEmpty) {
      final manifest = await _store.putBlob(imageBytes, pinned: true);
      blobHash = manifest.hash;
      _blobCache[blobHash] = imageBytes;
    }

    final postType = blobHash == null
        ? 'text'
        : (isVideo ? 'video' : 'photo');

    final env = await _identity.publish(
      store: _store,
      type: EnvelopeType.post,
      payload: {
        'authorName': _identity.displayName,
        'caption': caption.trim(),
        'postType': postType,
        // ignore: use_null_aware_elements
        if (blobHash != null) 'blobHash': blobHash,
      },
    );

    final post = _postFromEnvelope(env)!;
    if (!_storedPosts.any((p) => p.id == post.id)) {
      _storedPosts.insert(0, post);
    }
    await _refreshStorageStats();
    notifyListeners();
    return post;
  }

  Future<void> toggleLike(String postId) async {
    final wasLiked = _likedPostIds.contains(postId);
    if (wasLiked) {
      _likedPostIds.remove(postId);
    } else {
      _likedPostIds.add(postId);
    }
    notifyListeners();

    await _identity.publish(
      store: _store,
      type: EnvelopeType.reaction,
      payload: {'targetId': postId, 'liked': !wasLiked},
    );
  }

  Future<int> clearDownloadedCache() async {
    final freed = await _store.clearUnpinnedBlobs();
    await _refreshStorageStats();
    notifyListeners();
    return freed;
  }

  Post? _postFromEnvelope(Envelope env) {
    final p = env.payload;
    final caption = (p['caption'] as String?) ?? '';
    final blobHash = p['blobHash'] as String?;
    final typeStr = (p['postType'] as String?) ?? 'text';
    return Post(
      id: env.id,
      author: (p['authorName'] as String?) ?? env.author,
      subline: 'دلوقتي',
      type: typeStr == 'photo' ? PostType.photo : PostType.text,
      mediaSeeds: blobHash != null ? const [0] : const [],
      caption: caption,
      likes: 0,
      comments: 0,
      nearbyCount: 1,
      blobHash: blobHash,
    );
  }

  @override
  void dispose() {
    _sub?.cancel();
    super.dispose();
  }
}
