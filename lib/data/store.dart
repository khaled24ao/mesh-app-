import 'dart:typed_data';

import '../domain/envelope.dart';

const int kChunkSizeBytes = 256 * 1024; // 256 KB

class BlobManifest {
  const BlobManifest({
    required this.hash,
    required this.size,
    required this.chunkHashes,
    required this.pinned,
  });

  final String hash;
  final int size;
  final List<String> chunkHashes;
  final bool pinned;

  Map<String, dynamic> toJson() => {
        'hash': hash,
        'size': size,
        'chunkHashes': chunkHashes,
        'pinned': pinned,
      };

  factory BlobManifest.fromJson(Map<String, dynamic> json) => BlobManifest(
        hash: json['hash'] as String,
        size: (json['size'] as num).toInt(),
        chunkHashes: List<String>.from(json['chunkHashes'] as List),
        pinned: json['pinned'] as bool? ?? false,
      );
}

enum PutEnvelopeResult { inserted, duplicate, rejectedFork, rejectedInvalid }

/// Unified local storage interface for envelopes and chunked blobs.
abstract class Store {
  Future<void> init();

  /// Stores a verified envelope. Rejects invalid signatures or forks.
  Future<PutEnvelopeResult> putEnvelope(
    Envelope env, {
    bool skipVerify = false,
  });

  /// Batch-inserts multiple envelopes efficiently.
  Future<int> putEnvelopesBatch(
    List<Envelope> envs, {
    bool skipVerify = false,
  });

  Future<Envelope?> getEnvelope(String id);

  Future<Envelope?> getByAuthorSeq(String author, int seq);

  Future<Map<String, int>> getAuthorHeads();

  Future<List<Envelope>> getEnvelopes({
    EnvelopeType? type,
    String? author,
    int? limit,
  });

  Future<List<String>> getMissingIds(List<String> ids);

  Future<BlobManifest> putBlob(Uint8List bytes, {bool pinned = false});

  Future<Uint8List?> getBlob(String hash);

  Future<BlobManifest?> getBlobManifest(String hash);

  Future<bool> hasChunk(String chunkHash);

  Future<void> putChunk(String chunkHash, Uint8List bytes);

  Future<Uint8List?> getChunk(String chunkHash);

  Future<int> clearUnpinnedBlobs();

  /// Evicts oldest unpinned blobs until unpinned bytes <= [maxBytes].
  Future<int> enforceCacheLimit(int maxBytes);

  Future<int> totalBlobBytes({bool? pinnedOnly});

  Stream<Envelope> watchEnvelopes();

  Future<void> clearAll();

  Future<void> close();
}
