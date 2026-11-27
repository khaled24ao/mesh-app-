import 'package:flutter/material.dart';
import 'package:phosphoricons_flutter/phosphoricons_flutter.dart';
import '../../app/app_scope.dart';
import '../../core/formatting.dart';
import '../../core/theme.dart';
import '../../data/mock_data.dart';
import '../../data/models.dart';
import '../../l10n/app_localizations.dart';
import '../../widgets/avatar.dart';
import '../../widgets/common_widgets.dart';
import '../../widgets/media_thumb.dart';

class GroupChatScreen extends StatefulWidget {
  const GroupChatScreen({super.key});

  @override
  State<GroupChatScreen> createState() => _GroupChatScreenState();
}

class _GroupChatScreenState extends State<GroupChatScreen> {
  late final List<ChatMessage> _messages;
  final TextEditingController _inputController = TextEditingController();
  final ScrollController _scrollController = ScrollController();
  ChatMessage? _replyTarget;
  bool _hasText = false;

  @override
  void initState() {
    super.initState();
    _messages = List.of(ChatsRepository.getGroupMessages());
    _inputController.addListener(() {
      final hasText = _inputController.text.trim().isNotEmpty;
      if (hasText != _hasText) {
        setState(() => _hasText = hasText);
      }
    });
  }

  @override
  void dispose() {
    _inputController.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  void _sendMessage() {
    final text = _inputController.text.trim();
    if (text.isEmpty) return;

    setState(() {
      _messages.add(
        ChatMessage(
          id: 'm_${DateTime.now().millisecondsSinceEpoch}',
          kind: ChatMessageKind.text,
          sender: 'أنا',
          text: text,
          time: 'دلوقتي',
          isMine: true,
          replyToSender: _replyTarget?.sender,
          replyToText: _replyTarget == null
              ? null
              : (_replyTarget!.text.isNotEmpty
                  ? _replyTarget!.text
                  : (_replyTarget!.voiceDuration ?? 'رسالة')),
        ),
      );
      _replyTarget = null;
      _inputController.clear();
    });

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scrollController.hasClients) {
        _scrollController.animateTo(
          _scrollController.position.maxScrollExtent,
          duration: const Duration(milliseconds: 200),
          curve: Curves.easeOut,
        );
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.ink,
      body: SafeArea(
        child: Column(
          children: [
            _GroupHeader(
              onBack: () => Navigator.of(context).pop(),
              onVoiceRoom: () => showComingSoonSheet(context),
              onMore: () => showComingSoonSheet(context),
            ),
            const HairlineDivider(),
            Expanded(
              child: ListView.builder(
                controller: _scrollController,
                padding: const EdgeInsets.symmetric(
                  horizontal: AppSpacing.lg,
                  vertical: AppSpacing.md,
                ),
                itemCount: _messages.length,
                itemBuilder: (context, index) {
                  final msg = _messages[index];
                  if (msg.kind == ChatMessageKind.datePill) {
                    return _CenteredPill(text: msg.text);
                  }
                  if (msg.kind == ChatMessageKind.system) {
                    return Padding(
                      padding: const EdgeInsets.symmetric(
                        vertical: AppSpacing.md,
                      ),
                      child: Center(
                        child: Text(msg.text, style: AppText.micro),
                      ),
                    );
                  }

                  return _SwipeToReplyBubble(
                    key: ValueKey(msg.id),
                    message: msg,
                    onReplyTriggered: () {
                      setState(() => _replyTarget = msg);
                    },
                  );
                },
              ),
            ),
            if (_replyTarget != null)
              _ReplyBanner(
                target: _replyTarget!,
                onCancel: () => setState(() => _replyTarget = null),
              ),
            _ChatInputBar(
              controller: _inputController,
              hasText: _hasText,
              onAttach: () => showComingSoonSheet(context),
              onSendOrMic: _hasText
                  ? _sendMessage
                  : () => showComingSoonSheet(context),
            ),
          ],
        ),
      ),
    );
  }
}

class _GroupHeader extends StatelessWidget {
  const _GroupHeader({
    required this.onBack,
    required this.onVoiceRoom,
    required this.onMore,
  });

  final VoidCallback onBack;
  final VoidCallback onVoiceRoom;
  final VoidCallback onMore;

  @override
  Widget build(BuildContext context) {
    final s = S.of(context);
    final settings = AppScope.settingsOf(context);
    final lang = Localizations.localeOf(context).languageCode;

    return Container(
      height: 64,
      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.sm),
      child: Row(
        children: [
          IconButton(
            onPressed: onBack,
            icon: const DirectionalIcon(
              PhosphorIconsRegular.arrowLeft,
              size: 24,
              color: AppColors.paper,
            ),
          ),
          Avatar(
            name: s.groupChatTitle,
            size: 40,
            ringState: AvatarRingState.inRange,
          ),
          const SizedBox(width: AppSpacing.md),
          Expanded(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(s.groupChatTitle, style: AppText.itemTitle),
                Text(
                  applyDigits(
                    s.groupChatSub(12, 4),
                    digitMode: settings.digitMode,
                    languageCode: lang,
                  ),
                  style: AppText.micro,
                ),
              ],
            ),
          ),
          IconButton(
            onPressed: onVoiceRoom,
            icon: const Icon(
              PhosphorIconsRegular.waveform,
              size: 24,
              color: AppColors.paper,
            ),
          ),
          IconButton(
            onPressed: onMore,
            icon: const Icon(
              PhosphorIconsRegular.dotsThreeVertical,
              size: 24,
              color: AppColors.paper,
            ),
          ),
        ],
      ),
    );
  }
}

class _CenteredPill extends StatelessWidget {
  const _CenteredPill({required this.text});

  final String text;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: AppSpacing.sm),
      child: Center(
        child: Container(
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.md,
            vertical: 4,
          ),
          decoration: BoxDecoration(
            color: AppColors.surface,
            borderRadius: BorderRadius.circular(AppRadii.pill),
          ),
          child: Text(text, style: AppText.micro),
        ),
      ),
    );
  }
}

class _SwipeToReplyBubble extends StatefulWidget {
  const _SwipeToReplyBubble({
    super.key,
    required this.message,
    required this.onReplyTriggered,
  });

  final ChatMessage message;
  final VoidCallback onReplyTriggered;

  @override
  State<_SwipeToReplyBubble> createState() => _SwipeToReplyBubbleState();
}

class _SwipeToReplyBubbleState extends State<_SwipeToReplyBubble>
    with SingleTickerProviderStateMixin {
  static const double _maxDrag = 64.0;
  static const double _triggerThreshold = 44.0;

  late final AnimationController _springController;
  double _dragOffset = 0.0;
  bool _triggeredHaptic = false;

  @override
  void initState() {
    super.initState();
    _springController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 220),
    )..addListener(() {
        setState(() {
          _dragOffset = _dragStartOffset * (1.0 - _springController.value);
        });
      });
  }

  double _dragStartOffset = 0.0;

  @override
  void dispose() {
    _springController.dispose();
    super.dispose();
  }

  void _onHorizontalDragUpdate(DragUpdateDetails details) {
    // Allow horizontal swipe toward start/end, clamping magnitude to 64px.
    final next = (_dragOffset + details.delta.dx).clamp(-_maxDrag, _maxDrag);
    setState(() {
      _dragOffset = next;
      if (_dragOffset.abs() >= _triggerThreshold && !_triggeredHaptic) {
        _triggeredHaptic = true;
      }
    });
  }

  void _onHorizontalDragEnd(DragEndDetails details) {
    if (_dragOffset.abs() >= _triggerThreshold) {
      widget.onReplyTriggered();
    }
    _triggeredHaptic = false;
    _dragStartOffset = _dragOffset;
    _springController.forward(from: 0);
  }

  @override
  Widget build(BuildContext context) {
    final msg = widget.message;
    final progress = (_dragOffset.abs() / _triggerThreshold).clamp(0.0, 1.0);

    return GestureDetector(
      onHorizontalDragUpdate: _onHorizontalDragUpdate,
      onHorizontalDragEnd: _onHorizontalDragEnd,
      behavior: HitTestBehavior.translucent,
      child: Stack(
        alignment: Alignment.center,
        children: [
          if (_dragOffset.abs() > 4)
            Positioned(
              right: _dragOffset < 0 ? AppSpacing.sm : null,
              left: _dragOffset > 0 ? AppSpacing.sm : null,
              child: Transform.scale(
                scale: 0.6 + (0.4 * progress),
                child: Container(
                  width: 32,
                  height: 32,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: progress >= 1.0
                        ? AppColors.accent
                        : AppColors.surface,
                    shape: BoxShape.circle,
                  ),
                  child: DirectionalIcon(
                    PhosphorIconsRegular.arrowBendUpLeft,
                    size: 16,
                    color: progress >= 1.0 ? AppColors.ink : AppColors.paper,
                  ),
                ),
              ),
            ),
          Transform.translate(
            offset: Offset(_dragOffset, 0),
            child: Align(
              alignment: msg.isMine
                  ? AlignmentDirectional.centerEnd
                  : AlignmentDirectional.centerStart,
              child: _BubbleContent(message: msg),
            ),
          ),
        ],
      ),
    );
  }
}

class _BubbleContent extends StatelessWidget {
  const _BubbleContent({required this.message});

  final ChatMessage message;

  @override
  Widget build(BuildContext context) {
    final msg = message;
    final isMine = msg.isMine;
    final bgColor = isMine ? AppColors.accent : AppColors.raised;
    final textColor = isMine ? AppColors.ink : AppColors.paper;
    final metaColor = isMine
        ? AppColors.ink.withValues(alpha: 0.72)
        : AppColors.muted;

    final borderRadius = BorderRadiusDirectional.only(
      topStart: const Radius.circular(AppRadii.bubble),
      topEnd: const Radius.circular(AppRadii.bubble),
      bottomEnd: Radius.circular(isMine ? AppRadii.bubbleTail : AppRadii.bubble),
      bottomStart:
          Radius.circular(isMine ? AppRadii.bubble : AppRadii.bubbleTail),
    );

    if (msg.kind == ChatMessageKind.video) {
      return Container(
        margin: const EdgeInsets.symmetric(vertical: 4),
        padding: const EdgeInsets.all(6),
        decoration: BoxDecoration(
          color: bgColor,
          borderRadius: borderRadius,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.only(bottom: 4, right: 4),
              child: Text(msg.sender, style: AppText.micro),
            ),
            MediaThumb(
              seed: msg.mediaSeed ?? 0,
              width: 220,
              height: 130,
              child: const Center(
                child: Icon(
                  PhosphorIconsFill.playCircle,
                  size: 40,
                  color: AppColors.paper,
                ),
              ),
            ),
            const SizedBox(height: 6),
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(
                  PhosphorIconsFill.checkCircle,
                  size: 14,
                  color: AppColors.accent,
                ),
                const SizedBox(width: 4),
                Text(
                  msg.videoMeta ?? '',
                  style: AppText.micro.copyWith(color: AppColors.paper),
                ),
                const SizedBox(width: 12),
                Text(msg.time, style: AppText.bubbleTime),
              ],
            ),
          ],
        ),
      );
    }

    return Container(
      margin: const EdgeInsets.symmetric(vertical: 4),
      constraints: const BoxConstraints(maxWidth: 280),
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.md,
        vertical: AppSpacing.sm,
      ),
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: borderRadius,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (!isMine)
            Padding(
              padding: const EdgeInsets.only(bottom: 2),
              child: Text(
                msg.sender,
                style: AppText.micro.copyWith(color: AppColors.muted),
              ),
            ),
          if (msg.replyToText != null)
            Container(
              margin: const EdgeInsets.only(bottom: 6),
              padding: const EdgeInsets.symmetric(
                horizontal: AppSpacing.sm,
                vertical: 4,
              ),
              decoration: BoxDecoration(
                color: isMine
                    ? AppColors.ink.withValues(alpha: 0.12)
                    : AppColors.surface,
                borderRadius: BorderRadius.circular(8),
                border: BorderDirectional(
                  start: BorderSide(
                    color: isMine ? AppColors.ink : AppColors.accent,
                    width: 2,
                  ),
                ),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (msg.replyToSender != null)
                    Text(
                      msg.replyToSender!,
                      style: AppText.bubbleTime.copyWith(
                        color: textColor,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  Text(
                    msg.replyToText!,
                    style: AppText.micro.copyWith(color: metaColor),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
              ),
            ),
          if (msg.kind == ChatMessageKind.voice)
            _VoiceBubbleContent(
              duration: msg.voiceDuration ?? '0:23',
              textColor: textColor,
            )
          else
            Text(
              msg.text,
              style: AppText.secondary.copyWith(
                color: textColor,
                fontSize: 15,
              ),
            ),
          const SizedBox(height: 3),
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                msg.time,
                style: AppText.bubbleTime.copyWith(color: metaColor),
              ),
              if (isMine) ...[
                const SizedBox(width: 4),
                Icon(
                  PhosphorIconsBold.checks,
                  size: 13,
                  color: metaColor,
                ),
              ],
            ],
          ),
        ],
      ),
    );
  }
}

class _VoiceBubbleContent extends StatelessWidget {
  const _VoiceBubbleContent({
    required this.duration,
    required this.textColor,
  });

  final String duration;
  final Color textColor;

  static const List<double> _bars = [
    8, 16, 12, 22, 18, 10, 24, 14, 20, 12, 16, 22, 9, 15, 18, 11,
  ];

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 30,
          height: 30,
          alignment: Alignment.center,
          decoration: const BoxDecoration(
            color: AppColors.accent,
            shape: BoxShape.circle,
          ),
          child: const Icon(
            PhosphorIconsFill.play,
            size: 14,
            color: AppColors.ink,
          ),
        ),
        const SizedBox(width: AppSpacing.sm),
        Row(
          children: _bars
              .map(
                (h) => Container(
                  width: 2.5,
                  height: h,
                  margin: const EdgeInsets.symmetric(horizontal: 1.5),
                  decoration: BoxDecoration(
                    color: AppColors.paper.withValues(alpha: 0.7),
                    borderRadius: BorderRadius.circular(1.5),
                  ),
                ),
              )
              .toList(),
        ),
        const SizedBox(width: AppSpacing.sm),
        Text(
          duration,
          style: AppText.micro.copyWith(color: textColor),
        ),
      ],
    );
  }
}

class _ReplyBanner extends StatelessWidget {
  const _ReplyBanner({
    required this.target,
    required this.onCancel,
  });

  final ChatMessage target;
  final VoidCallback onCancel;

  @override
  Widget build(BuildContext context) {
    final preview = target.text.isNotEmpty
        ? target.text
        : (target.voiceDuration ?? 'رسالة');
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.lg,
        vertical: AppSpacing.sm,
      ),
      decoration: const BoxDecoration(
        color: AppColors.surface,
        border: Border(
          top: BorderSide(color: AppColors.hairline, width: 1),
        ),
      ),
      child: Row(
        children: [
          Container(width: 2, height: 28, color: AppColors.accent),
          const SizedBox(width: AppSpacing.sm),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '${S.of(context).replyTo} ${target.sender}',
                  style: AppText.micro.copyWith(color: AppColors.accent),
                ),
                Text(
                  preview,
                  style: AppText.micro,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ),
          ),
          IconButton(
            onPressed: onCancel,
            icon: const Icon(
              PhosphorIconsRegular.x,
              size: 18,
              color: AppColors.muted,
            ),
            padding: EdgeInsets.zero,
            constraints: const BoxConstraints(),
          ),
        ],
      ),
    );
  }
}

class _ChatInputBar extends StatelessWidget {
  const _ChatInputBar({
    required this.controller,
    required this.hasText,
    required this.onAttach,
    required this.onSendOrMic,
  });

  final TextEditingController controller;
  final bool hasText;
  final VoidCallback onAttach;
  final VoidCallback onSendOrMic;

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 64,
      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
      decoration: const BoxDecoration(
        color: AppColors.ink,
        border: Border(
          top: BorderSide(color: AppColors.hairline, width: 1),
        ),
      ),
      child: Row(
        children: [
          Expanded(
            child: Container(
              height: 44,
              padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md),
              decoration: BoxDecoration(
                color: AppColors.surface,
                borderRadius: BorderRadius.circular(AppRadii.pill),
              ),
              child: Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: controller,
                      style: AppText.secondaryPaper,
                      decoration: InputDecoration(
                        hintText: S.of(context).typeMessage,
                        hintStyle: AppText.secondary,
                        border: InputBorder.none,
                        isDense: true,
                      ),
                      onSubmitted: (_) => onSendOrMic(),
                    ),
                  ),
                  IconButton(
                    onPressed: onAttach,
                    icon: const Icon(
                      PhosphorIconsRegular.paperclip,
                      size: 20,
                      color: AppColors.muted,
                    ),
                    padding: EdgeInsets.zero,
                    constraints: const BoxConstraints(),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(width: AppSpacing.sm),
          GestureDetector(
            onTap: onSendOrMic,
            child: Container(
              width: 48,
              height: 48,
              alignment: Alignment.center,
              decoration: const BoxDecoration(
                color: AppColors.accent,
                shape: BoxShape.circle,
              ),
              child: Icon(
                hasText
                    ? PhosphorIconsFill.paperPlaneRight
                    : PhosphorIconsFill.microphone,
                size: 22,
                color: AppColors.ink,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
