// ignore_for_file: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mesh_app/app/settings_controller.dart';
import 'package:mesh_app/main.dart';
import 'package:mesh_app/screens/chats/chats_screen.dart';
import 'package:mesh_app/screens/group_chat/group_chat_screen.dart';
import 'package:mesh_app/screens/home/home_screen.dart';
import 'package:mesh_app/screens/home/story_viewer.dart';
import 'package:mesh_app/screens/me/me_screen.dart';
import 'package:mesh_app/screens/nearby/nearby_screen.dart';
import 'package:mesh_app/screens/reels/reels_screen.dart';
import 'package:mesh_app/screens/videos/videos_screen.dart';
import 'package:mesh_app/widgets/app_bottom_nav.dart';

MeshApp _arabicApp() => MeshApp(settings: SettingsController()..setLocale('ar'));

void main() {
  testWidgets('App launches on Home screen', (WidgetTester tester) async {
    await tester.pumpWidget(_arabicApp());
    await tester.pumpAndSettle();

    expect(find.byType(HomeScreen), findsOneWidget);
  });

  testWidgets('Bottom nav has 5 tabs and unread badge', (WidgetTester tester) async {
    await tester.pumpWidget(_arabicApp());
    await tester.pumpAndSettle();

    final nav = find.byType(AppBottomNav);
    expect(nav, findsOneWidget);
    expect(find.descendant(of: nav, matching: find.text('الرئيسية')), findsOneWidget);
    expect(find.descendant(of: nav, matching: find.text('ريلز')), findsOneWidget);
    expect(find.descendant(of: nav, matching: find.text('الرسايل')), findsOneWidget);
    expect(find.descendant(of: nav, matching: find.text('القريبين')), findsOneWidget);
    expect(find.descendant(of: nav, matching: find.text('أنا')), findsOneWidget);
    expect(find.descendant(of: nav, matching: find.text('3')), findsOneWidget);
  });

  testWidgets('Tabs switch cleanly across all 5 screens', (WidgetTester tester) async {
    await tester.pumpWidget(_arabicApp());
    await tester.pumpAndSettle();

    final nav = find.byType(AppBottomNav);

    // Reels (has repeating progress animation, so pump with duration instead of pumpAndSettle)
    await tester.tap(find.descendant(of: nav, matching: find.text('ريلز')));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.byType(ReelsScreen), findsOneWidget);

    // Chats
    await tester.tap(find.descendant(of: nav, matching: find.text('الرسايل')));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.byType(ChatsScreen), findsOneWidget);

    // Nearby
    await tester.tap(find.descendant(of: nav, matching: find.text('القريبين')));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.byType(NearbyScreen), findsOneWidget);

    // Me
    await tester.tap(find.descendant(of: nav, matching: find.text('أنا')));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.byType(MeScreen), findsOneWidget);
  });

  testWidgets('Home videos button opens VideosScreen', (WidgetTester tester) async {
    await tester.pumpWidget(_arabicApp());
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const Key('home_videos_btn')));
    await tester.pumpAndSettle();

    expect(find.byType(VideosScreen), findsOneWidget);
  });

  testWidgets('Tapping a story opens StoryViewer', (WidgetTester tester) async {
    await tester.pumpWidget(_arabicApp());
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const Key('story_item_1')));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));

    expect(find.byType(StoryViewer), findsOneWidget);
  });

  testWidgets('Tapping group chat opens GroupChatScreen', (WidgetTester tester) async {
    await tester.pumpWidget(_arabicApp());
    await tester.pumpAndSettle();

    final nav = find.byType(AppBottomNav);
    await tester.tap(find.descendant(of: nav, matching: find.text('الرسايل')));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));

    await tester.tap(find.byKey(const Key('chat_row_c1')));
    await tester.pumpAndSettle();

    expect(find.byType(GroupChatScreen), findsOneWidget);
  });
}
