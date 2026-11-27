import 'dart:typed_data';

import '../domain/crypto.dart';
import 'store.dart';

/// Pure-Dart chunking & reassembly helper (256 KB chunks, SHA-256 addressed).
class BlobChunker {
  static Future<({BlobManifest manifest, Map<String, Uint8List> chunks})>
      split(Uint8List bytes, {bool pinned = false}) async {
    final totalHash = await sha256Hex(bytes);
    final chunkHashes = <String>[];
    final chunks = <String, Uint8List>{};

    if (bytes.isEmpty) {
      final emptyHash = await sha256Hex(const []);
      chunkHashes.add(emptyHash);
      chunks[emptyHash] = Uint8List(0);
    } else {
      for (var offset = 0; offset < bytes.length; offset += kChunkSizeBytes) {
        final end = (offset + kChunkSizeBytes < bytes.length)
            ? offset + kChunkSizeBytes
            : bytes.length;
        final slice = Uint8List.sublistView(bytes, offset, end);
        final chunkHash = await sha256Hex(slice);
        chunkHashes.add(chunkHash);
        chunks[chunkHash] = Uint8List.fromList(slice);
      }
    }

    return (
      manifest: BlobManifest(
        hash: totalHash,
        size: bytes.length,
        chunkHashes: chunkHashes,
        pinned: pinned,
      ),
      chunks: chunks,
    );
  }

  static Future<Uint8List?> assemble(
    BlobManifest manifest,
    Future<Uint8List?> Function(String chunkHash) getChunk,
  ) async {
    final builder = BytesBuilder(copy: false);
    for (final ch in manifest.chunkHashes) {
      final data = await getChunk(ch);
      if (data == null) return null;
      final actualHash = await sha256Hex(data);
      if (actualHash != ch) return null;
      builder.add(data);
    }
    final result = builder.toBytes();
    final fullHash = await sha256Hex(result);
    if (fullHash != manifest.hash) return null;
    return result;
  }
}
