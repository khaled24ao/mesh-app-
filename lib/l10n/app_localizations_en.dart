// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for English (`en`).
class SEn extends S {
  SEn([String locale = 'en']) : super(locale);

  @override
  String get appName => 'Mesh';

  @override
  String get navHome => 'Home';

  @override
  String get navReels => 'Reels';

  @override
  String get navChats => 'Messages';

  @override
  String get navNearby => 'Nearby';

  @override
  String get navMe => 'Me';

  @override
  String get comingSoon => 'Coming Soon';

  @override
  String get comingSoonSub =>
      'This feature is still being prepared and will be available in the next update.';

  @override
  String get hostTag => 'Host';

  @override
  String get searchHint => 'Search people, #tags, posts...';

  @override
  String get homeTitle => 'Home';

  @override
  String syncDefault(int count, String time) {
    return 'Synced with $count nearby · $time ago';
  }

  @override
  String syncNow(int count) {
    return 'Synced with $count nearby · now';
  }

  @override
  String get yourStory => 'Your story';

  @override
  String get replyHint => 'Send a reply';

  @override
  String get commentsSheetTitle => 'Comments';

  @override
  String get commentsSheetSub =>
      'No new comments right now — this is a preview.';

  @override
  String viewComments(int count) {
    return 'View $count comments';
  }

  @override
  String likesCount(int count) {
    return '$count likes';
  }

  @override
  String nearbySource(int count) {
    return 'At $count nearby';
  }

  @override
  String get follow => 'Follow';

  @override
  String get following => 'Following';

  @override
  String get save => 'Save';

  @override
  String get saved => 'Saved';

  @override
  String get videosTitle => 'Videos';

  @override
  String get downloaded => 'Downloaded';

  @override
  String get chatsTitle => 'Messages';

  @override
  String get voiceRoom => 'Voice Room';

  @override
  String voiceRoomCount(int count) {
    return '$count inside';
  }

  @override
  String get groupChatTitle => 'Building Group';

  @override
  String groupChatSub(int members, int nearby) {
    return '$members members · $nearby nearby now';
  }

  @override
  String get today => 'Today';

  @override
  String get typeMessage => 'Type a message';

  @override
  String get replyTo => 'Reply to';

  @override
  String get systemConnectedHost => 'Connected to building host';

  @override
  String get nearbyTitle => 'Nearby';

  @override
  String nearbySubtitle(int devices, int hosts) {
    return '$devices devices in range · $hosts hosts';
  }

  @override
  String filterAll(int count) {
    return 'All $count';
  }

  @override
  String filterHosts(int count) {
    return 'Hosts $count';
  }

  @override
  String filterSharing(int count) {
    return 'Sharing $count';
  }

  @override
  String lastSyncFooter(String time) {
    return 'Last sync: $time ago';
  }

  @override
  String get meTitle => 'Me';

  @override
  String get editProfile => 'Edit profile';

  @override
  String get networkSection => 'Network';

  @override
  String get shareVideosTitle => 'Share my videos with nearby';

  @override
  String get runBackgroundTitle => 'Run in background';

  @override
  String get hostModeTitle => 'Host mode';

  @override
  String get hostModeSub =>
      'Leave the phone on the charger and it will serve the area';

  @override
  String get statDevices => 'Devices';

  @override
  String get statSharedToday => 'Shared today';

  @override
  String get statBattery => 'Battery';

  @override
  String storageSummary(String used, int total) {
    return '$used of ${total}GB';
  }

  @override
  String get clearDownloaded => 'Clear downloaded from others';

  @override
  String get clearDownloadedDone =>
      'Downloaded files from others have been cleared';

  @override
  String get myUploadsTitle => 'My videos';

  @override
  String courierFrom(String city) {
    return 'Arrived from $city by train';
  }

  @override
  String relativeMinutes(int count) {
    return '${count}m ago';
  }

  @override
  String relativeHours(int count) {
    return '${count}h ago';
  }

  @override
  String relativeDays(int count) {
    return '${count}d ago';
  }

  @override
  String get relativeNow => 'now';

  @override
  String get relativeYesterday => 'Yesterday';

  @override
  String get settingsTitle => 'Settings';

  @override
  String get settingsLanguage => 'Language';

  @override
  String get settingsLanguageSub => 'App language';

  @override
  String get settingsDigits => 'Digits';

  @override
  String get settingsDigitsSub => 'Number format';

  @override
  String get settingsTextSize => 'Text size';

  @override
  String get settingsTextSizeSub => 'Adjust reading size';

  @override
  String get settingsAppearance => 'Appearance';

  @override
  String get settingsNotifications => 'Notifications';

  @override
  String get settingsPrivacy => 'Privacy';

  @override
  String get settingsStorage => 'Storage';

  @override
  String get settingsAbout => 'About';

  @override
  String get settingsDeleteAll => 'Delete all local data';

  @override
  String get settingsDeleteAllConfirm =>
      'This will delete all your data on this device. Are you sure?';

  @override
  String get settingsDeleteAllConfirmBtn => 'Delete everything';

  @override
  String get settingsCancel => 'Cancel';

  @override
  String get languageSystem => 'System';

  @override
  String get languageArabic => 'العربية';

  @override
  String get languageEnglish => 'English';

  @override
  String get digitsWestern => '0-9';

  @override
  String get digitsArabicIndic => '٠-٩';

  @override
  String get digitsFollowLang => 'Follow language';

  @override
  String get textSizeSmall => 'Small';

  @override
  String get textSizeMedium => 'Medium';

  @override
  String get textSizeLarge => 'Large';

  @override
  String get textSizeXLarge => 'X-Large';

  @override
  String get categoryAll => 'All';

  @override
  String get categoryShortFilms => 'Short Films';

  @override
  String get categorySports => 'Sports';

  @override
  String get categoryEducation => 'Education';

  @override
  String get categoryKitchen => 'Kitchen';

  @override
  String get comingSoonTag => 'coming soon';

  @override
  String get networkModeTitle => 'Network mode';

  @override
  String get networkModeOfflineOnly => 'Offline only';

  @override
  String get networkModeAsk => 'Ask when internet is available';

  @override
  String get networkModeAuto => 'Use internet automatically';

  @override
  String get allowMobileDataTitle => 'Allow mobile data for online mode';

  @override
  String get shareWithNearbyTitle => 'Share my content with people nearby';

  @override
  String get composerTitle => 'New Post';

  @override
  String get composerHint => 'What\'s happening in your neighborhood?';

  @override
  String get composerPost => 'Post';

  @override
  String get composerPhoto => 'Photo';

  @override
  String get composerVideo => 'Video';

  @override
  String get dmDelivered => 'Delivered';

  @override
  String get dmPending => 'Pending delivery';

  @override
  String get syncingNow => 'Syncing...';

  @override
  String syncedJustNow(String peer) {
    return 'Synced with $peer';
  }

  @override
  String get voiceRoomSubtitle => 'Live mesh audio · 24 kbps';

  @override
  String get voiceRoomEmpty => 'Waiting for neighbors to join...';

  @override
  String get voiceMute => 'Mute';

  @override
  String get voiceUnmute => 'Unmute';

  @override
  String get voiceSpeaker => 'Speaker';

  @override
  String get voiceLeave => 'Leave';

  @override
  String get onlinePromptTitle => 'Internet available';

  @override
  String get onlinePromptBody => 'Stay offline on local Mesh or sync online?';

  @override
  String get stayOffline => 'Stay offline';

  @override
  String get goOnline => 'Sync online';

  @override
  String get fastHotspot => '5 GHz Hotspot';

  @override
  String get fastHotspotActive => 'Hotspot On';

  @override
  String get backgroundMesh => 'Background Mesh';

  @override
  String mediaAttached(String size) {
    return 'Media attached ($size)';
  }

  @override
  String get commentsTitle => 'Comments';

  @override
  String get commentsEmpty => 'No comments yet. Be the first!';

  @override
  String get commentHint => 'Add a comment...';

  @override
  String get profileBio => 'Bio';

  @override
  String get profileBioHint => 'Write something about yourself';

  @override
  String get profileDisplayName => 'Name';

  @override
  String get profileHandle => 'Username';

  @override
  String get profileSave => 'Save';

  @override
  String get profileSaved => 'Profile updated';

  @override
  String get followersLabel => 'Followers';

  @override
  String get followingLabel => 'Following';

  @override
  String get postsLabel => 'Posts';

  @override
  String get savedTab => 'Saved';

  @override
  String get savedEmpty => 'No saved posts yet';

  @override
  String get activityTitle => 'Activity';

  @override
  String get activityEmpty => 'No activity yet';

  @override
  String get activityLiked => 'liked your post';

  @override
  String activityCommented(String text) {
    return 'commented: $text';
  }

  @override
  String get activityFollowed => 'started following you';

  @override
  String get searchPeople => 'People';

  @override
  String get searchPosts => 'Posts';

  @override
  String get searchEmpty => 'No results found';

  @override
  String get deletePost => 'Delete post';

  @override
  String get muteUser => 'Mute';

  @override
  String get unmuteUser => 'Unmute';

  @override
  String get blockUser => 'Block';

  @override
  String get unblockUser => 'Unblock';

  @override
  String get messageUser => 'Message';

  @override
  String get newChatTitle => 'New chat';

  @override
  String get searchChatsHint => 'Search chats...';

  @override
  String get voiceCallTitle => 'Voice call';

  @override
  String get callRinging => 'Ringing...';

  @override
  String get callConnected => 'Connected';

  @override
  String get callEnded => 'Call ended';

  @override
  String get callHangup => 'End';

  @override
  String get voiceNoteSent => 'Voice note';

  @override
  String get recordingVoice => 'Recording... tap mic to send';

  @override
  String get photoMessage => 'Photo';

  @override
  String get noPeersForChat => 'No nearby people synced yet';

  @override
  String get notifyDmsTitle => 'Direct messages';

  @override
  String get notifyNearbyTitle => 'Nearby peers';

  @override
  String get appLockTitle => 'App lock PIN';

  @override
  String get appLockSetPin => 'Set 4-digit PIN';

  @override
  String get appLockRemovePin => 'Remove PIN';

  @override
  String get appLockEnterPin => 'Enter PIN to unlock Mesh';

  @override
  String get appLockWrongPin => 'Incorrect PIN';

  @override
  String get blockedUsersTitle => 'Blocked users';

  @override
  String get noBlockedUsers => 'No blocked users';

  @override
  String get backupIdentityTitle => 'Identity backup & recovery';

  @override
  String get backupCopyHint => 'Copy backup key';

  @override
  String get backupCopied => 'Backup key copied';

  @override
  String get restoreIdentityHint => 'Paste backup key to restore';

  @override
  String get restoreAction => 'Restore';

  @override
  String get restoreSuccess => 'Identity restored';

  @override
  String get restoreFailed => 'Invalid backup key';

  @override
  String get cacheLimitTitle => 'Cache limit';

  @override
  String get clearCacheAction => 'Clear downloaded cache';

  @override
  String get relayUrlTitle => 'Optional relay URL';

  @override
  String get relayUrlHint => 'https://relay.example.com';

  @override
  String get onboardingTitle => 'Welcome to Mesh';

  @override
  String get onboardingSubtitle =>
      'Set up your local identity to connect with people nearby.';

  @override
  String get onboardingStart => 'Get started';
}
