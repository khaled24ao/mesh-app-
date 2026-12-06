import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mesh_app/app/settings_controller.dart';
import 'package:mesh_app/core/formatting.dart';
import 'package:mesh_app/main.dart';
import 'package:mesh_app/screens/chats/chats_screen.dart';
import 'package:mesh_app/screens/home/home_screen.dart';
import 'package:mesh_app/screens/me/me_screen.dart';
import 'package:mesh_app/screens/settings/settings_screen.dart';
import 'package:mesh_app/widgets/app_bottom_nav.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  group('Digit formatting', () {
    test('formatNumber respects Western, ArabicIndic, and FollowLang', () {
      expect(formatNumber(123, digitMode: DigitMode.western), '123');
      expect(formatNumber(123, digitMode: DigitMode.arabicIndic), '١٢٣');
      expect(
        formatNumber(123, digitMode: DigitMode.followLang, languageCode: 'ar'),
        '١٢٣',
      );
      expect(
        formatNumber(123, digitMode: DigitMode.followLang, languageCode: 'en'),
        '123',
      );
    });

    test('formatCount formats K and M suffixes with digit mode', () {
      expect(formatCount(850, digitMode: DigitMode.western), '850');
      expect(formatCount(12400, digitMode: DigitMode.western), '12.4K');
      expect(formatCount(12400, digitMode: DigitMode.arabicIndic), '١٢.٤K');
      expect(formatCount(2500000, digitMode: DigitMode.western), '2.5M');
    });

    test('applyDigits converts digits inside mixed strings', () {
      expect(
        applyDigits('0:42', digitMode: DigitMode.arabicIndic),
        '٠:٤٢',
      );
      expect(
        applyDigits('9:41 م', digitMode: DigitMode.western),
        '9:41 م',
      );
    });
  });

  group('SettingsController persistence', () {
    test('defaults and persists locale, digitMode, and textScale', () async {
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();

      final ctrl = SettingsController(prefs);
      expect(ctrl.locale, isNull);
      expect(ctrl.digitMode, DigitMode.western);
      expect(ctrl.textScaleIndex, 1);
      expect(ctrl.textScaleFactor, 1.0);

      ctrl.setLocale('en');
      ctrl.setDigitMode(DigitMode.arabicIndic);
      ctrl.setTextScale(3);

      // Reload from same SharedPreferences
      final reloaded = SettingsController(prefs);
      expect(reloaded.locale, const Locale('en'));
      expect(reloaded.digitMode, DigitMode.arabicIndic);
      expect(reloaded.textScaleIndex, 3);
      expect(reloaded.textScaleFactor, 1.3);

      await reloaded.clearAllData();
      expect(reloaded.locale, isNull);
      expect(reloaded.digitMode, DigitMode.western);
      expect(reloaded.textScaleIndex, 1);
    });
  });

  group('Localization, directionality & text scaling', () {
    testWidgets('Locale switch rebuilds with correct TextDirection',
        (tester) async {
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();
      final settings = SettingsController(prefs)..setOnboardingDone(true);

      await tester.pumpWidget(MeshApp(settings: settings));
      await tester.pumpAndSettle();

      // Test system locale = ar -> RTL
      settings.setLocale('ar');
      await tester.pumpAndSettle();
      expect(
        Directionality.of(tester.element(find.byType(HomeScreen))),
        TextDirection.rtl,
      );
      expect(find.text('الرئيسية'), findsWidgets);

      // Switch to English -> LTR
      settings.setLocale('en');
      await tester.pumpAndSettle();

      expect(
        Directionality.of(tester.element(find.byType(HomeScreen))),
        TextDirection.ltr,
      );
      expect(find.text('Home'), findsWidgets);
    });

    testWidgets('Home, Chats, Me, Settings render cleanly in EN & AR at 1.3x',
        (tester) async {
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();
      final settings = SettingsController(prefs)..setOnboardingDone(true);
      settings.setTextScale(3); // 1.3x

      for (final lang in ['ar', 'en']) {
        settings.setLocale(lang);
        await tester.pumpWidget(MeshApp(key: ValueKey(lang), settings: settings));
        await tester.pumpAndSettle();
        expect(find.byType(HomeScreen), findsOneWidget);

        // Switch to Chats
        final nav = find.byType(AppBottomNav);
        final chatsLabel = lang == 'ar' ? 'الرسايل' : 'Messages';
        await tester.tap(find.descendant(of: nav, matching: find.text(chatsLabel)));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 300));
        expect(find.byType(ChatsScreen), findsOneWidget);

        // Switch to Me
        final meLabel = lang == 'ar' ? 'أنا' : 'Me';
        await tester.tap(find.descendant(of: nav, matching: find.text(meLabel)));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 300));
        expect(find.byType(MeScreen), findsOneWidget);

        // Open Settings
        await tester.tap(find.byKey(const Key('me_settings_btn')));
        await tester.pumpAndSettle();
        expect(find.byType(SettingsScreen), findsOneWidget);
      }
    });
  });
}
