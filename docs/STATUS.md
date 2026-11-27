# Mesh — Milestone Status

## Current State
- **Completed**: **M0 (Languages + Settings)** and **M1 (Core Domain, Identity & Storage)**.
- `flutter analyze` = 0 issues, 54 tests passing (12 M0 + 42 M1).
- **Next**: **M2 (Network Mode — Hybrid Offline-First)** — `NetworkModeController`, `ConnectivityMonitor`, transport interfaces.

## Milestones
- [x] **M0: Languages + Settings** — Done
  - Bundled `IBMPlexSans` (Latin) with `IBMPlexSansArabic` fallback.
  - Added `l10n.yaml` + `lib/l10n/app_en.arb` & `app_ar.arb` via `gen-l10n`.
  - Added `lib/core/formatting.dart` (`formatNumber`, `formatDouble`, `formatCount`, `applyDigits`) for `0-9` / `٠-٩` / Follow language.
  - Added `SettingsController` (persisted via `shared_preferences`) & `AppScope` (`InheritedNotifier`).
  - Replaced hardcoded RTL assumptions with `PositionedDirectional`, `AlignmentDirectional`, `BorderRadiusDirectional`, `BorderDirectional`, and `DirectionalIcon`; mirrored story tap zones.
  - Built `SettingsScreen` pushed from Me gear icon (Language, Digits, Text size 0.9x–1.3x, coming-soon sections, Delete all local data with confirmation).
  - Removed `lib/core/strings.dart`.
  - Added `test/m0_settings_l10n_test.dart` (digit formatting, persistence, locale/direction switching, EN & AR 1.3x text-scale rendering).
- [x] **M1: Core Domain, Identity & Storage** — Done
  - **Domain** (pure Dart, no Flutter imports): `base32.dart`, `canonical_json.dart`, `crypto.dart` (Ed25519/X25519/SHA-256/sealDm/openDm), `envelope.dart` (Envelope, ForkDetector, clampTimestamp).
  - **Data**: `store.dart` (Store interface, BlobManifest, PutEnvelopeResult), `blob_store.dart` (BlobChunker: 256KB SHA-256 chunks), `memory_store.dart` (full in-memory Store for tests/web), `sqlite_store.dart` (SQLite Store for mobile), `store_factory.dart` (conditional import platform factory).
  - **Controllers**: `identity_controller.dart` (Ed25519+X25519 keygen, flutter_secure_storage, publish/sign envelopes), `feed_controller.dart` (merges signed envelope posts with mock data, createPost with optional blob, toggleLike, clearDownloadedCache), `chats_controller.dart` (sealed-box DM encryption, dual box for sender+recipient, decryptDm).
  - **AppScope** updated to expose `Store`, `IdentityController`, `FeedController`, `ChatsController`.
  - **main.dart** initializes Store → Identity → Feed → Chats before `runApp`.
  - **Post model** updated with `blobHash` field.
  - Added `test/m1_domain_store_test.dart` with 42 tests covering: Base32, canonical JSON, identity key generation, sign/verify, DM seal/open, Envelope create/verify/tamper/oversize, ForkDetector, MemoryStore envelopes (put/get/duplicate/seq/heads/filter/fork/watch/clear/missing), MemoryStore blobs (round-trip/chunking/pinned-unpinned/totalBytes), SHA-256.
- [ ] **M2: Network Mode (Hybrid Offline-First)** — Next
- [ ] **M3: Sync Protocol + Transports + Nearby** — Pending

## Deviations & Notes
- `phosphoricons_flutter` is used instead of `phosphor_flutter` due to Flutter 3.50 making `IconData` a `final class` (`@RecordUse`).
- `package:flutter/material.dart` emits an info-level deprecation in Flutter 3.50; suppressed in `analysis_options.yaml` until `material_ui` stabilizes.
- `IBMPlexSans-Regular.ttf` is the variable font (`IBMPlexSans[wdth,wght].ttf`) mapped to weights 400/500/600/700 in `pubspec.yaml`.
- Screens still show mock data from `HomeRepository`/`ChatsRepository`; wiring to real controllers is deferred to after M2.
- Composer UI (bottom sheet for creating posts) is deferred to M2/M3.
