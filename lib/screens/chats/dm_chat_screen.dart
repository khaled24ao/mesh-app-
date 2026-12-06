import 'dart:async';
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:phosphoricons_flutter/phosphoricons_flutter.dart';

import '../../app/app_scope.dart';
import '../../app/chats_controller.dart';
import '../../core/theme.dart';
import '../../l10n/app_localizations.dart';
import '../../net/relay_sync_service.dart';
import '../../widgets/avatar.dart';
import '../../widgets/common_widgets.dart';
import 'voice_call_sheet.dart';

/// 1-on-1 encrypted DM screen with text, photo, voice note, swipe-to-reply,
/// delivery ticks, and direct Mesh voice calls.
class DmChatScreen extends StatefulWidget {
  const DmChatScreen({
    super.key,
    required this.peerId,
    required this.peerName,
    this.peerEncPublicKey,
  });

  final String peerId;
  final String peerName;
  final List<int>? peerEncPublicKey;

  @override
  State<DmChatScreen> createState() => _DmChatScreenState();
}

class _DmChatScreenState extends State<DmChatScreen> {
  final _inputCtrl = TextEditingController();
  final _scrollCtrl = ScrollController();
  final _picker = ImagePicker();
  ChatsController? _chats;
  RelaySyncService? _relaySync;
  DecryptedDm? _replyTarget;
  bool _hasText = false;
  bool _recording = false;
  int _recordSeconds = 0;
  Timer? _recordTimer;

  @override
  void initState() {
    super.initState();
    _inputCtrl.addListener(() {
      final has = _inputCtrl.text.trim().isNotEmpty;
      if (has != _hasText) setState(() => _hasText = has);
      if (has) {
        _relaySync?.sendTypingSignal(widget.peerId);
      }
    });
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final chats = AppScope.chatsOf(context);
    if (chats != _chats) {
      _chats?.removeListener(_onChanged);
      _chats = chats;
      _chats?.addListener(_onChanged);
    }
    final rs = AppScope.relaySyncOf(context);
    if (rs != _relaySync) {
      _relaySync?.removeListener(_onChanged);
      _relaySync = rs;
      _relaySync?.addListener(_onChanged);
    }
  }

  void _onChanged() {
    if (mounted) setState(() {});
  }

  @override
  void dispose() {
    _recordTimer?.cancel();
    _chats?.removeListener(_onChanged);
    _relaySync?.removeListener(_onChanged);
    _inputCtrl.dispose();
    _scrollCtrl.dispose();
    super.dispose();
  }

  List<int>? _resolveEncKey() {
    if (widget.peerEncPublicKey != null) return widget.peerEncPublicKey;
    final fromProfile = AppScope.feedOf(context)?.profileFor(widget.peerId)?.encPublicKey;
    if (fromProfile != null) return fromProfile;
    final fromNearby = AppScope.nearbyOf(context)?.encKeyForPeer(widget.peerId);
    if (fromNearby != null) return fromNearby;
    return AppScope.identityOf(context)?.keys?.encPublicKey;
  }

  Future<void> _sendText() async {
    final text = _inputCtrl.text.trim();
    if (text.isEmpty) return;
    final chats = _chats;
    final key = _resolveEncKey();
    if (chats == null || key == null) return;

    final reply = _replyTarget;
    _inputCtrl.clear();
    setState(() => _replyTarget = null);

    await chats.sendDm(
      peerId: widget.peerId,
      peerEncPublicKey: key,
      text: text,
      replyToSender: reply == null
          ? null
          : (reply.isMine ? S.of(context).meTitle : widget.peerName),
      replyToText: reply?.text,
    );
    _scrollToBottom();
  }

  Future<void> _pickAndSendImage() async {
    try {
      final file = await _picker.pickImage(
        source: ImageSource.gallery,
        imageQuality: 85,
      );
      if (file == null || !mounted) return;
      final bytes = kIsWeb
          ? await file.readAsBytes()
          : await File(file.path).readAsBytes();
      final chats = _chats;
      final key = _resolveEncKey();
      if (chats == null || key == null || bytes.isEmpty || !mounted) return;
      await chats.sendDm(
        peerId: widget.peerId,
        peerEncPublicKey: key,
        text: S.of(context).photoMessage,
        kind: 'image',
        mediaBytes: bytes,
      );
      _scrollToBottom();
    } catch (_) {
      // Ignore picker cancel or missing plugin in tests.
    }
  }

  final _audioChunks = BytesBuilder();
  StreamSubscription<Uint8List>? _audioSub;

  Future<void> _toggleVoiceRecord() async {
    final voice = AppScope.voiceOf(context);
    final voiceLabel = S.of(context).voiceNoteSent;
    if (_recording) {
      _recordTimer?.cancel();
      await _audioSub?.cancel();
      _audioSub = null;
      await voice?.audioEngine.stopCapture();
      final secs = _recordSeconds < 1 ? 1 : _recordSeconds;
      final recorded = _audioChunks.takeBytes();
      final payloadBytes = recorded.isNotEmpty
          ? recorded
          : Uint8List(secs * 160);
      setState(() {
        _recording = false;
        _recordSeconds = 0;
      });
      final chats = _chats;
      final key = _resolveEncKey();
      if (chats == null || key == null) return;
      final durationLabel = '0:${secs.toString().padLeft(2, '0')}';
      await chats.sendDm(
        peerId: widget.peerId,
        peerEncPublicKey: key,
        text: voiceLabel,
        kind: 'voice',
        mediaBytes: payloadBytes,
        voiceDuration: durationLabel,
      );
      _scrollToBottom();
    } else {
      _audioChunks.clear();
      if (voice != null) {
        _audioSub = voice.audioEngine.capturedFrames.listen(_audioChunks.add);
        await voice.audioEngine.startCapture();
      }
      setState(() {
        _recording = true;
        _recordSeconds = 0;
      });
      _recordTimer = Timer.periodic(const Duration(seconds: 1), (_) {
        if (mounted) setState(() => _recordSeconds++);
      });
    }
  }

  void _scrollToBottom() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scrollCtrl.hasClients) {
        _scrollCtrl.animateTo(
          _scrollCtrl.position.maxScrollExtent,
          duration: const Duration(milliseconds: 200),
          curve: Curves.easeOut,
        );
      }
    });
  }

  void _openVoiceCall() {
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
      builder: (_) => VoiceCallSheet(
        peerId: widget.peerId,
        peerName: widget.peerName,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final s = S.of(context);
    final chats = _chats;
    final messages = chats?.dmsForPeer(widget.peerId) ?? const <DecryptedDm>[];

    return Scaffold(
      backgroundColor: AppColors.ink,
      body: SafeArea(
        child: Column(
          children: [
            Container(
              height: 64,
              padding: const EdgeInsets.symmetric(horizontal: AppSpacing.sm),
              child: Row(
                children: [
                  IconButton(
                    onPressed: () => Navigator.of(context).pop(),
                    icon: const DirectionalIcon(
                      PhosphorIconsRegular.arrowLeft,
                      size: 24,
                      color: AppColors.paper,
                    ),
                  ),
                  Avatar(
                    name: widget.peerName,
                    size: 40,
                    ringState: AvatarRingState.inRange,
                  ),
                  const SizedBox(width: AppSpacing.md),
                  Expanded(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          widget.peerName,
                          style: AppText.itemTitle,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                        if (_relaySync?.isUserTyping(widget.peerId) == true)
                          Text(
                            '...',
                            style: AppText.micro.copyWith(
                              color: AppColors.accent,
                            ),
                          )
                        else if (_relaySync?.isUserOnline(widget.peerId) == true)
                          Text(
                            'Online',
                            style: AppText.micro.copyWith(
                              color: AppColors.online,
                            ),
                          ),
                      ],
                    ),
                  ),
                  IconButton(
                    key: const Key('dm_call_btn'),
                    onPressed: _openVoiceCall,
                    icon: const Icon(
                      PhosphorIconsRegular.phone,
                      size: 22,
                      color: AppColors.paper,
                    ),
                  ),
                ],
              ),
            ),
            const HairlineDivider(),
            Expanded(
              child: ListView.builder(
                controller: _scrollCtrl,
                padding: const EdgeInsets.symmetric(
                  horizontal: AppSpacing.lg,
                  vertical: AppSpacing.md,
                ),
                itemCount: messages.length,
                itemBuilder: (context, index) {
                  final dm = messages[index];
                  final delivered = chats?.isDelivered(dm.id) ?? false;
                  final blob = chats?.getCachedBlob(dm.blobHash);
                  return _DmBubble(
                    dm: dm,
                    delivered: delivered,
                    imageBytes: dm.kind == 'image' ? blob : null,
                    onPlayVoice: dm.kind == 'voice' && blob != null
                        ? () => AppScope.voiceOf(context)
                            ?.playVoiceNoteBytes(blob)
                        : null,
                    onSwipeReply: () => setState(() => _replyTarget = dm),
                  );
                },
              ),
            ),
            if (_replyTarget != null)
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: AppSpacing.lg,
                  vertical: AppSpacing.sm,
                ),
                decoration: const BoxDecoration(
                  color: AppColors.surface,
                  border: Border(top: BorderSide(color: AppColors.hairline)),
                ),
                child: Row(
                  children: [
                    Container(width: 2, height: 24, color: AppColors.accent),
                    const SizedBox(width: AppSpacing.sm),
                    Expanded(
                      child: Text(
                        _replyTarget!.text,
                        style: AppText.micro,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    GestureDetector(
                      onTap: () => setState(() => _replyTarget = null),
                      child: const Icon(
                        PhosphorIconsRegular.x,
                        size: 18,
                        color: AppColors.muted,
                      ),
                    ),
                  ],
                ),
              ),
            Container(
              height: 64,
              padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
              decoration: const BoxDecoration(
                color: AppColors.ink,
                border: Border(top: BorderSide(color: AppColors.hairline)),
              ),
              child: Row(
                children: [
                  Expanded(
                    child: Container(
                      height: 44,
                      padding: const EdgeInsets.symmetric(
                        horizontal: AppSpacing.md,
                      ),
                      decoration: BoxDecoration(
                        color: AppColors.surface,
                        borderRadius: BorderRadius.circular(AppRadii.pill),
                      ),
                      child: Row(
                        children: [
                          Expanded(
                            child: _recording
                                ? Text(
                                    '${s.recordingVoice} (${_recordSeconds}s)',
                                    style: AppText.secondary.copyWith(
                                      color: AppColors.accent,
                                    ),
                                  )
                                : TextField(
                                    key: const Key('dm_input_field'),
                                    controller: _inputCtrl,
                                    style: AppText.secondaryPaper,
                                    decoration: InputDecoration(
                                      hintText: s.typeMessage,
                                      hintStyle: AppText.secondary,
                                      border: InputBorder.none,
                                      isDense: true,
                                    ),
                                    onSubmitted: (_) => _sendText(),
                                  ),
                          ),
                          IconButton(
                            onPressed: _pickAndSendImage,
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
                    key: const Key('dm_send_btn'),
                    onTap: _hasText ? _sendText : _toggleVoiceRecord,
                    child: Container(
                      width: 48,
                      height: 48,
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        color: _recording ? AppColors.alert : AppColors.accent,
                        shape: BoxShape.circle,
                      ),
                      child: Icon(
                        _hasText
                            ? PhosphorIconsFill.paperPlaneRight
                            : PhosphorIconsFill.microphone,
                        size: 22,
                        color: AppColors.ink,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _DmBubble extends StatelessWidget {
  const _DmBubble({
    required this.dm,
    required this.delivered,
    required this.onSwipeReply,
    this.imageBytes,
    this.onPlayVoice,
  });

  final DecryptedDm dm;
  final bool delivered;
  final VoidCallback onSwipeReply;
  final Uint8List? imageBytes;
  final VoidCallback? onPlayVoice;

  @override
  Widget build(BuildContext context) {
    final isMine = dm.isMine;
    final bg = isMine ? AppColors.accent : AppColors.raised;
    final fg = isMine ? AppColors.ink : AppColors.paper;
    final meta = isMine
        ? AppColors.ink.withValues(alpha: 0.7)
        : AppColors.muted;

    return GestureDetector(
      onHorizontalDragEnd: (details) {
        if ((details.primaryVelocity ?? 0).abs() > 150) {
          onSwipeReply();
        }
      },
      child: Align(
        alignment: isMine
            ? AlignmentDirectional.centerEnd
            : AlignmentDirectional.centerStart,
        child: Container(
          margin: const EdgeInsets.symmetric(vertical: 4),
          constraints: const BoxConstraints(maxWidth: 280),
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.md,
            vertical: AppSpacing.sm,
          ),
          decoration: BoxDecoration(
            color: bg,
            borderRadius: BorderRadius.circular(AppRadii.bubble),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (dm.replyToText != null)
                Container(
                  margin: const EdgeInsets.only(bottom: 4),
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppSpacing.sm,
                    vertical: 3,
                  ),
                  decoration: BoxDecoration(
                    color: AppColors.ink.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(6),
                  ),
                  child: Text(
                    dm.replyToText!,
                    style: AppText.micro.copyWith(color: meta),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              if (imageBytes != null) ...[
                ClipRRect(
                  borderRadius: BorderRadius.circular(8),
                  child: Image.memory(
                    imageBytes!,
                    width: 220,
                    height: 160,
                    fit: BoxFit.cover,
                  ),
                ),
                const SizedBox(height: 4),
              ] else if (dm.kind == 'voice')
                GestureDetector(
                  onTap: onPlayVoice,
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(PhosphorIconsFill.playCircle, size: 22, color: fg),
                      const SizedBox(width: 6),
                      Text(
                        dm.voiceDuration ?? '0:03',
                        style: AppText.secondary.copyWith(color: fg),
                      ),
                    ],
                  ),
                )
              else
                Text(
                  dm.text,
                  style: AppText.secondary.copyWith(color: fg, fontSize: 15),
                ),
              if (isMine) ...[
                const SizedBox(height: 2),
                Icon(
                  delivered
                      ? PhosphorIconsBold.checks
                      : PhosphorIconsRegular.clock,
                  size: 13,
                  color: meta,
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
