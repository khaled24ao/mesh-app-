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

## M4

9. **BinaryChunkFrame tag byte 0x01**: Binary chunk frames start with `0x01` after the 4-byte length prefix, while JSON frames start with `{` (`0x7B`). This allows the receiver to distinguish frame types without additional framing overhead.

10. **DTN TTL default 7 days**: DMs expire after 7 days by default (`DtnPolicy.defaultDmTtlMs`). This prevents stale messages from propagating indefinitely through the mesh. Posts and other non-DM envelopes do not expire (no `expiresAt` in payload).

11. **Acked DMs are not forwarded**: Once a DM has been acknowledged (an `ack` envelope with `ofId` matching the DM exists in the store), the DM is excluded from sync to save bandwidth. The `ack` envelope itself IS forwarded so other peers learn about delivery.

12. **Auto-ack on incoming DM**: When `ChatsController` successfully decrypts an incoming DM (not from self), it automatically publishes an `ack` envelope. This enables delivery receipts without explicit user action.

13. **Chunk pipelining with automatic resume**: `SyncSession` requests missing chunks via `WANT_CHUNKS` and receives them as pipelined `BinaryChunkFrame`s. If a chunk is already stored locally, it is skipped (not re-requested). This supports resumable large file transfer across interrupted sessions.

14. **SyncFrame max size upgraded to 2 MB**: Increased from 512 KB to 2 MB to accommodate OBJECTS frames containing multiple envelopes. Binary chunk data is transferred outside of JSON frames via `BinaryChunkFrame`, so the 2 MB limit only applies to JSON control frames.

## M6

15. **SimulatedVoiceAudioEngine for tests/web**: Voice calls use `SimulatedVoiceAudioEngine` (20ms timer emitting 60-byte zero-filled frames) in tests and Chrome preview. Native Opus codec binding via platform channel will replace it in M7 for Android builds.

16. **VoiceCodecConfig 24 kbps / 20ms frames**: Default codec config matches Opus narrowband parameters (16kHz sample rate, 24kbps bitrate, 20ms frame duration, 60 bytes per frame). These are reasonable defaults for mesh voice over constrained links.

17. **VoiceAudioFrame uses 0x02 tag**: Voice audio frames start with `0x02` after the 4-byte length prefix, distinct from `0x01` (BinaryChunkFrame) and `0x7B` (JSON SyncFrame). This allows multiplexing voice and data on the same channel.

18. **Voice Room signaling is broadcast**: Room signaling frames (roomJoin, roomLeave, muteState) are broadcast to all room members via the shared Channel. There is no dedicated room server — every participant receives and processes all signals, consistent with the decentralized mesh architecture.

## M7

19. **Native Kotlin mDNS/NSD instead of external `nsd` pub package**: Implemented `MeshNsdHelper.kt` directly via Android `NsdManager` + `WifiManager.MulticastLock` over `MethodChannel`/`EventChannel` to avoid external plugin build issues and keep full control over TXT attributes (`peerId`, `name`).

20. **IMA-ADPCM in `NativeVoiceAudioEngine.kt`**: Uses 16 kHz mono PCM compressed via 4-bit IMA-ADPCM (~64 kbps, 164 bytes/20 ms frame) in pure Kotlin, avoiding external C/NDK Opus binaries while keeping low latency and self-contained frame headers.

21. **Platform factories (`transport_factory.dart`, `voice_engine_factory.dart`)**: Use `Platform.isAndroid` on `dart:io` (so unit tests on Windows/Linux/macOS and Chrome web preview continue using `SimulatedPeerTransport` and `SimulatedVoiceAudioEngine`, while Android APK builds automatically use `LanTransport` + `NativeVoiceAudioEngine`).

## M8

22. **Real connectivity via `ConnectivityManager.NetworkCallback`**: `ConnectivityHelper.kt` replaces `MockConnectivityMonitor` on Android via `connectivity_monitor_factory*.dart`, enabling live Wi-Fi/cellular detection and the online-prompt notification/banner without `connectivity_plus` platform quirks.

23. **Share-to-Mesh via `ACTION_SEND` instead of reading other apps' caches**: Android app sandboxing prevents reading TikTok/Instagram private caches directly. `ShareIntentHelper.kt` receives `ACTION_SEND` intents for `image/*` and `video/*`, copies the shared URI into Mesh's cache, and opens `ComposerSheet` with zero extra internet bandwidth.

24. **Parallel multi-stream chunk transfer (`ParallelChunkTransfer`)**: Splits missing chunk hashes across N parallel TCP `Channel`s using `SyncSession(extraWantChunks:)` and delays `BYE` until requested chunks finish, maximizing throughput over 5 GHz Wi-Fi Direct / LAN.

25. **Runtime permissions on Android startup**: `AppShell` requests mesh & notification permissions on Android via `AndroidPermissions` (`Platform.isAndroid` guarded so desktop tests and Chrome web preview do not invoke native channels).

## M9

26. **Event-sourced social state in `FeedController.load()`**: Replays all stored envelopes oldest-first (`all.reversed`) so state transitions like like → unlike, follow → unfollow, and post → delete converge deterministically across syncs without a central server.

27. **Local-only bookmarks, mute, and block**: Bookmarks, muted users, and blocked users are stored locally per device and never broadcast as public envelopes, preserving user privacy while filtering blocked/muted authors from the feed and search results.

## M10

28. **24h Stories via `postType: 'story'`**: Stories are stored as `EnvelopeType.post` envelopes with `postType: 'story'` and an `expiresAt` timestamp (+24 hours), routed into `FeedController.activeStories` and excluded from the main feed (`FeedController.posts`).

29. **Multi-image Carousel via `blobHashes`**: Carousel posts store multiple pinned blobs in `Store` and record their ordered SHA-256 hashes in `payload['blobHashes']`, allowing `PostCard` to render real `Image.memory` slides with `MediaThumb` fallback when a blob is not yet cached.

30. **ReelsScreen merges real `videoPosts` with mock reels**: `ReelsScreen` prepends `FeedController.videoPosts` as `ReelItem`s above the repository mock reels and wires likes for real posts to `FeedController.toggleLike`.

## M11

31. **Group chat persistence via `postType: 'group_msg'`**: Neighborhood group messages use `EnvelopeType.post` with `payload['postType'] == 'group_msg'` so they sync across peers without altering the wire `EnvelopeType` enum, while `FeedController` ignores `group_msg` envelopes.

32. **DM media & voice notes inside sealed payload**: Image and voice note blobs are stored pinned in `Store` and their `blobHash`, `kind`, `voiceDuration`, and `replyTo*` metadata are encrypted inside the X25519+XChaCha20-Poly1305 DM sealed box.

## M12

33. **App Lock PIN stored as keyed hash**: `SettingsController` hashes the optional App Lock PIN with a deterministic keyed digest before saving to `SharedPreferences` and gates `AppShell` via `AppLockGate` only when a PIN is configured.

34. **Portable identity backup token**: `IdentityController.exportBackupToken()` encodes Ed25519/X25519 keys + profile metadata as base64url JSON for offline QR/clipboard backup and recovery.
