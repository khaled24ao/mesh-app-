# Mesh — Design Assumptions

Recorded per spec instructions. These are decisions made when the spec was ambiguous.

## M1

1. **IdentityController without flutter_secure_storage in tests**: When `_secureStorage` is null (tests, web), keys are generated in memory and not persisted. This is intentional for testability and Chrome preview.

2. **FeedController merges mock + store posts**: During development, `FeedController.posts` returns stored envelope posts first, then mock data from `HomeRepository.getPosts()`. This ensures the UI always has content to show. Once full sync is wired, mock data will be removed.

3. **DM sealed box uses ephemeral X25519 keys**: Each `sealDm` call generates a fresh ephemeral X25519 keypair for forward secrecy. The sender stores a second sealed box encrypted to their own key so they can read sent messages after restart.

4. **EnvelopeType includes `comment` and `delete`**: Added `comment` and `delete` to the enum even though they aren't fully wired yet, to avoid breaking changes when they're needed in M2/M3. The spec mentions `tombstone` for deletion; we map it to `delete` in the enum.

5. **Store.getEnvelopes returns newest-first**: When no explicit sort is specified, envelopes are returned sorted by `createdAt DESC`. This matches feed display order.

6. **Blob chunk verification on reassembly**: `BlobChunker.assemble` verifies each chunk hash and the final assembled hash. If any chunk is corrupt or missing, it returns null rather than partial data.

7. **MemoryStore used for web builds**: The conditional import in `store_factory.dart` returns `MemoryStore` on web and `SqliteStore` on `dart:io` platforms. Web data is ephemeral (lost on page reload).

8. **Post model keeps both `mediaSeeds` and `blobHash`**: `mediaSeeds` is used for mock/placeholder images; `blobHash` is used for real blob-backed images from the Store. When `blobHash` is set, the UI should prefer it over `mediaSeeds`.
