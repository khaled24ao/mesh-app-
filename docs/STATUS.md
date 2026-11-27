# Mesh — Milestone Status

## Current State
- **Completed**: **M0 (Languages + Settings)** — `flutter analyze` = 0 issues, 12/12 tests passing.
- **Next**: **M1 (Core Domain, Identity & Storage)** — Ed25519/X25519 crypto, signed Envelope, Store (`MemoryStore` + `SqliteStore`), `BlobStore`, DM sealed-box encryption, Composer, and wiring Home/Chats/Me to real `Store`.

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
- [ ] **M1: Core Domain, Identity & Storage** — Next
- [ ] **M2: Network Mode (Hybrid Offline-First)** — Pending
- [ ] **M3: Sync Protocol + Transports + Nearby** — Pending

## Deviations & Notes
- `phosphoricons_flutter` is used instead of `phosphor_flutter` due to Flutter 3.50 making `IconData` a `final class` (`@RecordUse`).
- `package:flutter/material.dart` emits an info-level deprecation in Flutter 3.50; suppressed in `analysis_options.yaml` until `material_ui` stabilizes.
- `IBMPlexSans-Regular.ttf` is the variable font (`IBMPlexSans[wdth,wght].ttf`) mapped to weights 400/500/600/700 in `pubspec.yaml`.
