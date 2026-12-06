// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Arabic (`ar`).
class SAr extends S {
  SAr([String locale = 'ar']) : super(locale);

  @override
  String get appName => 'Mesh';

  @override
  String get navHome => 'الرئيسية';

  @override
  String get navReels => 'ريلز';

  @override
  String get navChats => 'الرسايل';

  @override
  String get navNearby => 'القريبين';

  @override
  String get navMe => 'أنا';

  @override
  String get comingSoon => 'قريبًا';

  @override
  String get comingSoonSub => 'الميزة دي لسه بتتجهز وهتنزل في التحديث الجاي.';

  @override
  String get hostTag => 'هوست';

  @override
  String get searchHint => 'ابحث عن أشخاص، هاشتاج، منشورات...';

  @override
  String get homeTitle => 'الرئيسية';

  @override
  String syncDefault(int count, String time) {
    return 'متزامن مع $count قريبين · من $time';
  }

  @override
  String syncNow(int count) {
    return 'متزامن مع $count قريبين · الآن';
  }

  @override
  String get yourStory => 'قصتك';

  @override
  String get replyHint => 'ابعت رد';

  @override
  String get commentsSheetTitle => 'التعليقات';

  @override
  String get commentsSheetSub => 'مفيش تعليقات جديدة دلوقتي — ده عرض مبدئي.';

  @override
  String viewComments(int count) {
    return 'عرض $count تعليق';
  }

  @override
  String likesCount(int count) {
    return '$count إعجاب';
  }

  @override
  String nearbySource(int count) {
    return 'عند $count قريبين منك';
  }

  @override
  String get follow => 'متابعة';

  @override
  String get following => 'متابَع';

  @override
  String get save => 'حفظ';

  @override
  String get saved => 'اتحفظ';

  @override
  String get videosTitle => 'فيديوهات';

  @override
  String get downloaded => 'محمّل';

  @override
  String get chatsTitle => 'الرسايل';

  @override
  String get voiceRoom => 'غرفة صوتية';

  @override
  String voiceRoomCount(int count) {
    return '$count جوّه';
  }

  @override
  String get groupChatTitle => 'جروب العمارة';

  @override
  String groupChatSub(int members, int nearby) {
    return '$members عضو · $nearby قريبين دلوقتي';
  }

  @override
  String get today => 'النهاردة';

  @override
  String get typeMessage => 'اكتب رسالة';

  @override
  String get replyTo => 'رد على';

  @override
  String get systemConnectedHost => 'اتوصّل بهوست العمارة';

  @override
  String get nearbyTitle => 'القريبين';

  @override
  String nearbySubtitle(int devices, int hosts) {
    return '$devices أجهزة في المدى · $hosts هوست';
  }

  @override
  String filterAll(int count) {
    return 'الكل $count';
  }

  @override
  String filterHosts(int count) {
    return 'هوست $count';
  }

  @override
  String filterSharing(int count) {
    return 'بيشاركوا $count';
  }

  @override
  String lastSyncFooter(String time) {
    return 'آخر مزامنة: من $time';
  }

  @override
  String get meTitle => 'أنا';

  @override
  String get editProfile => 'تعديل الملف';

  @override
  String get networkSection => 'الشبكة';

  @override
  String get shareVideosTitle => 'شارك فيديوهاتي مع القريبين';

  @override
  String get runBackgroundTitle => 'اشتغل في الخلفية';

  @override
  String get hostModeTitle => 'وضع الهوست';

  @override
  String get hostModeSub => 'سيب الموبايل على الشاحن وهو هيخدم المنطقة';

  @override
  String get statDevices => 'أجهزة';

  @override
  String get statSharedToday => 'اتشاركت النهاردة';

  @override
  String get statBattery => 'البطارية';

  @override
  String storageSummary(String used, int total) {
    return '$used من ${total}GB';
  }

  @override
  String get clearDownloaded => 'امسح اللي حمّلته من غيري';

  @override
  String get clearDownloadedDone => 'تم مسح الملفات المحمّلة من غيرك';

  @override
  String get myUploadsTitle => 'فيديوهاتي';

  @override
  String courierFrom(String city) {
    return 'وصل من $city بالقطر';
  }

  @override
  String relativeMinutes(int count) {
    return 'من $count دقايق';
  }

  @override
  String relativeHours(int count) {
    return 'من $count ساعات';
  }

  @override
  String relativeDays(int count) {
    return 'من $count يوم';
  }

  @override
  String get relativeNow => 'دلوقتي';

  @override
  String get relativeYesterday => 'امبارح';

  @override
  String get settingsTitle => 'الإعدادات';

  @override
  String get settingsLanguage => 'اللغة';

  @override
  String get settingsLanguageSub => 'لغة التطبيق';

  @override
  String get settingsDigits => 'الأرقام';

  @override
  String get settingsDigitsSub => 'شكل الأرقام';

  @override
  String get settingsTextSize => 'حجم الخط';

  @override
  String get settingsTextSizeSub => 'ظبط حجم القراية';

  @override
  String get settingsAppearance => 'المظهر';

  @override
  String get settingsNotifications => 'الإشعارات';

  @override
  String get settingsPrivacy => 'الخصوصية';

  @override
  String get settingsStorage => 'التخزين';

  @override
  String get settingsAbout => 'عن التطبيق';

  @override
  String get settingsDeleteAll => 'امسح كل البيانات';

  @override
  String get settingsDeleteAllConfirm =>
      'ده هيمسح كل بياناتك على الموبايل ده. متأكد؟';

  @override
  String get settingsDeleteAllConfirmBtn => 'امسح كل حاجة';

  @override
  String get settingsCancel => 'إلغاء';

  @override
  String get languageSystem => 'النظام';

  @override
  String get languageArabic => 'العربية';

  @override
  String get languageEnglish => 'English';

  @override
  String get digitsWestern => '0-9';

  @override
  String get digitsArabicIndic => '٠-٩';

  @override
  String get digitsFollowLang => 'حسب اللغة';

  @override
  String get textSizeSmall => 'صغير';

  @override
  String get textSizeMedium => 'متوسط';

  @override
  String get textSizeLarge => 'كبير';

  @override
  String get textSizeXLarge => 'كبير جدًا';

  @override
  String get categoryAll => 'الكل';

  @override
  String get categoryShortFilms => 'أفلام قصيرة';

  @override
  String get categorySports => 'كورة';

  @override
  String get categoryEducation => 'تعليم';

  @override
  String get categoryKitchen => 'مطبخ';

  @override
  String get comingSoonTag => 'قريبًا';

  @override
  String get networkModeTitle => 'وضع الشبكة';

  @override
  String get networkModeOfflineOnly => 'أوفلاين بس';

  @override
  String get networkModeAsk => 'اسألني لما يكون في نت';

  @override
  String get networkModeAuto => 'استخدم النت تلقائيًا';

  @override
  String get allowMobileDataTitle => 'السماح ببيانات الموبايل للوضع الأونلاين';

  @override
  String get shareWithNearbyTitle => 'شارك محتوايا مع القريبين';

  @override
  String get composerTitle => 'منشور جديد';

  @override
  String get composerHint => 'إيه اللي بيحصل في منطقتك دلوقتي؟';

  @override
  String get composerPost => 'نشر';

  @override
  String get composerPhoto => 'صورة';

  @override
  String get composerVideo => 'فيديو';

  @override
  String get dmDelivered => 'وصلت';

  @override
  String get dmPending => 'في انتظار التوصيل';

  @override
  String get syncingNow => 'بيزامن...';

  @override
  String syncedJustNow(String peer) {
    return 'اتزامن مع $peer';
  }

  @override
  String get voiceRoomSubtitle => 'صوت مباشر على الشبكة · 24 kbps';

  @override
  String get voiceRoomEmpty => 'مستنيين الجيران يدخلوا...';

  @override
  String get voiceMute => 'كتم';

  @override
  String get voiceUnmute => 'فتح المايك';

  @override
  String get voiceSpeaker => 'السماعة';

  @override
  String get voiceLeave => 'خروج';

  @override
  String get onlinePromptTitle => 'الإنترنت متاح دلوقتي';

  @override
  String get onlinePromptBody =>
      'تحب تفضل أوفلاين على الشبكة المحلية ولا تزامن أونلاين؟';

  @override
  String get stayOffline => 'خليك أوفلاين';

  @override
  String get goOnline => 'زامن أونلاين';

  @override
  String get fastHotspot => 'هوتسبوت 5 GHz';

  @override
  String get fastHotspotActive => 'الهوتسبوت شغال';

  @override
  String get backgroundMesh => 'شغال في الخلفية';

  @override
  String mediaAttached(String size) {
    return 'تم إرفاق ملف ($size)';
  }

  @override
  String get commentsTitle => 'التعليقات';

  @override
  String get commentsEmpty => 'مفيش تعليقات لسه، ابدأ أول تعليق!';

  @override
  String get commentHint => 'اكتب تعليق...';

  @override
  String get profileBio => 'النبذة';

  @override
  String get profileBioHint => 'اكتب نبذة عنك';

  @override
  String get profileDisplayName => 'الاسم';

  @override
  String get profileHandle => 'اسم المستخدم';

  @override
  String get profileSave => 'حفظ';

  @override
  String get profileSaved => 'تم تحديث الملف';

  @override
  String get followersLabel => 'المتابِعون';

  @override
  String get followingLabel => 'يتابع';

  @override
  String get postsLabel => 'المنشورات';

  @override
  String get savedTab => 'المحفوظات';

  @override
  String get savedEmpty => 'مفيش منشورات محفوظة لسه';

  @override
  String get activityTitle => 'النشاطات';

  @override
  String get activityEmpty => 'مفيش نشاطات لسه';

  @override
  String get activityLiked => 'أعجب بمنشورك';

  @override
  String activityCommented(String text) {
    return 'علّق: $text';
  }

  @override
  String get activityFollowed => 'بدأ يتابعك';

  @override
  String get searchPeople => 'أشخاص';

  @override
  String get searchPosts => 'منشورات';

  @override
  String get searchEmpty => 'مفيش نتائج';

  @override
  String get deletePost => 'حذف المنشور';

  @override
  String get muteUser => 'كتم';

  @override
  String get unmuteUser => 'إلغاء الكتم';

  @override
  String get blockUser => 'حظر';

  @override
  String get unblockUser => 'إلغاء الحظر';

  @override
  String get messageUser => 'مراسلة';

  @override
  String get newChatTitle => 'محادثة جديدة';

  @override
  String get searchChatsHint => 'ابحث في المحادثات...';

  @override
  String get voiceCallTitle => 'مكالمة صوتية';

  @override
  String get callRinging => 'بيرن...';

  @override
  String get callConnected => 'متصل';

  @override
  String get callEnded => 'المكالمة خلصت';

  @override
  String get callHangup => 'إنهاء';

  @override
  String get voiceNoteSent => 'رسالة صوتية';

  @override
  String get recordingVoice => 'بيسجل... اضغط المايك للإرسال';

  @override
  String get photoMessage => 'صورة';

  @override
  String get noPeersForChat => 'مفيش حد قريب اتزامن معاك لسه';

  @override
  String get notifyDmsTitle => 'الرسائل الخاصة';

  @override
  String get notifyNearbyTitle => 'الأجهزة القريبة';

  @override
  String get appLockTitle => 'قفل التطبيق برقم سري';

  @override
  String get appLockSetPin => 'تعيين رقم سري من 4 أرقام';

  @override
  String get appLockRemovePin => 'إلغاء القفل';

  @override
  String get appLockEnterPin => 'اكتب الرقم السري لفتح Mesh';

  @override
  String get appLockWrongPin => 'الرقم السري غلط';

  @override
  String get blockedUsersTitle => 'الحسابات المحظورة';

  @override
  String get noBlockedUsers => 'مفيش حسابات محظورة';

  @override
  String get backupIdentityTitle => 'نسخ واسترجاع الهوية';

  @override
  String get backupCopyHint => 'نسخ مفتاح الاسترجاع';

  @override
  String get backupCopied => 'تم نسخ مفتاح الاسترجاع';

  @override
  String get restoreIdentityHint => 'الصق مفتاح الاسترجاع هنا';

  @override
  String get restoreAction => 'استرجاع';

  @override
  String get restoreSuccess => 'تم استرجاع الهوية';

  @override
  String get restoreFailed => 'مفتاح الاسترجاع غير صالح';

  @override
  String get cacheLimitTitle => 'الحد الأقصى للكاش';

  @override
  String get clearCacheAction => 'مسح الملفات المؤقتة';

  @override
  String get relayUrlTitle => 'رابط خادم الترحيل (اختياري)';

  @override
  String get relayUrlHint => 'https://relay.example.com';

  @override
  String get onboardingTitle => 'أهلاً بك في Mesh';

  @override
  String get onboardingSubtitle =>
      'جهّز حسابك المحلي عشان تتواصل مع الناس القريبة منك.';

  @override
  String get onboardingStart => 'ابدأ الآن';
}
