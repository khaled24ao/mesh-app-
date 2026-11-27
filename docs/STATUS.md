# Mesh — Milestone Status

## Current State
- **Completed**: **M0 (Languages + Settings)**, **M1 (Core Domain, Identity & Storage)**, **M2 (Network Mode — Hybrid Offline-First)**, **M3 (Sync Protocol + Transports + Nearby)**, **M4 (Fast Binary Transfer + DTN Routing)**, **M5 (UI Wiring + Composer)**, and **M6 (Voice Calls & Voice Rooms)**.
- `flutter analyze` = 0 issues, 91 tests passing (12 M0 + 42 M1 + 7 M2 + 5 M3 + 15 M4 + 4 M5 + 6 M6, including smoke tests).

## Milestones
- [x] **M0: Languages + Settings** — Done
  - Bundled `IBMPlexSans` (Latin) with `IBMPlexSansArabic` fallback.
  - Added `l10n.yaml` + `lib/l10n/app_en.arb` & `app_ar.arb` via `gen-l10n`.
  - Added `lib/core/formatting.dart` (`formatNumber`, `formatDouble`, `formatCount`, `applyDigits`) for `0-9` / `٠-٩` / Follow language.
  - Added `SettingsController` (persisted via `shared_preferences`) & `AppScope` (`InheritedNotifier`).
  - Replaced hardcoded RTL assumptions with `PositionedDirectional`, `AlignmentDirectional`, `BorderRadiusDirectional`, `BorderDirectional`, and `DirectionalIcon`; mirrored story tap zones.
  - Built `SettingsScreen` pushed from Me gear icon (Language, Digits, Text size 0.9x–1.3x, coming-soon sections, Delete all local data with confirmation).
  - Removed `lib/core/strings.dart`.
  - Added `test/m0_settings_l10n_test.dart`.
- [x] **M1: Core Domain, Identity & Storage** — Done
  - **Domain** (pure Dart, no Flutter imports): `base32.dart`, `canonical_json.dart`, `crypto.dart`, `envelope.dart`.
  - **Data**: `store.dart`, `blob_store.dart`, `memory_store.dart`, `sqlite_store.dart`, `store_factory.dart`.
  - **Controllers**: `identity_controller.dart`, `feed_controller.dart`, `chats_controller.dart`.
  - Added `test/m1_domain_store_test.dart` (42 tests).
- [x] **M2: Network Mode (Hybrid Offline-First)** — Done
  - Added `NetworkMode` (`offlineOnly`, `askWhenInternetAvailable`, `useInternetAutomatically`), `allowMobileData`, and `shareWithNearby` to `SettingsController` with `SharedPreferences` persistence.
  - Added `lib/net/transport.dart`, `lib/net/relay.dart`, `lib/net/connectivity_monitor.dart`, `lib/net/network_mode_controller.dart`.
  - Wired Network Mode controls into `SettingsScreen` (EN & AR).
  - Added `test/m2_network_mode_test.dart` (7 tests).
- [x] **M3: Sync Protocol + Transports + Nearby** — Done
  - **Domain** (pure Dart): `lib/domain/sync_protocol.dart` (`SyncFrame` length-prefixed JSON <= 512 KB, `SyncSession` bidirectional `HELLO`/`SUMMARY`/`WANT`/`OBJECTS`/`BYE` sync with Ed25519 + fork verification).
  - **Net**: `lib/net/in_memory_transport.dart` (`InMemoryChannel` + `createInMemoryChannelPair`), `lib/net/simulated_peer_transport.dart` (`SimulatedPeerTransport`), `lib/net/lan_transport.dart` + `lan_transport_web.dart` + `lan_transport_io.dart` (conditional import TCP socket framing).
  - **App**: `lib/app/nearby_controller.dart` (`NearbyController` managing discovery & `syncWithPeer`), exposed via `AppScope` and initialized in `main.dart`.
  - Added `test/m3_sync_transport_test.dart` (5 tests).
- [x] **M4: Fast Binary Transfer + DTN Routing** — Done
  - **Domain** (pure Dart): Upgraded `lib/domain/sync_protocol.dart` with `BinaryChunkFrame` (zero-copy raw binary streaming: `[4-byte len][0x01 tag][64-char SHA-256][raw bytes]`, zero JSON/Base64 overhead), `kMaxFrameBytes` upgraded to 2 MB, `SyncSession` with DTN filtering (expired + acked envelopes excluded), `WANT_CHUNKS` → pipelined `BinaryChunkFrame`s with automatic resume (skips already-had chunks). `SyncResult` extended with `sentChunks` and `receivedChunks`.
  - **Domain** (pure Dart): Added `lib/domain/dtn_policy.dart` (`DtnPolicy` with 7-day default DM TTL, `collectAckedIds`, `isExpired`, `shouldForward` for Store-Carry-Forward epidemic gossip).
  - **Domain**: Added `ack` to `EnvelopeType` enum in `lib/domain/envelope.dart`.
  - **App**: Upgraded `lib/app/chats_controller.dart` with delivery tracking (`_ackedDmIds`, `isDelivered`), auto-ack on incoming DMs, DTN-aware `sendDm` with `expiresAt` and `areaHint`.
  - Added `test/m4_fast_transfer_dtn_test.dart` (15 tests).
- [x] **M5: UI Wiring + Composer** — Done
  - **Composer**: Added `lib/screens/home/composer_sheet.dart` (`ComposerSheet` bottom sheet wired to `FeedController.createPost`).
  - **HomeScreen**: Wired to `FeedController.posts` (live updates on post creation/sync), `+` button opens `ComposerSheet`, pull-to-refresh triggers `NearbyController.syncWithPeer` when peers exist.
  - **ChatsScreen**: Wired to `ChatsController.dms` with delivery status indicators (`✓✓` delivered vs clock pending).
  - **NearbyScreen**: Wired to `NearbyController.peers` (live peers merged with radar/list; tap peer row to sync).
  - **MeScreen**: Wired to `IdentityController` (`displayName`, `handle`), `SettingsController.shareWithNearby`, and `FeedController` storage stats (`pinnedBytes`, `cachedBytes`, `clearDownloadedCache()`).
  - **L10n**: Added Composer, DM delivery, and Nearby sync strings in `app_en.arb` & `app_ar.arb`.
  - Added `test/m5_ui_wiring_test.dart` (4 widget tests).
- [x] **M6: Voice Calls & Voice Rooms** — Done
  - **Domain** (pure Dart): Added `lib/domain/voice_protocol.dart` (`VoiceCodecConfig` 16kHz/24kbps/20ms, `VoiceSignalFrame` length-prefixed JSON signaling for offer/answer/reject/hangup/roomJoin/roomLeave/muteState, `VoiceAudioFrame` zero-copy binary audio with `0x02` tag).
  - **Net**: Added `lib/net/voice_transport.dart` (`VoiceAudioEngine` abstract interface, `SimulatedVoiceAudioEngine` for tests & Chrome preview with 20ms timer emitting 60-byte frames).
  - **App**: Added `lib/app/voice_controller.dart` (full 1-on-1 call state machine: idle→ringingOut→ringingIn→connected→ended; Voice Rooms: joinRoom/leaveRoom/toggleMute/toggleSpeaker with `VoiceRoomParticipant` model; audio frame counters).
  - **UI**: Added `lib/screens/chats/voice_room_sheet.dart` (bottom sheet with participant grid, mute/speaker toggle, leave button); wired Voice Room pill in `ChatsScreen`.
  - **L10n**: Added `voiceRoomSubtitle`, `voiceRoomEmpty`, `voiceMute`, `voiceUnmute`, `voiceSpeaker`, `voiceLeave` in `app_en.arb` & `app_ar.arb`.
  - Added `test/m6_voice_test.dart` (6 tests: signal/audio frame encoding, 1-on-1 call flow, voice room, widget test).

## Deviations & Notes
- `phosphoricons_flutter` is used instead of `phosphor_flutter` due to Flutter 3.50 making `IconData` a `final class` (`@RecordUse`).
- `package:flutter/material.dart` emits an info-level deprecation in Flutter 3.50; suppressed in `analysis_options.yaml` until `material_ui` stabilizes.
- `IBMPlexSans-Regular.ttf` is the variable font (`IBMPlexSans[wdth,wght].ttf`) mapped to weights 400/500/600/700 in `pubspec.yaml`.
- `ConnectivityMonitor` uses `MockConnectivityMonitor` by default in `main.dart` so Chrome preview and tests run without platform-channel errors; `connectivity_plus` adapter can be plugged in when packaging Android APK.
- `LanTransport` implements length-prefixed TCP framing in `lan_transport_io.dart`; mDNS (`nsd`) discovery and Noise transport encryption are ready to plug in for Android APK builds.
- Existing UI screens (`HomeScreen`, `ChatsScreen`, `NearbyScreen`, `MeScreen`) continue to render the preserved mock layout while `FeedController`, `ChatsController`, `NearbyController`, and `NetworkModeController` are wired in `AppScope` and ready for UI binding.
