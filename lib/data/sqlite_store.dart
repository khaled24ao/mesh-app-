import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:sqflite/sqflite.dart';

import '../domain/envelope.dart';
import 'blob_store.dart';
import 'store.dart';

/// SQLite-backed [Store] for Android/mobile devices.
/// Blobs are chunked (256 KB) and stored in `chunks` table or alongside DB.
class SqliteStore implements Store {
  SqliteStore({this.dbPath});

  final String? dbPath;
  Database? _db;
  final StreamController<Envelope> _controller =
      StreamController<Envelope>.broadcast();

  @override
  Future<void> init() async {
    if (_db != null) return;
    final resolvedPath = dbPath ??
        p.join((await getApplicationDocumentsDirectory()).path, 'mesh.db');
    _db = await openDatabase(
      resolvedPath,
      version: 1,
      onCreate: (db, version) async {
        await db.execute('''
          CREATE TABLE envelopes (
            id TEXT PRIMARY KEY,
            author TEXT NOT NULL,
            seq INTEGER NOT NULL,
            prev TEXT,
            created_at INTEGER NOT NULL,
            type TEXT NOT NULL,
            raw_json TEXT NOT NULL,
            UNIQUE(author, seq)
          )
        ''');
        await db.execute(
          'CREATE INDEX idx_env_type_time ON envelopes(type, created_at DESC)',
        );
        await db.execute('''
          CREATE TABLE blobs (
            hash TEXT PRIMARY KEY,
            size INTEGER NOT NULL,
            chunk_hashes TEXT NOT NULL,
            pinned INTEGER NOT NULL DEFAULT 0
          )
        ''');
        await db.execute('''
          CREATE TABLE chunks (
            hash TEXT PRIMARY KEY,
            data BLOB NOT NULL
          )
        ''');
      },
    );
  }

  Database get _database {
    final db = _db;
    if (db == null) throw StateError('SqliteStore not initialized');
    return db;
  }

  @override
  Future<PutEnvelopeResult> putEnvelope(
    Envelope env, {
    bool skipVerify = false,
  }) async {
    final existing = await getEnvelope(env.id);
    if (existing != null) return PutEnvelopeResult.duplicate;

    if (!skipVerify && !(await env.verify())) {
      return PutEnvelopeResult.rejectedInvalid;
    }

    final existingAtSeq = await getByAuthorSeq(env.author, env.seq);
    final prevHead =
        env.seq > 1 ? await getByAuthorSeq(env.author, env.seq - 1) : null;

    if (ForkDetector.isFork(
      incoming: env,
      existingAtSameSeq: existingAtSeq,
      prevHead: prevHead,
    )) {
      return PutEnvelopeResult.rejectedFork;
    }

    await _database.insert('envelopes', {
      'id': env.id,
      'author': env.author,
      'seq': env.seq,
      'prev': env.prev,
      'created_at': env.createdAt,
      'type': env.type.name,
      'raw_json': jsonEncode(env.toJson()),
    });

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
    final insertedEnvs = <Envelope>[];
    await _database.transaction((txn) async {
      for (final env in envs) {
        if (!skipVerify && !(await env.verify())) continue;
        final existing = await txn.query(
          'envelopes',
          columns: ['id'],
          where: 'id = ?',
          whereArgs: [env.id],
          limit: 1,
        );
        if (existing.isNotEmpty) continue;
        await txn.insert('envelopes', {
          'id': env.id,
          'author': env.author,
          'seq': env.seq,
          'prev': env.prev,
          'created_at': env.createdAt,
          'type': env.type.name,
          'raw_json': jsonEncode(env.toJson()),
        });
        inserted++;
        insertedEnvs.add(env);
      }
    });
    if (!_controller.isClosed) {
      for (final env in insertedEnvs) {
        _controller.add(env);
      }
    }
    return inserted;
  }

  @override
  Future<Envelope?> getEnvelope(String id) async {
    final rows = await _database.query(
      'envelopes',
      columns: ['raw_json'],
      where: 'id = ?',
      whereArgs: [id],
      limit: 1,
    );
    if (rows.isEmpty) return null;
    return Envelope.fromJson(
      jsonDecode(rows.first['raw_json'] as String) as Map<String, dynamic>,
    );
  }

  @override
  Future<Envelope?> getByAuthorSeq(String author, int seq) async {
    final rows = await _database.query(
      'envelopes',
      columns: ['raw_json'],
      where: 'author = ? AND seq = ?',
      whereArgs: [author, seq],
      limit: 1,
    );
    if (rows.isEmpty) return null;
    return Envelope.fromJson(
      jsonDecode(rows.first['raw_json'] as String) as Map<String, dynamic>,
    );
  }

  @override
  Future<Map<String, int>> getAuthorHeads() async {
    final rows = await _database.rawQuery(
      'SELECT author, MAX(seq) AS max_seq FROM envelopes GROUP BY author',
    );
    return {
      for (final r in rows) r['author'] as String: (r['max_seq'] as num).toInt(),
    };
  }

  @override
  Future<List<Envelope>> getEnvelopes({
    EnvelopeType? type,
    String? author,
    int? limit,
  }) async {
    final whereParts = <String>[];
    final args = <Object?>[];
    if (type != null) {
      whereParts.add('type = ?');
      args.add(type.name);
    }
    if (author != null) {
      whereParts.add('author = ?');
      args.add(author);
    }
    final rows = await _database.query(
      'envelopes',
      columns: ['raw_json'],
      where: whereParts.isEmpty ? null : whereParts.join(' AND '),
      whereArgs: args.isEmpty ? null : args,
      orderBy: 'created_at DESC',
      limit: limit,
    );
    return rows
        .map((r) => Envelope.fromJson(
              jsonDecode(r['raw_json'] as String) as Map<String, dynamic>,
            ))
        .toList();
  }

  @override
  Future<List<String>> getMissingIds(List<String> ids) async {
    if (ids.isEmpty) return const [];
    final placeholders = List.filled(ids.length, '?').join(',');
    final rows = await _database.rawQuery(
      'SELECT id FROM envelopes WHERE id IN ($placeholders)',
      ids,
    );
    final found = rows.map((r) => r['id'] as String).toSet();
    return ids.where((id) => !found.contains(id)).toList();
  }

  @override
  Future<BlobManifest> putBlob(Uint8List bytes, {bool pinned = false}) async {
    final split = await BlobChunker.split(bytes, pinned: pinned);
    final existing = await getBlobManifest(split.manifest.hash);
    final effectivePinned = (existing?.pinned ?? false) || pinned;

    await _database.transaction((txn) async {
      await txn.insert(
        'blobs',
        {
          'hash': split.manifest.hash,
          'size': split.manifest.size,
          'chunk_hashes': jsonEncode(split.manifest.chunkHashes),
          'pinned': effectivePinned ? 1 : 0,
        },
        conflictAlgorithm: ConflictAlgorithm.replace,
      );
      for (final entry in split.chunks.entries) {
        await txn.insert(
          'chunks',
          {'hash': entry.key, 'data': entry.value},
          conflictAlgorithm: ConflictAlgorithm.ignore,
        );
      }
    });

    return BlobManifest(
      hash: split.manifest.hash,
      size: split.manifest.size,
      chunkHashes: split.manifest.chunkHashes,
      pinned: effectivePinned,
    );
  }

  @override
  Future<Uint8List?> getBlob(String hash) async {
    final manifest = await getBlobManifest(hash);
    if (manifest == null) return null;
    return BlobChunker.assemble(manifest, getChunk);
  }

  @override
  Future<BlobManifest?> getBlobManifest(String hash) async {
    final rows = await _database.query(
      'blobs',
      where: 'hash = ?',
      whereArgs: [hash],
      limit: 1,
    );
    if (rows.isEmpty) return null;
    final r = rows.first;
    return BlobManifest(
      hash: r['hash'] as String,
      size: (r['size'] as num).toInt(),
      chunkHashes: List<String>.from(
        jsonDecode(r['chunk_hashes'] as String) as List,
      ),
      pinned: (r['pinned'] as num).toInt() == 1,
    );
  }

  @override
  Future<bool> hasChunk(String chunkHash) async {
    final rows = await _database.query(
      'chunks',
      columns: ['hash'],
      where: 'hash = ?',
      whereArgs: [chunkHash],
      limit: 1,
    );
    return rows.isNotEmpty;
  }

  @override
  Future<void> putChunk(String chunkHash, Uint8List bytes) async {
    await _database.insert(
      'chunks',
      {'hash': chunkHash, 'data': bytes},
      conflictAlgorithm: ConflictAlgorithm.ignore,
    );
  }

  @override
  Future<Uint8List?> getChunk(String chunkHash) async {
    final rows = await _database.query(
      'chunks',
      columns: ['data'],
      where: 'hash = ?',
      whereArgs: [chunkHash],
      limit: 1,
    );
    if (rows.isEmpty) return null;
    return rows.first['data'] as Uint8List;
  }

  @override
  Future<int> clearUnpinnedBlobs() async {
    final rows = await _database.query(
      'blobs',
      columns: ['size'],
      where: 'pinned = 0',
    );
    var freed = 0;
    for (final r in rows) {
      freed += (r['size'] as num).toInt();
    }
    await _database.delete('blobs', where: 'pinned = 0');
    return freed;
  }

  @override
  Future<int> enforceCacheLimit(int maxBytes) async {
    var current = await totalBlobBytes(pinnedOnly: false);
    if (current <= maxBytes) return 0;
    final rows = await _database.query(
      'blobs',
      columns: ['hash', 'size'],
      where: 'pinned = 0',
    );
    var freed = 0;
    for (final r in rows) {
      if (current <= maxBytes) break;
      final hash = r['hash'] as String;
      final size = (r['size'] as num).toInt();
      await _database.delete('blobs', where: 'hash = ?', whereArgs: [hash]);
      current -= size;
      freed += size;
    }
    return freed;
  }

  @override
  Future<int> totalBlobBytes({bool? pinnedOnly}) async {
    final where = pinnedOnly == null
        ? null
        : (pinnedOnly ? 'pinned = 1' : 'pinned = 0');
    final rows = await _database.query(
      'blobs',
      columns: ['SUM(size) AS total'],
      where: where,
    );
    final val = rows.first['total'];
    return val == null ? 0 : (val as num).toInt();
  }

  @override
  Stream<Envelope> watchEnvelopes() => _controller.stream;

  @override
  Future<void> clearAll() async {
    await _database.delete('envelopes');
    await _database.delete('blobs');
    await _database.delete('chunks');
  }

  @override
  Future<void> close() async {
    await _controller.close();
    await _db?.close();
    _db = null;
  }
}
