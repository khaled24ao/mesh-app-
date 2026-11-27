# Mesh — On-Device Architecture

## Overview
Mesh is an offline-first, local-first social and media mesh app with no central server.
Every device runs the full stack: identity, signed envelope log, content-addressed media
store, replication policy, and pluggable transports.

## Layering & Dependency Rule
- `lib/core/`: Theme tokens, constants, number/digit formatting.
- `lib/l10n/`: Generated localization (`app_en.arb`, `app_ar.arb`).
- `lib/domain/`: Pure Dart only (NO Flutter imports).
  - Ed25519 signing & X25519 encryption (`crypto.dart`).
  - Canonical JSON, SHA-256 IDs, signed `Envelope` & payload types.
  - Clamped timestamps, fork detection, DM sealed-box encryption.
  - `SyncPolicy` & transport-agnostic `SyncSession` protocol.
- `lib/data/`: Persistence implementing `Store` (`MemoryStore`, `SqliteStore`, `BlobStore`, `SettingsStore`).
- `lib/net/`: `Transport`, `Channel`, `InMemoryTransport`, `SimulatedPeerTransport`, `LanTransport` (conditional import, Android-only `dart:io`), `Relay`, `NullRelay`, `NetworkModeController`, `ConnectivityMonitor`.
- `lib/app/`: `ChangeNotifier` controllers (`IdentityController`, `SettingsController`, `FeedController`, `NearbyController`, `ChatsController`) exposed via `AppScope` (`InheritedNotifier`).
- `lib/screens/` & `lib/widgets/`: UI consumes controllers via `AppScope` only.

## Data & Sync Model
1. **Identity**: Ed25519 + X25519 keypairs in `flutter_secure_storage`; `userId` = 20-char Base32(SHA-256(pubKey)).
2. **Envelopes**: `{v, id, author, seq, prev, createdAt, type, payload, sig}` <= 64 KB.
3. **Media**: 256 KB SHA-256 chunks in `BlobStore` (pinned own/saved vs LRU cache).
4. **Sync**: Length-prefixed frames (<= 512 KB): `HELLO`, `AUTH`, `SUMMARY`, `WANT`, `OBJECTS`, `WANT_CHUNKS`, `CHUNK`, `BYE`.

## Security & TODOs
- Envelopes are Ed25519-signed; DMs are X25519 + XChaCha20-Poly1305 sealed boxes.
- **TODO (Next Milestone)**: Noise transport encryption (`LanTransport` currently sends plaintext framing metadata on the local network; payloads remain signed/encrypted).
- **TODO (Next Milestone)**: Foreground service, Wi-Fi Direct / Nearby Connections, real Relay server, identity backup/recovery.
