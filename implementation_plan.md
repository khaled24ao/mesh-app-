# Implementation Plan — Mesh UI

## Folder Structure
- `lib/main.dart`: Entrypoint, RTL `ar-EG`, portrait lock, edge-to-edge status bar
- `lib/core/`: `constants.dart` (`kAppName`), `theme.dart` (colors, type, shapes), `strings.dart`
- `lib/data/`: `models.dart` (Reel, VideoItem, ChatThread, ChatMessage, NearbyDevice, Post, Story), `mock_data.dart` (repositories)
- `lib/widgets/`: `app_bottom_nav.dart`, `avatar.dart`, `media_thumb.dart`, `common_widgets.dart` (`ScreenTitle`, `PillChip`, `SectionRow`, `SignalBars`, `HostTag`, `HairlineDivider`, `CreateBottomSheet`)
- `lib/screens/`:
  - `home/home_screen.dart`, `home/story_viewer.dart`, `home/post_card.dart`
  - `reels/reels_screen.dart`
  - `videos/videos_screen.dart`
  - `chats/chats_screen.dart`
  - `group_chat/group_chat_screen.dart`
  - `nearby/nearby_screen.dart`
  - `me/me_screen.dart`
- `lib/shell/app_shell.dart`: 5-tab `PageView` (Home, Reels, Chats, Nearby, Me) + keep-alive

## Build Order
1. Theme, tokens, constants, and centralized Egyptian-colloquial strings (`lib/core/`)
2. Shared components (`AppBottomNav`, `Avatar`, `MediaThumb`, `ScreenTitle`, `PillChip`, `SectionRow`, `SignalBars`, `HostTag`, `HairlineDivider`)
3. Domain models & repository-style mock data (`lib/data/`)
4. Screens in order: Home (+ StoryViewer), Reels, Videos (pushed), Chats, GroupChat (swipe-to-reply), Nearby (CustomPainter), Me
5. Navigation shell (`AppShell` starting on Home, swipeable tabs, pushed routes)
6. Verification (`smoke_test.dart`, `flutter analyze`, `flutter test`, Chrome 390x844 preview, GitHub Actions APK workflow, `README.md`)
