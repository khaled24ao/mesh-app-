import 'package:flutter/material.dart';

/// Modern Obsidian Dark color tokens inspired by Instagram, Discord & YouTube.
abstract final class AppColors {
  static const Color outerBackdrop = Color(0xFF060709);
  static const Color ink = Color(0xFF0B0D11);
  static const Color surface = Color(0xFF14171F);
  static const Color raised = Color(0xFF1C202B);
  static const Color hairline = Color(0xFF252A36);
  static const Color paper = Color(0xFFF3F4F6);
  static const Color muted = Color(0xFF8E95A5);
  static const Color accent = Color(0xFF19C9B0);
  static const Color accentSoft = Color(0x2419C9B0);
  static const Color online = Color(0xFF23A55A);
  static const Color alert = Color(0xFFF04747);

  /// Subtle Instagram-inspired gradient for unseen story rings.
  static const LinearGradient storyRing = LinearGradient(
    begin: Alignment.topRight,
    end: Alignment.bottomLeft,
    colors: [
      Color(0xFF19C9B0),
      Color(0xFF38BDF8),
      Color(0xFF818CF8),
    ],
  );

  /// Plain black scrim (0% to 75% black) used behind text over video/media.
  static const LinearGradient videoScrim = LinearGradient(
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
    colors: [
      Color(0x00000000),
      Color(0xBF0B0D11),
    ],
  );
}

/// Exact spacing tokens on a 4px grid.
abstract final class AppSpacing {
  static const double xs = 4.0;
  static const double sm = 8.0;
  static const double md = 12.0;
  static const double lg = 16.0;
  static const double xl = 20.0;
  static const double xxl = 24.0;
  static const double xxxl = 32.0;
}

/// Shape radii tokens.
abstract final class AppRadii {
  static const double card = 16.0;
  static const double thumb = 14.0;
  static const double chip = 10.0;
  static const double sheetTop = 24.0;
  static const double bubble = 18.0;
  static const double bubbleTail = 6.0;
  static const double pill = 999.0;
  static const double hostSquare = 5.0;
}

/// Modern Arabic typography tokens using IBM Plex Sans Arabic.
abstract final class AppText {
  static const String displayFamily = 'IBMPlexSansArabic';
  static const String bodyFamily = 'IBMPlexSansArabic';

  static const TextStyle screenTitle = TextStyle(
    fontFamily: displayFamily,
    fontSize: 26,
    fontWeight: FontWeight.w600,
    letterSpacing: -0.3,
    height: 1.3,
    color: AppColors.paper,
  );

  static const TextStyle homeTitle = TextStyle(
    fontFamily: displayFamily,
    fontSize: 24,
    fontWeight: FontWeight.w600,
    letterSpacing: -0.3,
    height: 1.3,
    color: AppColors.paper,
  );

  static const TextStyle featuredTitle = TextStyle(
    fontFamily: bodyFamily,
    fontSize: 17,
    fontWeight: FontWeight.w600,
    height: 1.35,
    color: AppColors.paper,
  );

  static const TextStyle textPostBody = TextStyle(
    fontFamily: bodyFamily,
    fontSize: 16,
    fontWeight: FontWeight.w400,
    height: 1.45,
    color: AppColors.paper,
  );

  static const TextStyle itemTitle = TextStyle(
    fontFamily: bodyFamily,
    fontSize: 16,
    fontWeight: FontWeight.w600,
    height: 1.35,
    color: AppColors.paper,
  );

  static const TextStyle listTitle = TextStyle(
    fontFamily: bodyFamily,
    fontSize: 15,
    fontWeight: FontWeight.w600,
    height: 1.35,
    color: AppColors.paper,
  );

  static const TextStyle compactTitle = TextStyle(
    fontFamily: bodyFamily,
    fontSize: 14,
    fontWeight: FontWeight.w600,
    height: 1.35,
    color: AppColors.paper,
  );

  static const TextStyle body = TextStyle(
    fontFamily: bodyFamily,
    fontSize: 15,
    fontWeight: FontWeight.w400,
    height: 1.4,
    color: AppColors.paper,
  );

  static const TextStyle bodySemiBold = TextStyle(
    fontFamily: bodyFamily,
    fontSize: 14,
    fontWeight: FontWeight.w600,
    height: 1.35,
    color: AppColors.paper,
  );

  static const TextStyle secondary = TextStyle(
    fontFamily: bodyFamily,
    fontSize: 13,
    fontWeight: FontWeight.w400,
    height: 1.35,
    color: AppColors.muted,
  );

  static const TextStyle secondaryPaper = TextStyle(
    fontFamily: bodyFamily,
    fontSize: 14,
    fontWeight: FontWeight.w400,
    height: 1.35,
    color: AppColors.paper,
  );

  static const TextStyle caption = TextStyle(
    fontFamily: bodyFamily,
    fontSize: 12,
    fontWeight: FontWeight.w500,
    height: 1.35,
    color: AppColors.muted,
  );

  static const TextStyle micro = TextStyle(
    fontFamily: bodyFamily,
    fontSize: 12,
    fontWeight: FontWeight.w400,
    height: 1.35,
    color: AppColors.muted,
  );

  static const TextStyle bubbleTime = TextStyle(
    fontFamily: bodyFamily,
    fontSize: 11,
    fontWeight: FontWeight.w400,
    height: 1.3,
    color: AppColors.muted,
  );

  static const TextStyle profileName = TextStyle(
    fontFamily: bodyFamily,
    fontSize: 20,
    fontWeight: FontWeight.w600,
    height: 1.3,
    color: AppColors.paper,
  );
}

/// Central Material 3 ThemeData.
ThemeData buildAppTheme({String languageCode = 'ar'}) {
  final isEn = languageCode == 'en';
  final primaryFont = isEn ? 'IBMPlexSans' : AppText.bodyFamily;
  final fallbackFonts =
      isEn ? const ['IBMPlexSansArabic'] : const ['IBMPlexSans'];

  const colorScheme = ColorScheme.dark(
    brightness: Brightness.dark,
    primary: AppColors.accent,
    onPrimary: AppColors.ink,
    secondary: AppColors.accent,
    onSecondary: AppColors.ink,
    error: AppColors.alert,
    onError: AppColors.paper,
    surface: AppColors.surface,
    onSurface: AppColors.paper,
  );

  return ThemeData(
    useMaterial3: true,
    brightness: Brightness.dark,
    colorScheme: colorScheme,
    scaffoldBackgroundColor: AppColors.ink,
    fontFamily: primaryFont,
    fontFamilyFallback: fallbackFonts,
    dividerColor: AppColors.hairline,
    dividerTheme: const DividerThemeData(
      color: AppColors.hairline,
      thickness: 1,
      space: 1,
    ),
    bottomSheetTheme: const BottomSheetThemeData(
      backgroundColor: AppColors.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(
          top: Radius.circular(AppRadii.sheetTop),
        ),
      ),
    ),
    switchTheme: SwitchThemeData(
      thumbColor: WidgetStateProperty.resolveWith((states) {
        if (states.contains(WidgetState.selected)) {
          return AppColors.ink;
        }
        return AppColors.muted;
      }),
      trackColor: WidgetStateProperty.resolveWith((states) {
        if (states.contains(WidgetState.selected)) {
          return AppColors.accent;
        }
        return AppColors.raised;
      }),
      trackOutlineColor: WidgetStateProperty.resolveWith((states) {
        if (states.contains(WidgetState.selected)) {
          return Colors.transparent;
        }
        return AppColors.hairline;
      }),
    ),
    textTheme: const TextTheme(
      headlineLarge: AppText.screenTitle,
      titleLarge: AppText.itemTitle,
      titleMedium: AppText.listTitle,
      bodyLarge: AppText.body,
      bodyMedium: AppText.secondaryPaper,
      bodySmall: AppText.caption,
      labelMedium: AppText.micro,
    ),
  );
}
