import 'package:flutter/material.dart';
import 'package:phosphoricons_flutter/phosphoricons_flutter.dart';

import '../../app/app_scope.dart';
import '../../app/chats_controller.dart';
import '../../core/constants.dart';
import '../../core/formatting.dart';
import '../../core/theme.dart';
import '../../data/mock_data.dart';
import '../../data/models.dart';
import '../../l10n/app_localizations.dart';
import '../../widgets/avatar.dart';
import '../../widgets/common_widgets.dart';
import '../group_chat/group_chat_screen.dart';
import 'dm_chat_screen.dart';
import 'voice_room_sheet.dart';

class ChatsScreen extends StatefulWidget {
  const ChatsScreen({super.key});

  @override
  State<ChatsScreen> createState() => _ChatsScreenState();
}

class _ChatsScreenState extends State<ChatsScreen>
    with AutomaticKeepAliveClientMixin {
  ChatsController? _chats;
  bool _searching = false;
  final TextEditingController _searchCtrl = TextEditingController();

  @override
  bool get wantKeepAlive => true;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final chats = AppScope.chatsOf(context);
    if (chats != _chats) {
      _chats?.removeListener(_onChatsChanged);
      _chats = chats;
      _chats?.addListener(_onChatsChanged);
    }
  }

  void _onChatsChanged() {
    if (mounted) setState(() {});
  }

  @override
  void dispose() {
    _searchCtrl.dispose();
    _chats?.removeListener(_onChatsChanged);
    super.dispose();
  }

  void _openGroupChat() {
    Navigator.of(context).push(
      PageRouteBuilder<void>(
        transitionDuration: kRouteTransitionDuration,
        pageBuilder: (context, _, _) => const GroupChatScreen(),
      ),
    );
  }

  void _openDmChat(String peerId, String peerName) {
    Navigator.of(context).push(
      PageRouteBuilder<void>(
        transitionDuration: kRouteTransitionDuration,
        pageBuilder: (context, _, _) =>
            DmChatScreen(peerId: peerId, peerName: peerName),
      ),
    );
  }

  void _openNewChatSheet() {
    final s = S.of(context);
    final feed = AppScope.feedOf(context);
    final nearby = AppScope.nearbyOf(context);
    final profiles = feed?.allProfiles ?? const [];
    final peers = nearby?.peers ?? const [];

    showModalBottomSheet<void>(
      context: context,
      backgroundColor: AppColors.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(
          top: Radius.circular(AppRadii.sheetTop),
        ),
      ),
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.lg),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(s.newChatTitle, style: AppText.itemTitle),
              const SizedBox(height: AppSpacing.md),
              if (profiles.isEmpty && peers.isEmpty)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: AppSpacing.lg),
                  child: Center(
                    child: Text(s.noPeersForChat, style: AppText.secondary),
                  ),
                )
              else ...[
                ...profiles.map(
                  (u) => ListTile(
                    contentPadding: EdgeInsets.zero,
                    leading: Avatar(name: u.displayName, size: 40),
                    title: Text(u.displayName, style: AppText.listTitle),
                    subtitle: Text(u.handle, style: AppText.micro),
                    onTap: () {
                      Navigator.of(ctx).pop();
                      _openDmChat(u.userId, u.displayName);
                    },
                  ),
                ),
                ...peers.map(
                  (p) => ListTile(
                    contentPadding: EdgeInsets.zero,
                    leading: Avatar(
                      name: p.displayName,
                      size: 40,
                      ringState: AvatarRingState.inRange,
                    ),
                    title: Text(p.displayName, style: AppText.listTitle),
                    subtitle: Text(p.peerId, style: AppText.micro),
                    onTap: () {
                      Navigator.of(ctx).pop();
                      _openDmChat(p.peerId, p.displayName);
                    },
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }

  void _openVoiceRoom() {
    if (AppScope.voiceOf(context) == null) {
      showComingSoonSheet(context);
      return;
    }
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: AppColors.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(
          top: Radius.circular(AppRadii.sheetTop),
        ),
      ),
      builder: (_) => const VoiceRoomSheet(),
    );
  }

  @override
  Widget build(BuildContext context) {
    super.build(context);
    final s = S.of(context);
    final settings = AppScope.settingsOf(context);
    final lang = Localizations.localeOf(context).languageCode;
    final aroundMock = ChatsRepository.getAroundYou();
    final nearbyPeers = AppScope.nearbyOf(context)?.peers ?? const [];
    final around = _chats == null
        ? aroundMock
        : [
            aroundMock.firstWhere(
              (a) => a.isVoiceRoom,
              orElse: () => aroundMock.first,
            ),
            ...nearbyPeers.map(
              (p) => AroundPerson(
                name: p.displayName,
                ringState: AvatarRingState.inRange,
              ),
            ),
          ];
    final mockThreads = ChatsRepository.getThreads();
    final dmEntries = _buildDmEntries();
    final dmPeerMap = {for (final e in dmEntries) e.thread.id: e.peerId};
    final groupThread = ChatThread(
      id: 'c1',
      title: s.groupChatTitle,
      lastMessage: _chats?.groupMessages.isNotEmpty == true
          ? _chats!.groupMessages.last.text
          : s.groupChatSub(nearbyPeers.length + 1, nearbyPeers.length),
      time: '',
      isPinned: true,
      isGroup: true,
      ringState: AvatarRingState.inRange,
    );
    final allThreads = _chats == null
        ? [...dmEntries.map((e) => e.thread), ...mockThreads]
        : [groupThread, ...dmEntries.map((e) => e.thread)];
    final q = _searchCtrl.text.trim().toLowerCase();
    final threads = q.isEmpty
        ? allThreads
        : allThreads
              .where(
                (t) =>
                    t.title.toLowerCase().contains(q) ||
                    t.lastMessage.toLowerCase().contains(q),
              )
              .toList();
    final topPad = MediaQuery.paddingOf(context).top;

    return CustomScrollView(
      slivers: [
        SliverToBoxAdapter(
          child: Padding(
            padding: EdgeInsets.fromLTRB(
              AppSpacing.lg,
              topPad + AppSpacing.md,
              AppSpacing.lg,
              AppSpacing.md,
            ),
            child: Row(
              children: [
                Expanded(child: ScreenTitle(s.chatsTitle)),
                IconButton(
                  key: const Key('chats_search_btn'),
                  onPressed: () {
                    setState(() {
                      _searching = !_searching;
                      if (!_searching) _searchCtrl.clear();
                    });
                  },
                  icon: Icon(
                    _searching
                        ? PhosphorIconsRegular.x
                        : PhosphorIconsRegular.magnifyingGlass,
                    size: 24,
                    color: AppColors.paper,
                  ),
                ),
                IconButton(
                  key: const Key('chats_new_btn'),
                  onPressed: _openNewChatSheet,
                  icon: const Icon(
                    PhosphorIconsRegular.notePencil,
                    size: 24,
                    color: AppColors.paper,
                  ),
                ),
              ],
            ),
          ),
        ),
        if (_searching)
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.lg,
                0,
                AppSpacing.lg,
                AppSpacing.sm,
              ),
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md),
                decoration: BoxDecoration(
                  color: AppColors.surface,
                  borderRadius: BorderRadius.circular(AppRadii.pill),
                  border: Border.all(color: AppColors.hairline),
                ),
                child: TextField(
                  controller: _searchCtrl,
                  autofocus: true,
                  style: AppText.body,
                  decoration: InputDecoration(
                    hintText: s.searchChatsHint,
                    hintStyle: AppText.secondary,
                    border: InputBorder.none,
                  ),
                  onChanged: (_) => setState(() {}),
                ),
              ),
            ),
          ),
        SliverToBoxAdapter(
          child: SizedBox(
            height: 92,
            child: ListView.builder(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
              itemCount: around.length,
              itemBuilder: (context, index) {
                final item = around[index];
                if (item.isVoiceRoom) {
                  return Padding(
                    padding: const EdgeInsetsDirectional.only(
                      end: AppSpacing.md,
                    ),
                    child: GestureDetector(
                      key: const Key('voice_room_pill'),
                      onTap: _openVoiceRoom,
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Container(
                            height: 52,
                            padding: const EdgeInsets.symmetric(
                              horizontal: AppSpacing.md,
                            ),
                            decoration: BoxDecoration(
                              color: AppColors.surface,
                              borderRadius: BorderRadius.circular(
                                AppRadii.pill,
                              ),
                              border: Border.all(
                                color: AppColors.accent,
                                width: 1.5,
                              ),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                const Icon(
                                  PhosphorIconsFill.waveform,
                                  size: 18,
                                  color: AppColors.accent,
                                ),
                                const SizedBox(width: 6),
                                Text(
                                  applyDigits(
                                    s.voiceRoomCount(3),
                                    digitMode: settings.digitMode,
                                    languageCode: lang,
                                  ),
                                  style: AppText.micro.copyWith(
                                    color: AppColors.accent,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(height: 6),
                          Text(
                            s.voiceRoom,
                            style: AppText.micro.copyWith(
                              color: AppColors.paper,
                            ),
                          ),
                        ],
                      ),
                    ),
                  );
                }

                return Padding(
                  padding: const EdgeInsetsDirectional.only(end: AppSpacing.md),
                  child: GestureDetector(
                    onTap: () {
                      final peer = nearbyPeers
                          .where((p) => p.displayName == item.name)
                          .firstOrNull;
                      if (peer != null) {
                        _openDmChat(peer.peerId, peer.displayName);
                      }
                    },
                    child: SizedBox(
                      width: 60,
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Avatar(
                            name: item.name,
                            size: 48,
                            ringState: item.ringState,
                            showOnlineDot:
                                item.ringState == AvatarRingState.inRange,
                          ),
                          const SizedBox(height: 6),
                          Text(
                            item.name,
                            style: AppText.micro.copyWith(
                              color: AppColors.paper,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ],
                      ),
                    ),
                  ),
                );
              },
            ),
          ),
        ),
        const SliverToBoxAdapter(child: HairlineDivider()),
        SliverList.builder(
          itemCount: threads.length,
          itemBuilder: (context, index) {
            final t = threads[index];
            final isDelivered = _chats?.isDelivered(t.id) ?? false;
            final dmPeerId = dmPeerMap[t.id];
            return _ChatThreadRow(
              thread: t,
              isDelivered: isDelivered,
              onTap: t.isGroup
                  ? _openGroupChat
                  : (dmPeerId != null
                        ? () => _openDmChat(dmPeerId, t.title)
                        : () => showComingSoonSheet(context)),
            );
          },
        ),
      ],
    );
  }

  List<({ChatThread thread, String peerId})> _buildDmEntries() {
    final chats = _chats;
    if (chats == null || chats.dms.isEmpty) return const [];
    final latestByPeer = <String, DecryptedDm>{};
    for (final dm in chats.dms) {
      latestByPeer[dm.peerId] = dm;
    }
    return latestByPeer.values.map((dm) {
      final delivered = chats.isDelivered(dm.id);
      final title = dm.peerId.length > 10
          ? '${dm.peerId.substring(0, 8)}…'
          : dm.peerId;
      return (
        peerId: dm.peerId,
        thread: ChatThread(
          id: dm.id,
          title: title,
          lastMessage: dm.text,
          time: '',
          isVoiceMessage: dm.kind == 'voice',
          isPending: dm.isMine && !delivered,
          ringState: AvatarRingState.inRange,
        ),
      );
    }).toList();
  }
}

class _ChatThreadRow extends StatelessWidget {
  const _ChatThreadRow({
    required this.thread,
    required this.onTap,
    this.isDelivered = false,
  });

  final ChatThread thread;
  final VoidCallback onTap;
  final bool isDelivered;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      key: Key('chat_row_${thread.id}'),
      onTap: onTap,
      child: Container(
        height: 72,
        padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
        decoration: const BoxDecoration(
          border: Border(
            bottom: BorderSide(color: AppColors.hairline, width: 1),
          ),
        ),
        child: Row(
          children: [
            Avatar(
              name: thread.title,
              size: 48,
              ringState: thread.ringState,
              showOnlineDot:
                  thread.ringState == AvatarRingState.inRange &&
                  !thread.isPinned,
              icon: thread.isPinned ? PhosphorIconsRegular.hardDrives : null,
            ),
            const SizedBox(width: AppSpacing.md),
            Expanded(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Flexible(
                        child: Text(
                          thread.title,
                          style: AppText.listTitle,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      if (thread.isPinned) ...[
                        const SizedBox(width: 6),
                        const Icon(
                          PhosphorIconsFill.pushPin,
                          size: 13,
                          color: AppColors.muted,
                        ),
                      ],
                    ],
                  ),
                  const SizedBox(height: 3),
                  Row(
                    children: [
                      if (thread.isVoiceMessage) ...[
                        const Icon(
                          PhosphorIconsFill.microphone,
                          size: 14,
                          color: AppColors.accent,
                        ),
                        const SizedBox(width: 4),
                      ] else if (isDelivered) ...[
                        const Icon(
                          PhosphorIconsBold.checks,
                          size: 14,
                          color: AppColors.accent,
                        ),
                        const SizedBox(width: 4),
                      ] else if (thread.isPending) ...[
                        const Icon(
                          PhosphorIconsRegular.clock,
                          size: 14,
                          color: AppColors.muted,
                        ),
                        const SizedBox(width: 4),
                      ],
                      Expanded(
                        child: Text(
                          thread.lastMessage,
                          style: AppText.secondary,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(width: AppSpacing.sm),
            Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                if (thread.time.isNotEmpty)
                  Text(
                    applyDigits(
                      thread.time,
                      digitMode: AppScope.settingsOf(context).digitMode,
                      languageCode: Localizations.localeOf(context)
                          .languageCode,
                    ),
                    style: AppText.micro,
                  ),
                if (thread.unreadCount > 0) ...[
                  const SizedBox(height: 6),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 7,
                      vertical: 2,
                    ),
                    decoration: BoxDecoration(
                      color: AppColors.accent,
                      borderRadius: BorderRadius.circular(AppRadii.pill),
                    ),
                    child: Text(
                      formatNumber(
                        thread.unreadCount,
                        digitMode: AppScope.settingsOf(context).digitMode,
                        languageCode: Localizations.localeOf(context)
                            .languageCode,
                      ),
                      style: AppText.bubbleTime.copyWith(
                        color: AppColors.ink,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ],
        ),
      ),
    );
  }
}
