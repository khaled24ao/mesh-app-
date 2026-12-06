import 'dart:async';
import 'dart:typed_data';

import '../domain/envelope.dart';
import 'blob_store.dart';
import 'store.dart';

/// In-memory [Store] implementation for tests, Chrome web preview, and fast mocks.
class MemoryStore implements Store {
  final Map<String, Envelope> _envelopes = {};
  final Map<String, Map<int, Envelope>> _byAuthorSeq = {};
  final Map<String, BlobManifest> _manifests = {};
  final Map<String, Uint8List> _chunks = {};
  final StreamController<Envelope> _controller =
      StreamController<Envelope>.broadcast();

  @override
  Future<void> init() async {}

  @override
  Future<PutEnvelopeResult> putEnvelope(
    Envelope env, {
    bool skipVerify = false,
  }) async {
    if (_envelopes.containsKey(env.id)) {
      return PutEnvelopeResult.duplicate;
    }
    if (!skipVerify && !(await env.verify())) {
      return PutEnvelopeResult.rejectedInvalid;
    }

    final authorLogs = _byAuthorSeq.putIfAbsent(env.author, () => {});
    final existingAtSeq = authorLogs[env.seq];
    Envelope? prevHead;
    if (env.seq > 1) {
      prevHead = authorLogs[env.seq - 1];
    }
    if (ForkDetector.isFork(
      incoming: env,
      existingAtSameSeq: existingAtSeq,
      prevHead: prevHead,
    )) {
      return PutEnvelopeResult.rejectedFork;
    }

    _envelopes[env.id] = env;
    authorLogs[env.seq] = env;
    if (!_controller.isClosed) {
      _controller.add(env);
    }
    return PutEnvelopeResult.inserted;
  }

  @override
  Future<int> putEnvelopesBatch(
    List<Envelope> envs, {
    bool skipVerify = false,
  }) async {
    var inserted = 0;
    for (final env in envs) {
      if (await putEnvelope(env, skipVerify: skipVerify) ==
          PutEnvelopeResult.inserted) {
        inserted++;
      }
    }
    return inserted;
  }

  @override
  Future<Envelope?> getEnvelope(String id) async => _envelopes[id];

  @override
  Future<Envelope?> getByAuthorSeq(String author, int seq) async =>
      _byAuthorSeq[author]?[seq];

  @override
  Future<Map<String, int>> getAuthorHeads() async {
    final heads = <String, int>{};
    for (final entry in _byAuthorSeq.entries) {
      if (entry.value.isEmpty) continue;
      var maxSeq = 0;
      for (final seq in entry.value.keys) {
        if (seq > maxSeq) maxSeq = seq;
      }
      heads[entry.key] = maxSeq;
    }
    return heads;
  }

  @override
  Future<List<Envelope>> getEnvelopes({
    EnvelopeType? type,
    String? author,
    int? limit,
  }) async {
    Iterable<Envelope> items = _envelopes.values;
    if (type != null) {
      items = items.where((e) => e.type == type);
    }
    if (author != null) {
      items = items.where((e) => e.author == author);
    }
    final list = items.toList()
      ..sort((a, b) => b.createdAt.compareTo(a.createdAt));
    if (limit != null && list.length > limit) {
      return list.sublist(0, limit);
    }
    return list;
  }

  @override
  Future<List<String>> getMissingIds(List<String> ids) async =>
      ids.where((id) => !_envelopes.containsKey(id)).toList();

  @override
  Future<BlobManifest> putBlob(Uint8List bytes, {bool pinned = false}) async {
    final split = await BlobChunker.split(bytes, pinned: pinned);
    final existing = _manifests[split.manifest.hash];
    final effectivePinned = (existing?.pinned ?? false) || pinned;
    final manifest = BlobManifest(
      hash: split.manifest.hash,
      size: split.manifest.size,
      chunkHashes: split.manifest.chunkHashes,
      pinned: effectivePinned,
    );
    _manifests[manifest.hash] = manifest;
    for (final entry in split.chunks.entries) {
      _chunks[entry.key] = entry.value;
    }
    return manifest;
  }

  @override
  Future<Uint8List?> getBlob(String hash) async {
    final manifest = _manifests[hash];
    if (manifest == null) return null;
    return BlobChunker.assemble(manifest, getChunk);
  }

  @override
  Future<BlobManifest?> getBlobManifest(String hash) async => _manifests[hash];

  @override
  Future<bool> hasChunk(String chunkHash) async =>
      _chunks.containsKey(chunkHash);

  @override
  Future<void> putChunk(String chunkHash, Uint8List bytes) async {
    _chunks[chunkHash] = Uint8List.fromList(bytes);
  }

  @override
  Future<Uint8List?> getChunk(String chunkHash) async => _chunks[chunkHash];

  @override
  Future<int> clearUnpinnedBlobs() async {
    final toRemove = <String>[];
    var freed = 0;
    for (final entry in _manifests.entries) {
      if (!entry.value.pinned) {
        toRemove.add(entry.key);
        freed += entry.value.size;
      }
    }
    for (final k in toRemove) {
      _manifests.remove(k);
    }
    // Remove orphaned chunks
    final referenced = <String>{};
    for (final m in _manifests.values) {
      referenced.addAll(m.chunkHashes);
    }
    _chunks.removeWhere((k, _) => !referenced.contains(k));
    return freed;
  }

  @override
  Future<int> enforceCacheLimit(int maxBytes) async {
    var current = await totalBlobBytes(pinnedOnly: false);
    if (current <= maxBytes) return 0;
    var freed = 0;
    final keys = _manifests.keys.toList();
    for (final k in keys) {
      if (current <= maxBytes) break;
      final m = _manifests[k];
      if (m != null && !m.pinned) {
        _manifests.remove(k);
        current -= m.size;
        freed += m.size;
      }
    }
    return freed;
  }

  @override
  Future<int> totalBlobBytes({bool? pinnedOnly}) async {
    var total = 0;
    for (final m in _manifests.values) {
      if (pinnedOnly == true && !m.pinned) continue;
      if (pinnedOnly == false && m.pinned) continue;
      total += m.size;
    }
    return total;
  }

  @override
  Stream<Envelope> watchEnvelopes() => _controller.stream;

  @override
  Future<void> clearAll() async {
    _envelopes.clear();
    _byAuthorSeq.clear();
    _manifests.clear();
    _chunks.clear();
  }

  @override
  Future<void> close() async {
    await _controller.close();
  }
}
