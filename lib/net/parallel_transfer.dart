import 'dart:async';
import 'dart:math';

import '../data/store.dart';
import '../domain/crypto.dart';
import '../domain/sync_protocol.dart';
import 'transport.dart';

class ParallelTransferStats {
  const ParallelTransferStats({
    required this.chunksTransferred,
    required this.bytesTransferred,
    required this.elapsed,
    required this.streamsUsed,
  });

  final int chunksTransferred;
  final int bytesTransferred;
  final Duration elapsed;
  final int streamsUsed;

  double get megabytesPerSecond {
    final ms = elapsed.inMilliseconds;
    if (ms <= 0) return 0;
    return (bytesTransferred / (1024 * 1024)) / (ms / 1000.0);
  }
}

/// Transfers missing blob chunks over up to [maxStreams] parallel [Channel]s
/// to saturate 5 GHz Wi-Fi Direct / LAN links for large video transfers.
class ParallelChunkTransfer {
  ParallelChunkTransfer({
    required this.store,
    required this.keys,
    this.maxStreams = 4,
  });

  final Store store;
  final IdentityKeys keys;
  final int maxStreams;

  /// Fetches [chunkHashes] (skipping any already in [store]) across parallel
  /// connections opened via [openChannel].
  Future<ParallelTransferStats> fetchChunks({
    required List<String> chunkHashes,
    required Future<Channel> Function() openChannel,
    void Function(int completed, int total)? onProgress,
  }) async {
    final sw = Stopwatch()..start();
    final missing = <String>[];
    for (final h in chunkHashes) {
      if (!await store.hasChunk(h)) {
        missing.add(h);
      }
    }
    if (missing.isEmpty) {
      sw.stop();
      return ParallelTransferStats(
        chunksTransferred: 0,
        bytesTransferred: 0,
        elapsed: sw.elapsed,
        streamsUsed: 0,
      );
    }

    final streamCount = min(maxStreams, missing.length);
    final buckets = List.generate(streamCount, (_) => <String>[]);
    for (var i = 0; i < missing.length; i++) {
      buckets[i % streamCount].add(missing[i]);
    }

    var completed = 0;
    var totalBytes = 0;

    await Future.wait(
      buckets.map((bucket) async {
        final channel = await openChannel();
        try {
          final result = await SyncSession(
            store: store,
            keys: keys,
            incoming: channel.incoming,
            send: channel.send,
            extraWantChunks: bucket,
          ).run();
          completed += result.receivedChunks;
          totalBytes += result.receivedChunks * (256 * 1024);
          onProgress?.call(completed, missing.length);
        } finally {
          await channel.close();
        }
      }),
    );

    sw.stop();
    return ParallelTransferStats(
      chunksTransferred: completed,
      bytesTransferred: totalBytes,
      elapsed: sw.elapsed,
      streamsUsed: streamCount,
    );
  }
}
