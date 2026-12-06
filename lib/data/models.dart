import '../widgets/avatar.dart';

enum PostType { photo, carousel, text, video }

class StoryItem {
  const StoryItem({
    required this.id,
    required this.name,
    required this.timeAgo,
    required this.mediaSeed,
    this.isOwn = false,
    this.seen = false,
    this.blobHash,
    this.authorId = '',
    this.expiresAt,
  });

  final String id;
  final String name;
  final String timeAgo;
  final int mediaSeed;
  final bool isOwn;
  final bool seen;
  final String? blobHash;
  final String authorId;
  final int? expiresAt;
}

class Post {
  const Post({
    required this.id,
    required this.author,
    this.authorId = '',
    required this.subline,
    required this.type,
    required this.mediaSeeds,
    required this.caption,
    required this.likes,
    required this.comments,
    required this.nearbyCount,
    this.courierFrom,
    this.duration,
    this.blobHash,
    this.blobHashes = const [],
  });

  final String id;
  final String author;
  final String authorId;
  final String subline;
  final PostType type;
  final List<int> mediaSeeds;
  final String caption;
  final int likes;
  final int comments;
  final int nearbyCount;
  final String? courierFrom;
  final String? duration;

  /// SHA-256 hash of an attached image/video blob (from [Store]).
  final String? blobHash;
  /// SHA-256 hashes for multi-image carousel posts.
  final List<String> blobHashes;
}

class PostComment {
  const PostComment({
    required this.id,
    required this.postId,
    required this.authorId,
    required this.authorName,
    required this.text,
    required this.createdAt,
  });

  final String id;
  final String postId;
  final String authorId;
  final String authorName;
  final String text;
  final int createdAt;
}

class UserProfile {
  const UserProfile({
    required this.userId,
    required this.displayName,
    required this.handle,
    this.bio = '',
    this.avatarBlobHash,
    this.encPublicKey,
    this.updatedAt = 0,
  });

  final String userId;
  final String displayName;
  final String handle;
  final String bio;
  final String? avatarBlobHash;
  final List<int>? encPublicKey;
  final int updatedAt;
}

enum ActivityType { like, comment, follow }

class ActivityItem {
  const ActivityItem({
    required this.id,
    required this.type,
    required this.actorId,
    required this.actorName,
    this.targetPostId,
    this.previewText = '',
    required this.createdAt,
  });

  final String id;
  final ActivityType type;
  final String actorId;
  final String actorName;
  final String? targetPostId;
  final String previewText;
  final int createdAt;
}

class ReelItem {
  const ReelItem({
    required this.id,
    required this.handle,
    required this.authorName,
    required this.caption,
    required this.audioLabel,
    required this.likesCount,
    required this.commentsLabel,
    required this.nearbyCount,
    required this.mediaSeed,
    this.postId,
    this.blobHash,
  });

  final String id;
  final String handle;
  final String authorName;
  final String caption;
  final String audioLabel;
  final int likesCount;
  final String commentsLabel;
  final int nearbyCount;
  final int mediaSeed;
  final String? postId;
  final String? blobHash;
}

enum VideoDownloadState { idle, downloading, downloaded }

class VideoItem {
  const VideoItem({
    required this.id,
    required this.title,
    required this.meta,
    required this.duration,
    required this.category,
    required this.mediaSeed,
    this.downloadState = VideoDownloadState.idle,
    this.progress = 0.0,
    this.isFeatured = false,
  });

  final String id;
  final String title;
  final String meta;
  final String duration;
  final String category;
  final int mediaSeed;
  final VideoDownloadState downloadState;
  final double progress;
  final bool isFeatured;
}

class AroundPerson {
  const AroundPerson({
    required this.name,
    required this.ringState,
    this.isVoiceRoom = false,
    this.subtitle,
  });

  final String name;
  final AvatarRingState ringState;
  final bool isVoiceRoom;
  final String? subtitle;
}

class ChatThread {
  const ChatThread({
    required this.id,
    required this.title,
    required this.lastMessage,
    required this.time,
    this.unreadCount = 0,
    this.isPinned = false,
    this.isVoiceMessage = false,
    this.isPending = false,
    this.isGroup = false,
    this.ringState = AvatarRingState.none,
  });

  final String id;
  final String title;
  final String lastMessage;
  final String time;
  final int unreadCount;
  final bool isPinned;
  final bool isVoiceMessage;
  final bool isPending;
  final bool isGroup;
  final AvatarRingState ringState;
}

enum ChatMessageKind { datePill, text, voice, video, system }

class ChatMessage {
  const ChatMessage({
    required this.id,
    required this.kind,
    required this.sender,
    required this.text,
    required this.time,
    required this.isMine,
    this.replyToSender,
    this.replyToText,
    this.mediaSeed,
    this.videoMeta,
    this.voiceDuration,
  });

  final String id;
  final ChatMessageKind kind;
  final String sender;
  final String text;
  final String time;
  final bool isMine;
  final String? replyToSender;
  final String? replyToText;
  final int? mediaSeed;
  final String? videoMeta;
  final String? voiceDuration;
}

class NearbyDevice {
  const NearbyDevice({
    required this.id,
    required this.name,
    required this.subline,
    required this.signalLevel,
    required this.isHost,
    required this.isSharing,
    required this.xFactor,
    required this.yFactor,
  });

  final String id;
  final String name;
  final String subline;
  final int signalLevel;
  final bool isHost;
  final bool isSharing;

  /// Normalized position from center (-1.0 to 1.0) on radar diagram.
  final double xFactor;
  final double yFactor;
}

class UploadThumb {
  const UploadThumb({
    required this.id,
    required this.mediaSeed,
    required this.viewsLabel,
  });

  final String id;
  final int mediaSeed;
  final String viewsLabel;
}
