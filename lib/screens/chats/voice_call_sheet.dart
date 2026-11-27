import 'package:flutter/material.dart';
import 'package:phosphoricons_flutter/phosphoricons_flutter.dart';

import '../../app/app_scope.dart';
import '../../app/voice_controller.dart';
import '../../core/theme.dart';
import '../../l10n/app_localizations.dart';
import '../../widgets/avatar.dart';

/// 1-on-1 encrypted Mesh voice call bottom sheet wired to [VoiceController].
class VoiceCallSheet extends StatefulWidget {
  const VoiceCallSheet({
    super.key,
    required this.peerId,
    required this.peerName,
  });

  final String peerId;
  final String peerName;

  @override
  State<VoiceCallSheet> createState() => _VoiceCallSheetState();
}

class _VoiceCallSheetState extends State<VoiceCallSheet> {
  VoiceController? _voice;
  bool _started = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final voice = AppScope.voiceOf(context);
    if (voice != _voice) {
      _voice?.removeListener(_onChanged);
      _voice = voice;
      _voice?.addListener(_onChanged);
      if (!_started && voice != null && voice.callState == VoiceCallState.idle) {
        _started = true;
        voice.startCall(peerId: widget.peerId, peerName: widget.peerName);
      }
    }
  }

  void _onChanged() {
    if (mounted) setState(() {});
  }

  @override
  void dispose() {
    _voice?.removeListener(_onChanged);
    super.dispose();
  }

  String _statusLabel(S s, VoiceCallState state) {
    return switch (state) {
      VoiceCallState.idle || VoiceCallState.ringingOut || VoiceCallState.ringingIn =>
        s.callRinging,
      VoiceCallState.connected => s.callConnected,
      VoiceCallState.ended => s.callEnded,
    };
  }

  @override
  Widget build(BuildContext context) {
    final s = S.of(context);
    final voice = _voice;
    final state = voice?.callState ?? VoiceCallState.ringingOut;
    final muted = voice?.isMuted ?? false;
    final speaker = voice?.isSpeakerOn ?? false;

    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(
          AppSpacing.lg,
          AppSpacing.md,
          AppSpacing.lg,
          AppSpacing.xl,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 40,
              height: 4,
              decoration: BoxDecoration(
                color: AppColors.hairline,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
            const SizedBox(height: AppSpacing.xl),
            Avatar(
              name: widget.peerName,
              size: 76,
              ringState: state == VoiceCallState.connected
                  ? AvatarRingState.inRange
                  : AvatarRingState.none,
            ),
            const SizedBox(height: AppSpacing.md),
            Text(widget.peerName, style: AppText.itemTitle),
            const SizedBox(height: 4),
            Text(
              _statusLabel(s, state),
              key: const Key('voice_call_status'),
              style: AppText.caption.copyWith(
                color: state == VoiceCallState.connected
                    ? AppColors.online
                    : AppColors.accent,
              ),
            ),
            const SizedBox(height: AppSpacing.xl),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceEvenly,
              children: [
                _CallActionBtn(
                  icon: muted
                      ? PhosphorIconsFill.microphoneSlash
                      : PhosphorIconsRegular.microphone,
                  label: muted ? s.voiceUnmute : s.voiceMute,
                  active: muted,
                  onTap: () => voice?.toggleMute(),
                ),
                _CallActionBtn(
                  icon: speaker
                      ? PhosphorIconsFill.speakerHigh
                      : PhosphorIconsRegular.speakerHigh,
                  label: s.voiceSpeaker,
                  active: speaker,
                  onTap: () => voice?.toggleSpeaker(),
                ),
                _CallActionBtn(
                  icon: PhosphorIconsFill.phoneDisconnect,
                  label: s.callHangup,
                  destructive: true,
                  onTap: () async {
                    await voice?.endCall();
                    if (context.mounted) Navigator.of(context).pop();
                  },
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _CallActionBtn extends StatelessWidget {
  const _CallActionBtn({
    required this.icon,
    required this.label,
    required this.onTap,
    this.active = false,
    this.destructive = false,
  });

  final IconData icon;
  final String label;
  final VoidCallback onTap;
  final bool active;
  final bool destructive;

  @override
  Widget build(BuildContext context) {
    final bg = destructive
        ? AppColors.alert
        : (active ? AppColors.accent : AppColors.raised);
    final fg = (destructive || active) ? AppColors.ink : AppColors.paper;
    return GestureDetector(
      onTap: onTap,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 56,
            height: 56,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: bg,
              shape: BoxShape.circle,
            ),
            child: Icon(icon, size: 24, color: fg),
          ),
          const SizedBox(height: 6),
          Text(label, style: AppText.micro),
        ],
      ),
    );
  }
}
