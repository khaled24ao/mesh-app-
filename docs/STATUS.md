# Mesh — Milestone Status

## Current State
- **Completed**: **M0 (Languages + Settings)**, **M1 (Core Domain, Identity & Storage)**, and **M2 (Network Mode — Hybrid Offline-First)**.
- `flutter analyze` = 0 issues, 61 tests passing (12 M0 + 42 M1 + 7 M2).
- **Next**: **M3 (Sync Protocol + Transports + Nearby)** — SyncSession protocol, InMemoryTransport, SimulatedPeerTransport, LanTransport (conditional import), NearbyController.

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
  - Added `lib/net/transport.dart` (`Transport`, `Channel`, `PeerEndpoint`, `TransportKind`).
  - Added `lib/net/relay.dart` (`Relay`, `NullRelay`).
  - Added `lib/net/connectivity_monitor.dart` (`ConnectivityMonitor`, `ConnectivityState`, `MockConnectivityMonitor`).
  - Added `lib/net/network_mode_controller.dart` (`NetworkModeController` managing online permission, metered mobile-data gating, per-session internet prompt state, and local mesh toggle).
  - Exposed `NetworkModeController` in `AppScope` and initialized in `main.dart`.
  - Wired Network Mode selector, Allow mobile data switch, and Share with nearby switch in `SettingsScreen` with EN/AR l10n.
  - Added `test/m2_network_mode_test.dart` (7 tests).
- [ ] **M3: Sync Protocol + Transports + Nearby** — Next

## Deviations & Notes
- `phosphoricons_flutter` is used instead of `phosphor_flutter` due to Flutter 3.50 making `IconData` a `final class` (`@RecordUse`).
- `package:flutter/material.dart` emits an info-level deprecation in Flutter 3.50; suppressed in `analysis_options.yaml` until `material_ui` stabilizes.
- `IBMPlexSans-Regular.ttf` is the variable font (`IBMPlexSans[wdth,wght].ttf`) mapped to weights 400/500/600/700 in `pubspec.yaml`.
- `ConnectivityMonitor` uses `MockConnectivityMonitor` by default in `main.dart` so Chrome preview and tests run without platform-channel errors; `connectivity_plus` adapter can be plugged behind `ConnectivityMonitor` in M3/Android packaging.
- Screens still show mock data from `HomeRepository`/`ChatsRepository`; wiring to real controllers is deferred to M3.
