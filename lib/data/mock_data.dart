import '../widgets/avatar.dart';
import 'models.dart';

abstract final class HomeRepository {
  static List<StoryItem> getStories() => const [
        StoryItem(
          id: 's0',
          name: 'قصتك',
          timeAgo: 'دلوقتي',
          mediaSeed: 0,
          isOwn: true,
        ),
        StoryItem(
          id: 's1',
          name: 'كريم',
          timeAgo: 'من 18 دقيقة',
          mediaSeed: 2,
        ),
        StoryItem(
          id: 's2',
          name: 'منة',
          timeAgo: 'من ساعة',
          mediaSeed: 1,
        ),
        StoryItem(
          id: 's3',
          name: 'عمو سيد',
          timeAgo: 'من 3 ساعات',
          mediaSeed: 3,
          seen: true,
        ),
        StoryItem(
          id: 's4',
          name: 'عمر',
          timeAgo: 'من 4 ساعات',
          mediaSeed: 4,
        ),
        StoryItem(
          id: 's5',
          name: 'أحمد سمير',
          timeAgo: 'من 6 ساعات',
          mediaSeed: 5,
        ),
      ];

  static List<Post> getPosts() => const [
        Post(
          id: 'p1',
          author: 'منة الله',
          subline: 'المعادي · من 3 ساعات',
          type: PostType.photo,
          mediaSeeds: [1],
          caption: 'سطوح الجمعة 🌇',
          likes: 87,
          comments: 12,
          nearbyCount: 4,
        ),
        Post(
          id: 'p2',
          author: 'أحمد سمير',
          subline: 'المنصورة · من يومين',
          type: PostType.carousel,
          mediaSeeds: [0, 3, 5],
          caption: 'غدا الجمعة',
          likes: 34,
          comments: 5,
          nearbyCount: 2,
          courierFrom: 'إسكندرية',
        ),
        Post(
          id: 'p3',
          author: 'أم يوسف',
          subline: 'العمارة · من ساعة',
          type: PostType.text,
          mediaSeeds: [],
          caption:
              'حد عنده رقم سباك كويس في العمارة؟ الحنفية بتنقط من إمبارح ومش عارفة أعمل إيه',
          likes: 6,
          comments: 9,
          nearbyCount: 3,
        ),
        Post(
          id: 'p4',
          author: 'كريم',
          subline: 'من 5 ساعات',
          type: PostType.video,
          mediaSeeds: [4],
          caption: 'لقيته مستني فوق العربية أول ما نزلت بالليل',
          likes: 212,
          comments: 31,
          nearbyCount: 6,
          duration: '0:42',
        ),
        Post(
          id: 'p5',
          author: 'عمر حسن',
          subline: 'الزمالك · من 7 ساعات',
          type: PostType.photo,
          mediaSeeds: [2],
          caption: 'الشاي على الكورنيش قبل الزحمة',
          likes: 119,
          comments: 14,
          nearbyCount: 5,
          courierFrom: 'الجيزة',
        ),
        Post(
          id: 'p6',
          author: 'يوسف طارق',
          subline: 'عمارة 14 · من 9 ساعات',
          type: PostType.text,
          mediaSeeds: [],
          caption: 'النت في الدور الرابع فصل عند حد غيري ولا الراوتر عندي بس؟',
          likes: 11,
          comments: 18,
          nearbyCount: 4,
        ),
        Post(
          id: 'p7',
          author: 'سلمى',
          subline: 'المعادي · امبارح',
          type: PostType.carousel,
          mediaSeeds: [3, 1],
          caption: 'تجهيزات بليل في المطبخ',
          likes: 64,
          comments: 7,
          nearbyCount: 2,
        ),
        Post(
          id: 'p8',
          author: 'حسام',
          subline: 'مدينة نصر · امبارح',
          type: PostType.video,
          mediaSeeds: [0],
          caption: 'الشارع فاضي بعد الساعة 1',
          likes: 143,
          comments: 19,
          nearbyCount: 3,
          duration: '1:15',
        ),
      ];

  static List<Post> getRefreshPool() => const [
        Post(
          id: 'p_new_1',
          author: 'طارق نادر',
          subline: 'المعادي · دلوقتي',
          type: PostType.text,
          mediaSeeds: [],
          caption: 'يا شباب في عربية فاكهة واقفة أول الشارع أسعارها كويسة جداً',
          likes: 4,
          comments: 2,
          nearbyCount: 5,
        ),
        Post(
          id: 'p_new_2',
          author: 'ندى',
          subline: 'دجلة · من 4 دقايق',
          type: PostType.photo,
          mediaSeeds: [5],
          caption: 'مذاكرة آخر الليل بالقهوة التركي',
          likes: 19,
          comments: 3,
          nearbyCount: 4,
        ),
      ];
}

abstract final class ReelsRepository {
  static List<ReelItem> getReels() => const [
        ReelItem(
          id: 'r1',
          handle: '@menna_ali',
          authorName: 'منة علي',
          caption:
              'المايكروباص اللي بيلف مدينة نصر 11 بالليل 😅 والسواق مشغل شعبي',
          audioLabel: 'صوت أصلي · منة علي',
          likesCount: 12400,
          commentsLabel: '318',
          nearbyCount: 4,
          mediaSeed: 0,
        ),
        ReelItem(
          id: 'r2',
          handle: '@karim_f',
          authorName: 'كريم فؤاد',
          caption: 'ماتش خماسي في مركز شباب المعادي، الجون جه في آخر ثانية 🔥',
          audioLabel: 'صوت أصلي · كريم فؤاد',
          likesCount: 4820,
          commentsLabel: '142',
          nearbyCount: 6,
          mediaSeed: 2,
        ),
        ReelItem(
          id: 'r3',
          handle: '@omar_h',
          authorName: 'عمر حسن',
          caption: 'منظر النيل من الكوبري وقت الفجر قبل ما الناس تصحى',
          audioLabel: 'صوت أصلي · عمر حسن',
          likesCount: 9150,
          commentsLabel: '205',
          nearbyCount: 3,
          mediaSeed: 1,
        ),
        ReelItem(
          id: 'r4',
          handle: '@salma_kitchen',
          authorName: 'سلمى',
          caption: 'سر التقلية المقرمشة في 30 ثانية بس',
          audioLabel: 'صوت أصلي · سلمى',
          likesCount: 6310,
          commentsLabel: '94',
          nearbyCount: 5,
          mediaSeed: 3,
        ),
        ReelItem(
          id: 'r5',
          handle: '@youssef_t',
          authorName: 'يوسف طارق',
          caption: 'القطة مصممة تقعد فوق اللاب توب أول ما أبدأ شغل',
          audioLabel: 'صوت أصلي · يوسف طارق',
          likesCount: 2780,
          commentsLabel: '61',
          nearbyCount: 2,
          mediaSeed: 4,
        ),
      ];
}

abstract final class VideosRepository {
  static const List<String> categories = [
    'الكل',
    'أفلام قصيرة',
    'كورة',
    'تعليم',
    'مطبخ',
  ];

  static VideoItem getFeaturedVideo() => const VideoItem(
        id: 'v_feat',
        title: 'ماتش الدوري من قهوة المعادي - الشوط التاني',
        meta: '@karim_f · 3.1K مشاهدة · عند 6 قريبين',
        duration: '1:32:10',
        category: 'كورة',
        mediaSeed: 2,
        isFeatured: true,
      );

  static List<VideoItem> getVideos() => const [
        VideoItem(
          id: 'v1',
          title: 'كشري التحرير بالطريقة الصح',
          meta: 'مطبخ أم يوسف · 890 مشاهدة · عند 4 قريبين',
          duration: '14:08',
          category: 'مطبخ',
          mediaSeed: 3,
          downloadState: VideoDownloadState.downloading,
          progress: 0.62,
        ),
        VideoItem(
          id: 'v2',
          title: 'شرح تفاضل في 20 دقيقة',
          meta: 'أحمد سمير · 1.4K مشاهدة · عند 3 قريبين',
          duration: '23:51',
          category: 'تعليم',
          mediaSeed: 5,
          downloadState: VideoDownloadState.downloaded,
          progress: 1.0,
        ),
        VideoItem(
          id: 'v3',
          title: 'جلسة سطوح',
          meta: 'منة الله · 420 مشاهدة · عند 5 قريبين',
          duration: '6:45',
          category: 'أفلام قصيرة',
          mediaSeed: 1,
          downloadState: VideoDownloadState.idle,
        ),
        VideoItem(
          id: 'v4',
          title: 'القطة والريموت',
          meta: 'كريم · 2.1K مشاهدة · عند 2 قريبين',
          duration: '0:58',
          category: 'أفلام قصيرة',
          mediaSeed: 4,
          downloadState: VideoDownloadState.idle,
        ),
      ];
}

abstract final class ChatsRepository {
  static List<AroundPerson> getAroundYou() => const [
        AroundPerson(
          name: 'غرفة صوتية',
          ringState: AvatarRingState.inRange,
          isVoiceRoom: true,
          subtitle: '3 جوّه',
        ),
        AroundPerson(name: 'كريم', ringState: AvatarRingState.inRange),
        AroundPerson(name: 'منة', ringState: AvatarRingState.inRange),
        AroundPerson(name: 'هوست العمارة', ringState: AvatarRingState.inRange),
        AroundPerson(name: 'عمر', ringState: AvatarRingState.lastSeen),
        AroundPerson(name: 'حسام', ringState: AvatarRingState.lastSeen),
      ];

  static List<ChatThread> getThreads() => const [
        ChatThread(
          id: 'c1',
          title: 'جروب العمارة',
          lastMessage: 'أم يوسف: الأسانسير عطلان تاني؟',
          time: '9:41 م',
          unreadCount: 12,
          isGroup: true,
          ringState: AvatarRingState.inRange,
        ),
        ChatThread(
          id: 'c2',
          title: 'منة الله',
          lastMessage: 'ابعتلي الفيديو لما توصل',
          time: '9:20 م',
          unreadCount: 2,
          ringState: AvatarRingState.inRange,
        ),
        ChatThread(
          id: 'c3',
          title: 'هوست - عمارة 14',
          lastMessage: 'موصول · 7 أجهزة · 38GB فاضية',
          time: '',
          isPinned: true,
          ringState: AvatarRingState.inRange,
        ),
        ChatThread(
          id: 'c4',
          title: 'كريم',
          lastMessage: '0:23',
          time: 'امبارح',
          isVoiceMessage: true,
          ringState: AvatarRingState.inRange,
        ),
        ChatThread(
          id: 'c5',
          title: 'شلة المعادي',
          lastMessage: 'عمر: إيه يا رجالة هنتجمع الخميس؟',
          time: 'امبارح',
        ),
        ChatThread(
          id: 'c6',
          title: 'ماما',
          lastMessage: 'خلّي بالك من نفسك',
          time: 'الأربع',
        ),
        ChatThread(
          id: 'c7',
          title: 'Hossam_77',
          lastMessage: 'في انتظار توصيل · هيوصل أول ما تتقابلوا',
          time: 'الأحد',
          isPending: true,
          ringState: AvatarRingState.lastSeen,
        ),
      ];

  static List<ChatMessage> getGroupMessages() => const [
        ChatMessage(
          id: 'm0',
          kind: ChatMessageKind.datePill,
          sender: '',
          text: 'النهاردة',
          time: '',
          isMine: false,
        ),
        ChatMessage(
          id: 'm1',
          kind: ChatMessageKind.text,
          sender: 'أم يوسف',
          text: 'الأسانسير عطلان تاني؟',
          time: '9:34 م',
          isMine: false,
        ),
        ChatMessage(
          id: 'm2',
          kind: ChatMessageKind.text,
          sender: 'عمو سيد',
          text: 'لا شغال بس بطيء 😅',
          time: '9:35 م',
          isMine: false,
        ),
        ChatMessage(
          id: 'm3',
          kind: ChatMessageKind.text,
          sender: 'أنا',
          text: 'أنا نازل دلوقتي، حد عايز حاجة؟',
          time: '9:37 م',
          isMine: true,
        ),
        ChatMessage(
          id: 'm4',
          kind: ChatMessageKind.text,
          sender: 'كريم',
          text: 'هجيب عيش من الفرن',
          time: '9:38 م',
          isMine: false,
        ),
        ChatMessage(
          id: 'm5',
          kind: ChatMessageKind.text,
          sender: 'أنا',
          text: 'تمام هات 10 أرغفة',
          time: '9:39 م',
          isMine: true,
          replyToSender: 'كريم',
          replyToText: 'هجيب عيش من الفرن',
        ),
        ChatMessage(
          id: 'm6',
          kind: ChatMessageKind.voice,
          sender: 'كريم',
          text: '',
          time: '9:40 م',
          isMine: false,
          voiceDuration: '0:23',
        ),
        ChatMessage(
          id: 'm7',
          kind: ChatMessageKind.video,
          sender: 'منة الله',
          text: '',
          time: '9:41 م',
          isMine: false,
          mediaSeed: 0,
          videoMeta: 'فيديو · 8.4MB · اتحمّل',
        ),
        ChatMessage(
          id: 'm8',
          kind: ChatMessageKind.system,
          sender: '',
          text: 'اتوصّل بهوست العمارة',
          time: '',
          isMine: false,
        ),
      ];
}

abstract final class NearbyRepository {
  static List<NearbyDevice> getDevices() => const [
        NearbyDevice(
          id: 'd1',
          name: 'هوست - عمارة 14',
          subline: '12م · 38GB فاضية · شغال من 6 ساعات',
          signalLevel: 3,
          isHost: true,
          isSharing: true,
          xFactor: -0.22,
          yFactor: -0.25,
        ),
        NearbyDevice(
          id: 'd2',
          name: 'موبايل كريم',
          subline: '18م · بيشارك 14 فيديو',
          signalLevel: 3,
          isHost: false,
          isSharing: true,
          xFactor: 0.28,
          yFactor: -0.18,
        ),
        NearbyDevice(
          id: 'd3',
          name: 'منة الله',
          subline: '25م · واي فاي مباشر',
          signalLevel: 2,
          isHost: false,
          isSharing: true,
          xFactor: 0.16,
          yFactor: 0.42,
        ),
        NearbyDevice(
          id: 'd4',
          name: 'جهاز غير معروف',
          subline: '60م · إشارة ضعيفة',
          signalLevel: 1,
          isHost: false,
          isSharing: false,
          xFactor: -0.58,
          yFactor: 0.34,
        ),
        NearbyDevice(
          id: 'd5',
          name: 'هوست - عمارة 16',
          subline: '90م · آخر ظهور من 12 دقيقة',
          signalLevel: 1,
          isHost: true,
          isSharing: true,
          xFactor: 0.72,
          yFactor: -0.45,
        ),
      ];
}

abstract final class MeRepository {
  static const String name = 'خالد';
  static const String handle = '@khaled_o';
  static const int deviceCount = 7;
  static const String sharedToday = '3.2GB';
  static const int batteryPercent = 63;
  static const double myVideosGb = 4.1;
  static const double downloadedFromOthersGb = 7.6;
  static const double totalStorageGb = 64.0;

  static List<UploadThumb> getMyUploads() => const [
        UploadThumb(id: 'u1', mediaSeed: 0, viewsLabel: '1.2K'),
        UploadThumb(id: 'u2', mediaSeed: 2, viewsLabel: '318'),
        UploadThumb(id: 'u3', mediaSeed: 4, viewsLabel: '47'),
        UploadThumb(id: 'u4', mediaSeed: 1, viewsLabel: '2.4K'),
        UploadThumb(id: 'u5', mediaSeed: 3, viewsLabel: '89'),
        UploadThumb(id: 'u6', mediaSeed: 5, viewsLabel: '12'),
      ];
}
