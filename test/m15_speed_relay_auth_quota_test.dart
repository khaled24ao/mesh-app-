import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';

import 'package:mesh_app/app/identity_controller.dart';
import 'package:mesh_app/core/media_compressor.dart';
import 'package:mesh_app/data/memory_store.dart';
import 'package:mesh_app/domain/crypto.dart';
import 'package:mesh_app/domain/envelope.dart';
import 'package:mesh_app/domain/seed_phrase.dart';

void main() {
  group('M15 Speed, Relay, Auth & Storage Quota', () {
    test('SeedPhrase 12 words deterministically derive identical keys & Cloud Vault roundtrip',
        () async {
      final phrase = SeedPhrase.generate12Words();
      expect(phrase.split(' ').length, 12);

      final k1 = await SeedPhrase.deriveKeys(phrase);
      final k2 = await SeedPhrase.deriveKeys(phrase.toUpperCase());
      expect(k1.userId, k2.userId);
      expect(k1.signPublicKey, k2.signPublicKey);
      expect(k1.encPublicKey, k2.encPublicKey);

      final sealed = await SeedPhrase.sealVault(
        username: '@khaled',
        password: 'strong-password',
        plaintextToken: 'secret-token-123',
      );
      expect(
        await SeedPhrase.openVault(
          username: '@khaled',
          password: 'strong-password',
          sealedJson: sealed,
        ),
        'secret-token-123',
      );
      expect(
        await SeedPhrase.openVault(
          username: '@khaled',
          password: 'wrong-password',
          sealedJson: sealed,
        ),
        isNull,
      );
    });

    test('IdentityController restoreFromSeedPhrase sets deterministic userId',
        () async {
      final phrase = SeedPhrase.generate12Words();
      final id1 = IdentityController();
      final id2 = IdentityController();
      expect(await id1.restoreFromSeedPhrase(phrase), isTrue);
      expect(await id2.restoreFromSeedPhrase(phrase), isTrue);
      expect(id1.userId, id2.userId);
      expect(await id1.restoreFromSeedPhrase('too short'), isFalse);
    });

    test('Store.putEnvelopesBatch and enforceCacheLimit work accurately',
        () async {
      final store = MemoryStore();
      await store.init();
      final keys = await generateIdentityKeys();

      final env1 = await Envelope.createAndSign(
        keys: keys,
        seq: 1,
        prev: null,
        type: EnvelopeType.post,
        payload: {'caption': '1'},
      );
      final env2 = await Envelope.createAndSign(
        keys: keys,
        seq: 2,
        prev: env1.id,
        type: EnvelopeType.post,
        payload: {'caption': '2'},
      );
      final inserted = await store.putEnvelopesBatch([env1, env2]);
      expect(inserted, 2);

      // Put 2 unpinned blobs of 100 bytes each and 1 pinned blob of 100 bytes.
      await store.putBlob(Uint8List(100), pinned: false);
      await store.putBlob(Uint8List.fromList(List.filled(100, 1)), pinned: false);
      await store.putBlob(Uint8List.fromList(List.filled(100, 2)), pinned: true);

      expect(await store.totalBlobBytes(pinnedOnly: false), 200);
      final freed = await store.enforceCacheLimit(100);
      expect(freed, 100);
      expect(await store.totalBlobBytes(pinnedOnly: false), 100);
      expect(await store.totalBlobBytes(pinnedOnly: true), 100);

      await store.close();
    });

    test('compressImageBytes returns bytes safely in test environment', () async {
      final input = Uint8List.fromList([1, 2, 3, 4]);
      final output = await compressImageBytes(input);
      expect(output, input);
    });
  });
}
