import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:intl/intl.dart' as intl;

import 'app_localizations_ar.dart';
import 'app_localizations_en.dart';

// ignore_for_file: type=lint

/// Callers can lookup localized strings with an instance of S
/// returned by `S.of(context)`.
///
/// Applications need to include `S.delegate()` in their app's
/// `localizationDelegates` list, and the locales they support in the app's
/// `supportedLocales` list. For example:
///
/// ```dart
/// import 'l10n/app_localizations.dart';
///
/// return MaterialApp(
///   localizationsDelegates: S.localizationsDelegates,
///   supportedLocales: S.supportedLocales,
///   home: MyApplicationHome(),
/// );
/// ```
///
/// ## Update pubspec.yaml
///
/// Please make sure to update your pubspec.yaml to include the following
/// packages:
///
/// ```yaml
/// dependencies:
///   # Internationalization support.
///   flutter_localizations:
///     sdk: flutter
///   intl: any # Use the pinned version from flutter_localizations
///
///   # Rest of dependencies
/// ```
///
/// ## iOS Applications
///
/// iOS applications define key application metadata, including supported
/// locales, in an Info.plist file that is built into the application bundle.
/// To configure the locales supported by your app, you’ll need to edit this
/// file.
///
/// First, open your project’s ios/Runner.xcworkspace Xcode workspace file.
/// Then, in the Project Navigator, open the Info.plist file under the Runner
/// project’s Runner folder.
///
/// Next, select the Information Property List item, select Add Item from the
/// Editor menu, then select Localizations from the pop-up menu.
///
/// Select and expand the newly-created Localizations item then, for each
/// locale your application supports, add a new item and select the locale
/// you wish to add from the pop-up menu in the Value field. This list should
/// be consistent with the languages listed in the S.supportedLocales
/// property.
abstract class S {
  S(String locale)
    : localeName = intl.Intl.canonicalizedLocale(locale.toString());

  final String localeName;

  static S of(BuildContext context) {
    return Localizations.of<S>(context, S)!;
  }

  static const LocalizationsDelegate<S> delegate = _SDelegate();

  /// A list of this localizations delegate along with the default localizations
  /// delegates.
  ///
  /// Returns a list of localizations delegates containing this delegate along with
  /// GlobalMaterialLocalizations.delegate, GlobalCupertinoLocalizations.delegate,
  /// and GlobalWidgetsLocalizations.delegate.
  ///
  /// Additional delegates can be added by appending to this list in
  /// MaterialApp. This list does not have to be used at all if a custom list
  /// of delegates is preferred or required.
  static const List<LocalizationsDelegate<dynamic>> localizationsDelegates =
      <LocalizationsDelegate<dynamic>>[
        delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
      ];

  /// A list of this localizations delegate's supported locales.
  static const List<Locale> supportedLocales = <Locale>[
    Locale('ar'),
    Locale('en'),
  ];

  /// No description provided for @appName.
  ///
  /// In en, this message translates to:
  /// **'Mesh'**
  String get appName;

  /// No description provided for @navHome.
  ///
  /// In en, this message translates to:
  /// **'Home'**
  String get navHome;

  /// No description provided for @navReels.
  ///
  /// In en, this message translates to:
  /// **'Reels'**
  String get navReels;

  /// No description provided for @navChats.
  ///
  /// In en, this message translates to:
  /// **'Messages'**
  String get navChats;

  /// No description provided for @navNearby.
  ///
  /// In en, this message translates to:
  /// **'Nearby'**
  String get navNearby;

  /// No description provided for @navMe.
  ///
  /// In en, this message translates to:
  /// **'Me'**
  String get navMe;

  /// No description provided for @comingSoon.
  ///
  /// In en, this message translates to:
  /// **'Coming Soon'**
  String get comingSoon;

  /// No description provided for @comingSoonSub.
  ///
  /// In en, this message translates to:
  /// **'This feature is still being prepared and will be available in the next update.'**
  String get comingSoonSub;

  /// No description provided for @hostTag.
  ///
  /// In en, this message translates to:
  /// **'Host'**
  String get hostTag;

  /// No description provided for @searchHint.
  ///
  /// In en, this message translates to:
  /// **'Search people, #tags, posts...'**
  String get searchHint;

  /// No description provided for @homeTitle.
  ///
  /// In en, this message translates to:
  /// **'Home'**
  String get homeTitle;

  /// No description provided for @syncDefault.
  ///
  /// In en, this message translates to:
  /// **'Synced with {count} nearby · {time} ago'**
  String syncDefault(int count, String time);

  /// No description provided for @syncNow.
  ///
  /// In en, this message translates to:
  /// **'Synced with {count} nearby · now'**
  String syncNow(int count);

  /// No description provided for @yourStory.
  ///
  /// In en, this message translates to:
  /// **'Your story'**
  String get yourStory;

  /// No description provided for @replyHint.
  ///
  /// In en, this message translates to:
  /// **'Send a reply'**
  String get replyHint;

  /// No description provided for @commentsSheetTitle.
  ///
  /// In en, this message translates to:
  /// **'Comments'**
  String get commentsSheetTitle;

  /// No description provided for @commentsSheetSub.
  ///
  /// In en, this message translates to:
  /// **'No new comments right now — this is a preview.'**
  String get commentsSheetSub;

  /// No description provided for @viewComments.
  ///
  /// In en, this message translates to:
  /// **'View {count} comments'**
  String viewComments(int count);

  /// No description provided for @likesCount.
  ///
  /// In en, this message translates to:
  /// **'{count} likes'**
  String likesCount(int count);

  /// No description provided for @nearbySource.
  ///
  /// In en, this message translates to:
  /// **'At {count} nearby'**
  String nearbySource(int count);

  /// No description provided for @follow.
  ///
  /// In en, this message translates to:
  /// **'Follow'**
  String get follow;

  /// No description provided for @following.
  ///
  /// In en, this message translates to:
  /// **'Following'**
  String get following;

  /// No description provided for @save.
  ///
  /// In en, this message translates to:
  /// **'Save'**
  String get save;

  /// No description provided for @saved.
  ///
  /// In en, this message translates to:
  /// **'Saved'**
  String get saved;

  /// No description provided for @videosTitle.
  ///
  /// In en, this message translates to:
  /// **'Videos'**
  String get videosTitle;

  /// No description provided for @downloaded.
  ///
  /// In en, this message translates to:
  /// **'Downloaded'**
  String get downloaded;

  /// No description provided for @chatsTitle.
  ///
  /// In en, this message translates to:
  /// **'Messages'**
  String get chatsTitle;

  /// No description provided for @voiceRoom.
  ///
  /// In en, this message translates to:
  /// **'Voice Room'**
  String get voiceRoom;

  /// No description provided for @voiceRoomCount.
  ///
  /// In en, this message translates to:
  /// **'{count} inside'**
  String voiceRoomCount(int count);

  /// No description provided for @groupChatTitle.
  ///
  /// In en, this message translates to:
  /// **'Building Group'**
  String get groupChatTitle;

  /// No description provided for @groupChatSub.
  ///
  /// In en, this message translates to:
  /// **'{members} members · {nearby} nearby now'**
  String groupChatSub(int members, int nearby);

  /// No description provided for @today.
  ///
  /// In en, this message translates to:
  /// **'Today'**
  String get today;

  /// No description provided for @typeMessage.
  ///
  /// In en, this message translates to:
  /// **'Type a message'**
  String get typeMessage;

  /// No description provided for @replyTo.
  ///
  /// In en, this message translates to:
  /// **'Reply to'**
  String get replyTo;

  /// No description provided for @systemConnectedHost.
  ///
  /// In en, this message translates to:
  /// **'Connected to building host'**
  String get systemConnectedHost;

  /// No description provided for @nearbyTitle.
  ///
  /// In en, this message translates to:
  /// **'Nearby'**
  String get nearbyTitle;

  /// No description provided for @nearbySubtitle.
  ///
  /// In en, this message translates to:
  /// **'{devices} devices in range · {hosts} hosts'**
  String nearbySubtitle(int devices, int hosts);

  /// No description provided for @filterAll.
  ///
  /// In en, this message translates to:
  /// **'All {count}'**
  String filterAll(int count);

  /// No description provided for @filterHosts.
  ///
  /// In en, this message translates to:
  /// **'Hosts {count}'**
  String filterHosts(int count);

  /// No description provided for @filterSharing.
  ///
  /// In en, this message translates to:
  /// **'Sharing {count}'**
  String filterSharing(int count);

  /// No description provided for @lastSyncFooter.
  ///
  /// In en, this message translates to:
  /// **'Last sync: {time} ago'**
  String lastSyncFooter(String time);

  /// No description provided for @meTitle.
  ///
  /// In en, this message translates to:
  /// **'Me'**
  String get meTitle;

  /// No description provided for @editProfile.
  ///
  /// In en, this message translates to:
  /// **'Edit profile'**
  String get editProfile;

  /// No description provided for @networkSection.
  ///
  /// In en, this message translates to:
  /// **'Network'**
  String get networkSection;

  /// No description provided for @shareVideosTitle.
  ///
  /// In en, this message translates to:
  /// **'Share my videos with nearby'**
  String get shareVideosTitle;

  /// No description provided for @runBackgroundTitle.
  ///
  /// In en, this message translates to:
  /// **'Run in background'**
  String get runBackgroundTitle;

  /// No description provided for @hostModeTitle.
  ///
  /// In en, this message translates to:
  /// **'Host mode'**
  String get hostModeTitle;

  /// No description provided for @hostModeSub.
  ///
  /// In en, this message translates to:
  /// **'Leave the phone on the charger and it will serve the area'**
  String get hostModeSub;

  /// No description provided for @statDevices.
  ///
  /// In en, this message translates to:
  /// **'Devices'**
  String get statDevices;

  /// No description provided for @statSharedToday.
  ///
  /// In en, this message translates to:
  /// **'Shared today'**
  String get statSharedToday;

  /// No description provided for @statBattery.
  ///
  /// In en, this message translates to:
  /// **'Battery'**
  String get statBattery;

  /// No description provided for @storageSummary.
  ///
  /// In en, this message translates to:
  /// **'{used} of {total}GB'**
  String storageSummary(String used, int total);

  /// No description provided for @clearDownloaded.
  ///
  /// In en, this message translates to:
  /// **'Clear downloaded from others'**
  String get clearDownloaded;

  /// No description provided for @clearDownloadedDone.
  ///
  /// In en, this message translates to:
  /// **'Downloaded files from others have been cleared'**
  String get clearDownloadedDone;

  /// No description provided for @myUploadsTitle.
  ///
  /// In en, this message translates to:
  /// **'My videos'**
  String get myUploadsTitle;

  /// No description provided for @courierFrom.
  ///
  /// In en, this message translates to:
  /// **'Arrived from {city} by train'**
  String courierFrom(String city);

  /// No description provided for @relativeMinutes.
  ///
  /// In en, this message translates to:
  /// **'{count}m ago'**
  String relativeMinutes(int count);

  /// No description provided for @relativeHours.
  ///
  /// In en, this message translates to:
  /// **'{count}h ago'**
  String relativeHours(int count);

  /// No description provided for @relativeDays.
  ///
  /// In en, this message translates to:
  /// **'{count}d ago'**
  String relativeDays(int count);

  /// No description provided for @relativeNow.
  ///
  /// In en, this message translates to:
  /// **'now'**
  String get relativeNow;

  /// No description provided for @relativeYesterday.
  ///
  /// In en, this message translates to:
  /// **'Yesterday'**
  String get relativeYesterday;

  /// No description provided for @settingsTitle.
  ///
  /// In en, this message translates to:
  /// **'Settings'**
  String get settingsTitle;

  /// No description provided for @settingsLanguage.
  ///
  /// In en, this message translates to:
  /// **'Language'**
  String get settingsLanguage;

  /// No description provided for @settingsLanguageSub.
  ///
  /// In en, this message translates to:
  /// **'App language'**
  String get settingsLanguageSub;

  /// No description provided for @settingsDigits.
  ///
  /// In en, this message translates to:
  /// **'Digits'**
  String get settingsDigits;

  /// No description provided for @settingsDigitsSub.
  ///
  /// In en, this message translates to:
  /// **'Number format'**
  String get settingsDigitsSub;

  /// No description provided for @settingsTextSize.
  ///
  /// In en, this message translates to:
  /// **'Text size'**
  String get settingsTextSize;

  /// No description provided for @settingsTextSizeSub.
  ///
  /// In en, this message translates to:
  /// **'Adjust reading size'**
  String get settingsTextSizeSub;

  /// No description provided for @settingsAppearance.
  ///
  /// In en, this message translates to:
  /// **'Appearance'**
  String get settingsAppearance;

  /// No description provided for @settingsNotifications.
  ///
  /// In en, this message translates to:
  /// **'Notifications'**
  String get settingsNotifications;

  /// No description provided for @settingsPrivacy.
  ///
  /// In en, this message translates to:
  /// **'Privacy'**
  String get settingsPrivacy;

  /// No description provided for @settingsStorage.
  ///
  /// In en, this message translates to:
  /// **'Storage'**
  String get settingsStorage;

  /// No description provided for @settingsAbout.
  ///
  /// In en, this message translates to:
  /// **'About'**
  String get settingsAbout;

  /// No description provided for @settingsDeleteAll.
  ///
  /// In en, this message translates to:
  /// **'Delete all local data'**
  String get settingsDeleteAll;

  /// No description provided for @settingsDeleteAllConfirm.
  ///
  /// In en, this message translates to:
  /// **'This will delete all your data on this device. Are you sure?'**
  String get settingsDeleteAllConfirm;

  /// No description provided for @settingsDeleteAllConfirmBtn.
  ///
  /// In en, this message translates to:
  /// **'Delete everything'**
  String get settingsDeleteAllConfirmBtn;

  /// No description provided for @settingsCancel.
  ///
  /// In en, this message translates to:
  /// **'Cancel'**
  String get settingsCancel;

  /// No description provided for @languageSystem.
  ///
  /// In en, this message translates to:
  /// **'System'**
  String get languageSystem;

  /// No description provided for @languageArabic.
  ///
  /// In en, this message translates to:
  /// **'العربية'**
  String get languageArabic;

  /// No description provided for @languageEnglish.
  ///
  /// In en, this message translates to:
  /// **'English'**
  String get languageEnglish;

  /// No description provided for @digitsWestern.
  ///
  /// In en, this message translates to:
  /// **'0-9'**
  String get digitsWestern;

  /// No description provided for @digitsArabicIndic.
  ///
  /// In en, this message translates to:
  /// **'٠-٩'**
  String get digitsArabicIndic;

  /// No description provided for @digitsFollowLang.
  ///
  /// In en, this message translates to:
  /// **'Follow language'**
  String get digitsFollowLang;

  /// No description provided for @textSizeSmall.
  ///
  /// In en, this message translates to:
  /// **'Small'**
  String get textSizeSmall;

  /// No description provided for @textSizeMedium.
  ///
  /// In en, this message translates to:
  /// **'Medium'**
  String get textSizeMedium;

  /// No description provided for @textSizeLarge.
  ///
  /// In en, this message translates to:
  /// **'Large'**
  String get textSizeLarge;

  /// No description provided for @textSizeXLarge.
  ///
  /// In en, this message translates to:
  /// **'X-Large'**
  String get textSizeXLarge;

  /// No description provided for @categoryAll.
  ///
  /// In en, this message translates to:
  /// **'All'**
  String get categoryAll;

  /// No description provided for @categoryShortFilms.
  ///
  /// In en, this message translates to:
  /// **'Short Films'**
  String get categoryShortFilms;

  /// No description provided for @categorySports.
  ///
  /// In en, this message translates to:
  /// **'Sports'**
  String get categorySports;

  /// No description provided for @categoryEducation.
  ///
  /// In en, this message translates to:
  /// **'Education'**
  String get categoryEducation;

  /// No description provided for @categoryKitchen.
  ///
  /// In en, this message translates to:
  /// **'Kitchen'**
  String get categoryKitchen;

  /// No description provided for @comingSoonTag.
  ///
  /// In en, this message translates to:
  /// **'coming soon'**
  String get comingSoonTag;

  /// No description provided for @networkModeTitle.
  ///
  /// In en, this message translates to:
  /// **'Network mode'**
  String get networkModeTitle;

  /// No description provided for @networkModeOfflineOnly.
  ///
  /// In en, this message translates to:
  /// **'Offline only'**
  String get networkModeOfflineOnly;

  /// No description provided for @networkModeAsk.
  ///
  /// In en, this message translates to:
  /// **'Ask when internet is available'**
  String get networkModeAsk;

  /// No description provided for @networkModeAuto.
  ///
  /// In en, this message translates to:
  /// **'Use internet automatically'**
  String get networkModeAuto;

  /// No description provided for @allowMobileDataTitle.
  ///
  /// In en, this message translates to:
  /// **'Allow mobile data for online mode'**
  String get allowMobileDataTitle;

  /// No description provided for @shareWithNearbyTitle.
  ///
  /// In en, this message translates to:
  /// **'Share my content with people nearby'**
  String get shareWithNearbyTitle;

  /// No description provided for @composerTitle.
  ///
  /// In en, this message translates to:
  /// **'New Post'**
  String get composerTitle;

  /// No description provided for @composerHint.
  ///
  /// In en, this message translates to:
  /// **'What\'s happening in your neighborhood?'**
  String get composerHint;

  /// No description provided for @composerPost.
  ///
  /// In en, this message translates to:
  /// **'Post'**
  String get composerPost;

  /// No description provided for @composerPhoto.
  ///
  /// In en, this message translates to:
  /// **'Photo'**
  String get composerPhoto;

  /// No description provided for @composerVideo.
  ///
  /// In en, this message translates to:
  /// **'Video'**
  String get composerVideo;

  /// No description provided for @dmDelivered.
  ///
  /// In en, this message translates to:
  /// **'Delivered'**
  String get dmDelivered;

  /// No description provided for @dmPending.
  ///
  /// In en, this message translates to:
  /// **'Pending delivery'**
  String get dmPending;

  /// No description provided for @syncingNow.
  ///
  /// In en, this message translates to:
  /// **'Syncing...'**
  String get syncingNow;

  /// No description provided for @syncedJustNow.
  ///
  /// In en, this message translates to:
  /// **'Synced with {peer}'**
  String syncedJustNow(String peer);

  /// No description provided for @voiceRoomSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Live mesh audio · 24 kbps'**
  String get voiceRoomSubtitle;

  /// No description provided for @voiceRoomEmpty.
  ///
  /// In en, this message translates to:
  /// **'Waiting for neighbors to join...'**
  String get voiceRoomEmpty;

  /// No description provided for @voiceMute.
  ///
  /// In en, this message translates to:
  /// **'Mute'**
  String get voiceMute;

  /// No description provided for @voiceUnmute.
  ///
  /// In en, this message translates to:
  /// **'Unmute'**
  String get voiceUnmute;

  /// No description provided for @voiceSpeaker.
  ///
  /// In en, this message translates to:
  /// **'Speaker'**
  String get voiceSpeaker;

  /// No description provided for @voiceLeave.
  ///
  /// In en, this message translates to:
  /// **'Leave'**
  String get voiceLeave;

  /// No description provided for @onlinePromptTitle.
  ///
  /// In en, this message translates to:
  /// **'Internet available'**
  String get onlinePromptTitle;

  /// No description provided for @onlinePromptBody.
  ///
  /// In en, this message translates to:
  /// **'Stay offline on local Mesh or sync online?'**
  String get onlinePromptBody;

  /// No description provided for @stayOffline.
  ///
  /// In en, this message translates to:
  /// **'Stay offline'**
  String get stayOffline;

  /// No description provided for @goOnline.
  ///
  /// In en, this message translates to:
  /// **'Sync online'**
  String get goOnline;

  /// No description provided for @fastHotspot.
  ///
  /// In en, this message translates to:
  /// **'5 GHz Hotspot'**
  String get fastHotspot;

  /// No description provided for @fastHotspotActive.
  ///
  /// In en, this message translates to:
  /// **'Hotspot On'**
  String get fastHotspotActive;

  /// No description provided for @backgroundMesh.
  ///
  /// In en, this message translates to:
  /// **'Background Mesh'**
  String get backgroundMesh;

  /// No description provided for @mediaAttached.
  ///
  /// In en, this message translates to:
  /// **'Media attached ({size})'**
  String mediaAttached(String size);

  /// No description provided for @commentsTitle.
  ///
  /// In en, this message translates to:
  /// **'Comments'**
  String get commentsTitle;

  /// No description provided for @commentsEmpty.
  ///
  /// In en, this message translates to:
  /// **'No comments yet. Be the first!'**
  String get commentsEmpty;

  /// No description provided for @commentHint.
  ///
  /// In en, this message translates to:
  /// **'Add a comment...'**
  String get commentHint;

  /// No description provided for @profileBio.
  ///
  /// In en, this message translates to:
  /// **'Bio'**
  String get profileBio;

  /// No description provided for @profileBioHint.
  ///
  /// In en, this message translates to:
  /// **'Write something about yourself'**
  String get profileBioHint;

  /// No description provided for @profileDisplayName.
  ///
  /// In en, this message translates to:
  /// **'Name'**
  String get profileDisplayName;

  /// No description provided for @profileHandle.
  ///
  /// In en, this message translates to:
  /// **'Username'**
  String get profileHandle;

  /// No description provided for @profileSave.
  ///
  /// In en, this message translates to:
  /// **'Save'**
  String get profileSave;

  /// No description provided for @profileSaved.
  ///
  /// In en, this message translates to:
  /// **'Profile updated'**
  String get profileSaved;

  /// No description provided for @followersLabel.
  ///
  /// In en, this message translates to:
  /// **'Followers'**
  String get followersLabel;

  /// No description provided for @followingLabel.
  ///
  /// In en, this message translates to:
  /// **'Following'**
  String get followingLabel;

  /// No description provided for @postsLabel.
  ///
  /// In en, this message translates to:
  /// **'Posts'**
  String get postsLabel;

  /// No description provided for @savedTab.
  ///
  /// In en, this message translates to:
  /// **'Saved'**
  String get savedTab;

  /// No description provided for @savedEmpty.
  ///
  /// In en, this message translates to:
  /// **'No saved posts yet'**
  String get savedEmpty;

  /// No description provided for @activityTitle.
  ///
  /// In en, this message translates to:
  /// **'Activity'**
  String get activityTitle;

  /// No description provided for @activityEmpty.
  ///
  /// In en, this message translates to:
  /// **'No activity yet'**
  String get activityEmpty;

  /// No description provided for @activityLiked.
  ///
  /// In en, this message translates to:
  /// **'liked your post'**
  String get activityLiked;

  /// No description provided for @activityCommented.
  ///
  /// In en, this message translates to:
  /// **'commented: {text}'**
  String activityCommented(String text);

  /// No description provided for @activityFollowed.
  ///
  /// In en, this message translates to:
  /// **'started following you'**
  String get activityFollowed;

  /// No description provided for @searchPeople.
  ///
  /// In en, this message translates to:
  /// **'People'**
  String get searchPeople;

  /// No description provided for @searchPosts.
  ///
  /// In en, this message translates to:
  /// **'Posts'**
  String get searchPosts;

  /// No description provided for @searchEmpty.
  ///
  /// In en, this message translates to:
  /// **'No results found'**
  String get searchEmpty;

  /// No description provided for @deletePost.
  ///
  /// In en, this message translates to:
  /// **'Delete post'**
  String get deletePost;

  /// No description provided for @muteUser.
  ///
  /// In en, this message translates to:
  /// **'Mute'**
  String get muteUser;

  /// No description provided for @unmuteUser.
  ///
  /// In en, this message translates to:
  /// **'Unmute'**
  String get unmuteUser;

  /// No description provided for @blockUser.
  ///
  /// In en, this message translates to:
  /// **'Block'**
  String get blockUser;

  /// No description provided for @unblockUser.
  ///
  /// In en, this message translates to:
  /// **'Unblock'**
  String get unblockUser;

  /// No description provided for @messageUser.
  ///
  /// In en, this message translates to:
  /// **'Message'**
  String get messageUser;

  /// No description provided for @newChatTitle.
  ///
  /// In en, this message translates to:
  /// **'New chat'**
  String get newChatTitle;

  /// No description provided for @searchChatsHint.
  ///
  /// In en, this message translates to:
  /// **'Search chats...'**
  String get searchChatsHint;

  /// No description provided for @voiceCallTitle.
  ///
  /// In en, this message translates to:
  /// **'Voice call'**
  String get voiceCallTitle;

  /// No description provided for @callRinging.
  ///
  /// In en, this message translates to:
  /// **'Ringing...'**
  String get callRinging;

  /// No description provided for @callConnected.
  ///
  /// In en, this message translates to:
  /// **'Connected'**
  String get callConnected;

  /// No description provided for @callEnded.
  ///
  /// In en, this message translates to:
  /// **'Call ended'**
  String get callEnded;

  /// No description provided for @callHangup.
  ///
  /// In en, this message translates to:
  /// **'End'**
  String get callHangup;

  /// No description provided for @voiceNoteSent.
  ///
  /// In en, this message translates to:
  /// **'Voice note'**
  String get voiceNoteSent;

  /// No description provided for @recordingVoice.
  ///
  /// In en, this message translates to:
  /// **'Recording... tap mic to send'**
  String get recordingVoice;

  /// No description provided for @photoMessage.
  ///
  /// In en, this message translates to:
  /// **'Photo'**
  String get photoMessage;

  /// No description provided for @noPeersForChat.
  ///
  /// In en, this message translates to:
  /// **'No nearby people synced yet'**
  String get noPeersForChat;

  /// No description provided for @notifyDmsTitle.
  ///
  /// In en, this message translates to:
  /// **'Direct messages'**
  String get notifyDmsTitle;

  /// No description provided for @notifyNearbyTitle.
  ///
  /// In en, this message translates to:
  /// **'Nearby peers'**
  String get notifyNearbyTitle;

  /// No description provided for @appLockTitle.
  ///
  /// In en, this message translates to:
  /// **'App lock PIN'**
  String get appLockTitle;

  /// No description provided for @appLockSetPin.
  ///
  /// In en, this message translates to:
  /// **'Set 4-digit PIN'**
  String get appLockSetPin;

  /// No description provided for @appLockRemovePin.
  ///
  /// In en, this message translates to:
  /// **'Remove PIN'**
  String get appLockRemovePin;

  /// No description provided for @appLockEnterPin.
  ///
  /// In en, this message translates to:
  /// **'Enter PIN to unlock Mesh'**
  String get appLockEnterPin;

  /// No description provided for @appLockWrongPin.
  ///
  /// In en, this message translates to:
  /// **'Incorrect PIN'**
  String get appLockWrongPin;

  /// No description provided for @blockedUsersTitle.
  ///
  /// In en, this message translates to:
  /// **'Blocked users'**
  String get blockedUsersTitle;

  /// No description provided for @noBlockedUsers.
  ///
  /// In en, this message translates to:
  /// **'No blocked users'**
  String get noBlockedUsers;

  /// No description provided for @backupIdentityTitle.
  ///
  /// In en, this message translates to:
  /// **'Identity backup & recovery'**
  String get backupIdentityTitle;

  /// No description provided for @backupCopyHint.
  ///
  /// In en, this message translates to:
  /// **'Copy backup key'**
  String get backupCopyHint;

  /// No description provided for @backupCopied.
  ///
  /// In en, this message translates to:
  /// **'Backup key copied'**
  String get backupCopied;

  /// No description provided for @restoreIdentityHint.
  ///
  /// In en, this message translates to:
  /// **'Paste backup key to restore'**
  String get restoreIdentityHint;

  /// No description provided for @restoreAction.
  ///
  /// In en, this message translates to:
  /// **'Restore'**
  String get restoreAction;

  /// No description provided for @restoreSuccess.
  ///
  /// In en, this message translates to:
  /// **'Identity restored'**
  String get restoreSuccess;

  /// No description provided for @restoreFailed.
  ///
  /// In en, this message translates to:
  /// **'Invalid backup key'**
  String get restoreFailed;

  /// No description provided for @cacheLimitTitle.
  ///
  /// In en, this message translates to:
  /// **'Cache limit'**
  String get cacheLimitTitle;

  /// No description provided for @clearCacheAction.
  ///
  /// In en, this message translates to:
  /// **'Clear downloaded cache'**
  String get clearCacheAction;

  /// No description provided for @relayUrlTitle.
  ///
  /// In en, this message translates to:
  /// **'Optional relay URL'**
  String get relayUrlTitle;

  /// No description provided for @relayUrlHint.
  ///
  /// In en, this message translates to:
  /// **'https://relay.example.com'**
  String get relayUrlHint;

  /// No description provided for @onboardingTitle.
  ///
  /// In en, this message translates to:
  /// **'Welcome to Mesh'**
  String get onboardingTitle;

  /// No description provided for @onboardingSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Set up your local identity to connect with people nearby.'**
  String get onboardingSubtitle;

  /// No description provided for @onboardingStart.
  ///
  /// In en, this message translates to:
  /// **'Get started'**
  String get onboardingStart;
}

class _SDelegate extends LocalizationsDelegate<S> {
  const _SDelegate();

  @override
  Future<S> load(Locale locale) {
    return SynchronousFuture<S>(lookupS(locale));
  }

  @override
  bool isSupported(Locale locale) =>
      <String>['ar', 'en'].contains(locale.languageCode);

  @override
  bool shouldReload(_SDelegate old) => false;
}

S lookupS(Locale locale) {
  // Lookup logic when only language code is specified.
  switch (locale.languageCode) {
    case 'ar':
      return SAr();
    case 'en':
      return SEn();
  }

  throw FlutterError(
    'S.delegate failed to load unsupported locale "$locale". This is likely '
    'an issue with the localizations generation tool. Please file an issue '
    'on GitHub with a reproducible sample app and the gen-l10n configuration '
    'that was used.',
  );
}
