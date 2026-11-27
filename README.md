# Mesh — مش هتفرق لو النت وقع

تطبيق اجتماعي شبكي (mesh) بيشتغل أوفلاين بين الأجهزة القريبة عبر WiFi Direct / Bluetooth (واجهة UI فقط حاليًا بداتا تجريبية).

## التشغيل والمعاينة

```bash
flutter pub get
flutter run -d chrome
```

**حجم النافذة الموصى به:** `390x844` (محاكاة شاشة موبايل).

> [!NOTE]
> التطبيق ده UI فقط بداتا mock. مفيش شبكة حقيقية أو P2P أو تشغيل فيديو حقيقي دلوقتي.

## البنية

```text
lib/
  main.dart                 # Entry point (RTL, portrait lock, edge-to-edge, ar-EG)
  core/
    constants.dart          # kAppName, grid/spacing/nav constants
    theme.dart              # AppColors, AppSpacing, AppRadii, AppText, buildAppTheme()
    strings.dart            # All UI strings (Egyptian-colloquial Arabic)
  data/
    models.dart             # StoryItem, Post, ReelItem, VideoItem, ChatThread, etc.
    mock_data.dart          # Static repositories returning mock data
  widgets/
    app_bottom_nav.dart     # 5-tab bottom navigation (overlay mode on Reels)
    avatar.dart             # Circle avatar with ring states and online dot
    media_thumb.dart        # UGC-style video/photo placeholder (CustomPainter)
    common_widgets.dart     # ScreenTitle, PillChip, HostTag, SignalBars, SectionRow, etc.
  screens/
    home/
      home_screen.dart      # Feed with stories, posts, pull-to-refresh
      story_viewer.dart     # Full-screen stories with segmented progress bars
      post_card.dart        # Photo/carousel/text/video post cards
    reels/
      reels_screen.dart     # Vertical PageView of full-bleed reels
    videos/
      videos_screen.dart    # Pushed route with chip filters and download states
    chats/
      chats_screen.dart     # Around-you strip + chat threads
    group_chat/
      group_chat_screen.dart# Group chat with swipe-to-reply, voice waveform, video card
    nearby/
      nearby_screen.dart    # Radar diagram (CustomPainter) + device list
    me/
      me_screen.dart        # Profile, network toggles, storage bar, upload grid
  shell/
    app_shell.dart          # PageView navigation shell with keep-alive
test/
  smoke_test.dart           # Widget smoke tests
.github/workflows/
  build-apk.yml             # GitHub Actions: build release APK on push to main
```

## استبدال الداتا التجريبية

1. **الصور والفيديوهات:** `MediaThumb` بيقبل `assetPath` اختياري. تقدر تضيف الصور في `assets/` وتمرر المسار في `MediaThumb` بدون تعديل الشاشات.
2. **الداتا:** كل شاشة بتسحب من repository في `lib/data/mock_data.dart`. استبدل الـ methods دي بـ P2P/API calls لما الـ backend يجهز.
3. **النصوص:** كل الـ strings متجمعة في `lib/core/strings.dart` و`mock_data.dart`.

## افتراضات وقرارات

| الموضوع | القرار |
|---|---|
| اسم التطبيق | `"Mesh"` كـ placeholder في `kAppName` (`lib/core/constants.dart`) ومستخدم في `AndroidManifest.xml` |
| الخطوط | `ReemKufi` (ملف variable weight بوزن 700 لعناوين الشاشات) و `IBMPlexSansArabic` (400/500/600) مرفقة أوفلاين في `assets/fonts/` |
| الأيقونات | `phosphoricons_flutter` (نفس أيقونات Phosphor بالضبط — استبدلنا `phosphor_flutter` لأنه بيورّث `IconData` اللي بقت `final class` في Flutter 3.50 / Dart 3.14) |
| الألوان | لون Accent واحد فقط: `#19C9B0` (Faience Turquoise) على خلفية `#0C0D0C` |
| التنقل | يبدأ التطبيق على tab `الرئيسية` (index 0) مع إمكانية السحب الأفقي بين الـ 5 tabs؛ شاشة `فيديوهات` و`جروب العمارة` pushed routes بدون bottom nav |
| الأداء | `const` constructors، `ListView.builder`، `RepaintBoundary`، `CustomPainter` بدون `BackdropFilter` أو blur |

## خطوات مستقبلية

- تحديد الاسم النهائي للتطبيق بدل `"Mesh"` في `kAppName`
- ربط مشغل فيديو حقيقي
- بناء طبقة P2P (WiFi Direct / Bluetooth / mDNS) وربطها مكان `mock_data.dart`
- ربط تسجيل الدخول بـ Google أونلاين والدخول بالـ IP أوفلاين
- إضافة مفتاح توقيع Release حقيقي لـ Android عند النشر

## بناء APK

البناء المحلي غير مطلوب؛ الـ workflow في `.github/workflows/build-apk.yml` بيبني `app-release.apk` على GitHub Actions مع كل push على `main` وبيرفعه كـ artifact.
