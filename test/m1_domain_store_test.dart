import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:mesh_app/domain/base32.dart';
import 'package:mesh_app/domain/canonical_json.dart';
import 'package:mesh_app/domain/crypto.dart';
import 'package:mesh_app/domain/envelope.dart';
import 'package:mesh_app/data/memory_store.dart';
import 'package:mesh_app/data/store.dart';

void main() {
  // ============ Base32 ============
  group('Base32', () {
    test('encode then decode round-trips', () {
      final input = Uint8List.fromList([0, 1, 2, 255, 128, 64]);
      final encoded = base32Encode(input);
      expect(encoded.length, greaterThan(0));
      final decoded = base32Decode(encoded);
      expect(decoded, equals(input));
    });

    test('empty input', () {
      expect(base32Encode([]), '');
      expect(base32Decode(''), Uint8List(0));
    });

    test('known vector: "f" -> "my"', () {
      // RFC 4648: "f" (0x66) -> "MY" (lowercase "my")
      final enc = base32Encode([0x66]);
      expect(enc, 'my');
    });
  });

  // ============ Canonical JSON ============
  group('Canonical JSON', () {
    test('keys are sorted', () {
      final json = canonicalJsonEncode({'z': 1, 'a': 2, 'm': 3});
      expect(json, '{"a":2,"m":3,"z":1}');
    });

    test('nested maps are sorted recursively', () {
      final json = canonicalJsonEncode({
        'b': {'y': 10, 'x': 20},
        'a': 1,
      });
      expect(json, '{"a":1,"b":{"x":20,"y":10}}');
    });

    test('deterministic: same input always produces same output', () {
      final obj = {'type': 'post', 'author': 'alice', 'seq': 1};
      final a = canonicalJsonEncode(obj);
      final b = canonicalJsonEncode(obj);
      expect(a, b);
    });

    test('canonicalJsonBytes returns UTF-8', () {
      final bytes = canonicalJsonBytes({'k': 'v'});
      expect(utf8.decode(bytes), '{"k":"v"}');
    });
  });

  // ============ Crypto: Identity ============
  group('Identity keys', () {
    test('generateIdentityKeys produces valid keys', () async {
      final keys = await generateIdentityKeys();
      expect(keys.userId.length, 20);
      expect(keys.signPublicKey.length, 32);
      expect(keys.signSeed.length, 32);
      expect(keys.encPublicKey.length, 32);
      expect(keys.encPrivateKey.length, 32);
    });

    test('userId is derived from signing public key', () async {
      final keys = await generateIdentityKeys();
      final derived = await deriveUserId(keys.signPublicKey);
      expect(derived, keys.userId);
    });

    test('two key generations produce different userIds', () async {
      final a = await generateIdentityKeys();
      final b = await generateIdentityKeys();
      expect(a.userId, isNot(equals(b.userId)));
    });

    test('keys serialization round-trip', () async {
      final keys = await generateIdentityKeys();
      final json = keys.toJson();
      final restored = IdentityKeys.fromJson(json);
      expect(restored.userId, keys.userId);
      expect(restored.signPublicKey, keys.signPublicKey);
      expect(restored.encPublicKey, keys.encPublicKey);
    });
  });

  // ============ Crypto: Sign / Verify ============
  group('Sign & Verify', () {
    test('sign then verify succeeds', () async {
      final keys = await generateIdentityKeys();
      final message = utf8.encode('hello mesh');
      final sig = await signMessage(keys, message);
      expect(sig.length, 64);
      final ok = await verifyMessageSignature(
        publicKeyBytes: keys.signPublicKey,
        message: message,
        signatureBytes: sig,
      );
      expect(ok, isTrue);
    });

    test('verify fails with wrong message', () async {
      final keys = await generateIdentityKeys();
      final sig = await signMessage(keys, utf8.encode('original'));
      final ok = await verifyMessageSignature(
        publicKeyBytes: keys.signPublicKey,
        message: utf8.encode('tampered'),
        signatureBytes: sig,
      );
      expect(ok, isFalse);
    });

    test('verify fails with wrong key', () async {
      final keys1 = await generateIdentityKeys();
      final keys2 = await generateIdentityKeys();
      final message = utf8.encode('test');
      final sig = await signMessage(keys1, message);
      final ok = await verifyMessageSignature(
        publicKeyBytes: keys2.signPublicKey,
        message: message,
        signatureBytes: sig,
      );
      expect(ok, isFalse);
    });
  });

  // ============ Crypto: DM seal/open ============
  group('DM encryption', () {
    test('sealDm then openDm round-trips', () async {
      final recipient = await generateIdentityKeys();
      final plaintext = utf8.encode('secret message');

      final sealed = await sealDm(
        recipientEncPublicKey: recipient.encPublicKey,
        plaintext: plaintext,
      );
      expect(sealed.length, greaterThan(72)); // header = 32+24+16

      final opened = await openDm(
        recipientKeys: recipient,
        sealedBox: sealed,
      );
      expect(utf8.decode(opened), 'secret message');
    });

    test('openDm with wrong key fails', () async {
      final recipient = await generateIdentityKeys();
      final wrong = await generateIdentityKeys();

      final sealed = await sealDm(
        recipientEncPublicKey: recipient.encPublicKey,
        plaintext: utf8.encode('hello'),
      );

      expect(
        () => openDm(recipientKeys: wrong, sealedBox: sealed),
        throwsA(anything),
      );
    });
  });

  // ============ Envelope ============
  group('Envelope', () {
    test('createAndSign produces verifiable envelope', () async {
      final keys = await generateIdentityKeys();
      final env = await Envelope.createAndSign(
        keys: keys,
        seq: 1,
        prev: null,
        type: EnvelopeType.post,
        payload: {'text': 'hello'},
      );

      expect(env.v, kEnvelopeVersion);
      expect(env.author, keys.userId);
      expect(env.seq, 1);
      expect(env.prev, isNull);
      expect(env.type, EnvelopeType.post);
      expect(env.id.length, 64); // sha256 hex

      final valid = await env.verify();
      expect(valid, isTrue);
    });

    test('verify fails when payload is tampered', () async {
      final keys = await generateIdentityKeys();
      final env = await Envelope.createAndSign(
        keys: keys,
        seq: 1,
        prev: null,
        type: EnvelopeType.post,
        payload: {'text': 'original'},
      );

      // Tamper payload
      final tampered = Envelope(
        v: env.v,
        id: env.id,
        author: env.author,
        authorPubKey: env.authorPubKey,
        authorEncPubKey: env.authorEncPubKey,
        seq: env.seq,
        prev: env.prev,
        createdAt: env.createdAt,
        type: env.type,
        payload: {'text': 'tampered'},
        sig: env.sig,
      );
      final valid = await tampered.verify();
      expect(valid, isFalse);
    });

    test('fromJson / toJson round-trip', () async {
      final keys = await generateIdentityKeys();
      final env = await Envelope.createAndSign(
        keys: keys,
        seq: 1,
        prev: null,
        type: EnvelopeType.dm,
        payload: {'to': 'someone', 'box': 'abc'},
      );

      final json = env.toJson();
      final restored = Envelope.fromJson(json);
      expect(restored.id, env.id);
      expect(restored.author, env.author);
      expect(restored.type, EnvelopeType.dm);
      expect(restored.sig, env.sig);
      expect(await restored.verify(), isTrue);
    });

    test('rejects oversized envelope', () async {
      final keys = await generateIdentityKeys();
      // 64KB = 65536 bytes; payload with large string
      final bigText = 'x' * 70000;
      expect(
        () => Envelope.createAndSign(
          keys: keys,
          seq: 1,
          prev: null,
          type: EnvelopeType.post,
          payload: {'text': bigText},
        ),
        throwsA(isA<ArgumentError>()),
      );
    });

    test('clampTimestamp caps future timestamps', () {
      final now = 1000000;
      // createdAt 10 minutes in the future (> 5 min drift)
      final future = now + 10 * 60 * 1000;
      final clamped = clampTimestamp(future, now);
      expect(clamped, now + kMaxFutureDriftMs);
    });

    test('clampTimestamp leaves past/present unchanged', () {
      final now = 1000000;
      expect(clampTimestamp(now - 5000, now), now - 5000);
      expect(clampTimestamp(now, now), now);
    });
  });

  // ============ ForkDetector ============
  group('ForkDetector', () {
    test('detects fork: two different envelopes at same seq', () async {
      final keys = await generateIdentityKeys();
      final env1 = await Envelope.createAndSign(
        keys: keys,
        seq: 1,
        prev: null,
        type: EnvelopeType.post,
        payload: {'text': 'first'},
      );
      final env2 = await Envelope.createAndSign(
        keys: keys,
        seq: 1,
        prev: null,
        type: EnvelopeType.post,
        payload: {'text': 'second'},
      );

      expect(
        ForkDetector.isFork(incoming: env2, existingAtSameSeq: env1),
        isTrue,
      );
    });

    test('no fork: same envelope at same seq', () async {
      final keys = await generateIdentityKeys();
      final env = await Envelope.createAndSign(
        keys: keys,
        seq: 1,
        prev: null,
        type: EnvelopeType.post,
        payload: {'text': 'hello'},
      );

      expect(
        ForkDetector.isFork(incoming: env, existingAtSameSeq: env),
        isFalse,
      );
    });

    test('detects fork: wrong prev pointer', () async {
      final keys = await generateIdentityKeys();
      final env1 = await Envelope.createAndSign(
        keys: keys,
        seq: 1,
        prev: null,
        type: EnvelopeType.post,
        payload: {'text': 'first'},
      );
      // Create seq=2 but with wrong prev
      final env2 = await Envelope.createAndSign(
        keys: keys,
        seq: 2,
        prev: 'wrong_prev_id',
        type: EnvelopeType.post,
        payload: {'text': 'second'},
      );

      expect(
        ForkDetector.isFork(incoming: env2, prevHead: env1),
        isTrue,
      );
    });
  });

  // ============ MemoryStore: Envelopes ============
  group('MemoryStore envelopes', () {
    late MemoryStore store;
    late IdentityKeys keys;

    setUp(() async {
      store = MemoryStore();
      await store.init();
      keys = await generateIdentityKeys();
    });

    tearDown(() async {
      await store.close();
    });

    test('put and get envelope', () async {
      final env = await Envelope.createAndSign(
        keys: keys,
        seq: 1,
        prev: null,
        type: EnvelopeType.post,
        payload: {'caption': 'test'},
      );

      final result = await store.putEnvelope(env, skipVerify: true);
      expect(result, PutEnvelopeResult.inserted);

      final fetched = await store.getEnvelope(env.id);
      expect(fetched, isNotNull);
      expect(fetched!.id, env.id);
    });

    test('duplicate returns duplicate', () async {
      final env = await Envelope.createAndSign(
        keys: keys,
        seq: 1,
        prev: null,
        type: EnvelopeType.post,
        payload: {'caption': 'test'},
      );
      await store.putEnvelope(env, skipVerify: true);
      final result = await store.putEnvelope(env, skipVerify: true);
      expect(result, PutEnvelopeResult.duplicate);
    });

    test('getByAuthorSeq works', () async {
      final env = await Envelope.createAndSign(
        keys: keys,
        seq: 1,
        prev: null,
        type: EnvelopeType.post,
        payload: {'caption': 'seq1'},
      );
      await store.putEnvelope(env, skipVerify: true);

      final fetched = await store.getByAuthorSeq(keys.userId, 1);
      expect(fetched, isNotNull);
      expect(fetched!.id, env.id);

      final missing = await store.getByAuthorSeq(keys.userId, 2);
      expect(missing, isNull);
    });

    test('getAuthorHeads tracks max seq', () async {
      final env1 = await Envelope.createAndSign(
        keys: keys,
        seq: 1,
        prev: null,
        type: EnvelopeType.post,
        payload: {'caption': 'one'},
      );
      await store.putEnvelope(env1, skipVerify: true);

      final env2 = await Envelope.createAndSign(
        keys: keys,
        seq: 2,
        prev: env1.id,
        type: EnvelopeType.post,
        payload: {'caption': 'two'},
      );
      await store.putEnvelope(env2, skipVerify: true);

      final heads = await store.getAuthorHeads();
      expect(heads[keys.userId], 2);
    });

    test('getEnvelopes filters by type', () async {
      final post = await Envelope.createAndSign(
        keys: keys,
        seq: 1,
        prev: null,
        type: EnvelopeType.post,
        payload: {'caption': 'post'},
      );
      await store.putEnvelope(post, skipVerify: true);

      final reaction = await Envelope.createAndSign(
        keys: keys,
        seq: 2,
        prev: post.id,
        type: EnvelopeType.reaction,
        payload: {'targetId': post.id, 'liked': true},
      );
      await store.putEnvelope(reaction, skipVerify: true);

      final posts = await store.getEnvelopes(type: EnvelopeType.post);
      expect(posts.length, 1);
      expect(posts.first.type, EnvelopeType.post);
    });

    test('fork is rejected', () async {
      final env1 = await Envelope.createAndSign(
        keys: keys,
        seq: 1,
        prev: null,
        type: EnvelopeType.post,
        payload: {'text': 'first'},
      );
      await store.putEnvelope(env1, skipVerify: true);

      final fork = await Envelope.createAndSign(
        keys: keys,
        seq: 1,
        prev: null,
        type: EnvelopeType.post,
        payload: {'text': 'fork'},
      );
      final result = await store.putEnvelope(fork, skipVerify: true);
      expect(result, PutEnvelopeResult.rejectedFork);
    });

    test('watchEnvelopes emits on insert', () async {
      final env = await Envelope.createAndSign(
        keys: keys,
        seq: 1,
        prev: null,
        type: EnvelopeType.post,
        payload: {'caption': 'live'},
      );

      final future = store.watchEnvelopes().first;
      await store.putEnvelope(env, skipVerify: true);
      final received = await future;
      expect(received.id, env.id);
    });

    test('clearAll empties the store', () async {
      final env = await Envelope.createAndSign(
        keys: keys,
        seq: 1,
        prev: null,
        type: EnvelopeType.post,
        payload: {'caption': 'test'},
      );
      await store.putEnvelope(env, skipVerify: true);
      await store.clearAll();

      final fetched = await store.getEnvelope(env.id);
      expect(fetched, isNull);
    });

    test('getMissingIds returns only missing', () async {
      final env = await Envelope.createAndSign(
        keys: keys,
        seq: 1,
        prev: null,
        type: EnvelopeType.post,
        payload: {'caption': 'test'},
      );
      await store.putEnvelope(env, skipVerify: true);

      final missing = await store.getMissingIds([env.id, 'nonexistent']);
      expect(missing, ['nonexistent']);
    });
  });

  // ============ MemoryStore: Blobs ============
  group('MemoryStore blobs', () {
    late MemoryStore store;

    setUp(() async {
      store = MemoryStore();
      await store.init();
    });

    tearDown(() async {
      await store.close();
    });

    test('putBlob and getBlob round-trip small data', () async {
      final data = Uint8List.fromList(utf8.encode('hello blob'));
      final manifest = await store.putBlob(data, pinned: true);

      expect(manifest.hash.length, 64);
      expect(manifest.size, data.length);
      expect(manifest.pinned, isTrue);

      final retrieved = await store.getBlob(manifest.hash);
      expect(retrieved, isNotNull);
      expect(retrieved, equals(data));
    });

    test('putBlob chunks large data (> 256KB)', () async {
      // Create data larger than one chunk (256KB)
      final data = Uint8List(300 * 1024); // 300 KB
      for (var i = 0; i < data.length; i++) {
        data[i] = i % 256;
      }
      final manifest = await store.putBlob(data, pinned: false);

      expect(manifest.chunkHashes.length, 2); // 256KB + 44KB
      expect(manifest.size, data.length);

      final retrieved = await store.getBlob(manifest.hash);
      expect(retrieved, isNotNull);
      expect(retrieved, equals(data));
    });

    test('clearUnpinnedBlobs removes only unpinned', () async {
      final pinned = Uint8List.fromList([1, 2, 3]);
      final unpinned = Uint8List.fromList([4, 5, 6]);

      final m1 = await store.putBlob(pinned, pinned: true);
      final m2 = await store.putBlob(unpinned, pinned: false);

      final freed = await store.clearUnpinnedBlobs();
      expect(freed, 3);

      expect(await store.getBlob(m1.hash), isNotNull);
      expect(await store.getBlob(m2.hash), isNull);
    });

    test('totalBlobBytes counts correctly', () async {
      final d1 = Uint8List.fromList([1, 2, 3, 4, 5]); // 5 bytes
      final d2 = Uint8List.fromList([10, 20, 30]); // 3 bytes

      await store.putBlob(d1, pinned: true);
      await store.putBlob(d2, pinned: false);

      final pinnedTotal = await store.totalBlobBytes(pinnedOnly: true);
      expect(pinnedTotal, 5);
      final unpinnedTotal = await store.totalBlobBytes(pinnedOnly: false);
      expect(unpinnedTotal, 3);
    });

    test('getBlob returns null for unknown hash', () async {
      final result = await store.getBlob('nonexistent');
      expect(result, isNull);
    });
  });

  // ============ SHA-256 ============
  group('SHA-256', () {
    test('sha256Hex produces correct length', () async {
      final hex = await sha256Hex(utf8.encode('test'));
      expect(hex.length, 64);
    });

    test('sha256Hex is deterministic', () async {
      final a = await sha256Hex(utf8.encode('hello'));
      final b = await sha256Hex(utf8.encode('hello'));
      expect(a, b);
    });

    test('sha256Hex differs for different input', () async {
      final a = await sha256Hex(utf8.encode('hello'));
      final b = await sha256Hex(utf8.encode('world'));
      expect(a, isNot(equals(b)));
    });
  });
}
