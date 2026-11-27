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
import 'voice_room_sheet.dart';

class ChatsScreen extends StatefulWidget {
  const ChatsScreen({super.key});

  @override
  State<ChatsScreen> createState() => _ChatsScreenState();
}

class _ChatsScreenState extends State<ChatsScreen>
    with AutomaticKeepAliveClientMixin {
  ChatsController? _chats;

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
    final around = ChatsRepository.getAroundYou();
    final mockThreads = ChatsRepository.getThreads();
    final dmThreads = _buildDmThreads();
    final threads = [...dmThreads, ...mockThreads];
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
                  onPressed: () => showComingSoonSheet(context),
                  icon: const Icon(
                    PhosphorIconsRegular.magnifyingGlass,
                    size: 24,
                    color: AppColors.paper,
                  ),
                ),
                IconButton(
                  onPressed: () => showComingSoonSheet(context),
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
                    onTap: () => showComingSoonSheet(context),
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
            return _ChatThreadRow(
              thread: t,
              isDelivered: isDelivered,
              onTap: t.isGroup
                  ? _openGroupChat
                  : () => showComingSoonSheet(context),
            );
          },
        ),
      ],
    );
  }

  List<ChatThread> _buildDmThreads() {
    final chats = _chats;
    if (chats == null || chats.dms.isEmpty) return const [];
    final latestByPeer = <String, DecryptedDm>{};
    for (final dm in chats.dms) {
      latestByPeer[dm.peerId] = dm;
    }
    return latestByPeer.values.map((dm) {
      final delivered = chats.isDelivered(dm.id);
      return ChatThread(
        id: dm.id,
        title: dm.peerId.length > 10
            ? '${dm.peerId.substring(0, 8)}…'
            : dm.peerId,
        lastMessage: dm.text,
        time: '',
        isPending: dm.isMine && !delivered,
        ringState: AvatarRingState.inRange,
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
