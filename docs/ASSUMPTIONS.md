# Mesh — Architectural Assumptions

1. **Analyzer `deprecated_member_use` on `package:flutter/material.dart`**: Flutter 3.50.1 marks `package:flutter/material.dart` deprecated in favor of `package:material_ui/material_ui.dart` (not yet standalone on pub). We suppress `deprecated_member_use` in `analysis_options.yaml` so `flutter analyze` reports 0 issues cleanly.
2. **Git repository**: Initialized locally (`git init`) to support per-milestone commits.
3. **Font for Latin & Arabic**: `IBMPlexSans` (400/500/600/700) is bundled in `assets/fonts/` for Latin text; `IBMPlexSansArabic` (400/500/600) for Arabic; `ReemKufi` (700) for Arabic screen titles, `IBMPlexSans` (700) for English screen titles.
4. **Home screen vs Reels**: The existing app launches on `Home` (index 0) with 5 tabs (`Home`, `Reels`, `Chats`, `Nearby`, `Me`). We preserve this existing navigation structure as instructed ("Do NOT redesign the UI and do NOT rewrite what works").
5. **Group Chat & Videos**: Existing `GroupChatScreen` and `VideosScreen` remain accessible in the UI as static/mock screens while `ChatsController` / `ChatsScreen` DM threads and `HomeScreen` / `MeScreen` are wired to the real `Store` in M1.
