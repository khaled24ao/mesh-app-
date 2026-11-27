import 'package:flutter/material.dart';
import 'package:phosphoricons_flutter/phosphoricons_flutter.dart';

import '../../app/app_scope.dart';
import '../../app/voice_controller.dart';
import '../../core/theme.dart';
import '../../l10n/app_localizations.dart';
import '../../widgets/avatar.dart';

/// Interactive neighborhood Voice Room bottom sheet.
class VoiceRoomSheet extends StatefulWidget {
  const VoiceRoomSheet({super.key});

  @override
  State<VoiceRoomSheet> createState() => _VoiceRoomSheetState();
}

class _VoiceRoomSheetState extends State<VoiceRoomSheet> {
  VoiceController? _voice;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final voice = AppScope.voiceOf(context);
    if (voice != _voice) {
      _voice?.removeListener(_onVoiceChanged);
      _voice = voice;
      _voice?.addListener(_onVoiceChanged);
      if (voice != null && !voice.isInRoom) {
        voice.joinRoom(
          roomId: 'building_14',
          roomName: S.of(context).voiceRoom,
        );
      }
    }
  }

  void _onVoiceChanged() {
    if (mounted) setState(() {});
  }

  @override
  void dispose() {
    _voice?.removeListener(_onVoiceChanged);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final s = S.of(context);
    final voice = _voice;
    final participants = voice?.participants ?? const [];
    final isMuted = voice?.isMuted ?? false;
    final isSpeaker = voice?.isSpeakerOn ?? false;

    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(
          AppSpacing.lg,
          AppSpacing.md,
          AppSpacing.lg,
          AppSpacing.xxl,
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
            const SizedBox(height: AppSpacing.lg),
            Row(
              children: [
                Container(
                  width: 36,
                  height: 36,
                  alignment: Alignment.center,
                  decoration: const BoxDecoration(
                    color: AppColors.accentSoft,
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(
                    PhosphorIconsFill.waveform,
                    size: 18,
                    color: AppColors.accent,
                  ),
                ),
                const SizedBox(width: AppSpacing.md),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(s.voiceRoom, style: AppText.itemTitle),
                      Text(s.voiceRoomSubtitle, style: AppText.caption),
                    ],
                  ),
                ),
                GestureDetector(
                  onTap: () async {
                    await voice?.leaveRoom();
                    if (context.mounted) Navigator.pop(context);
                  },
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppSpacing.md,
                      vertical: 8,
                    ),
                    decoration: BoxDecoration(
                      color: AppColors.alert.withValues(alpha: 0.16),
                      borderRadius: BorderRadius.circular(AppRadii.pill),
                      border: Border.all(
                        color: AppColors.alert.withValues(alpha: 0.5),
                        width: 1,
                      ),
                    ),
                    child: Text(
                      s.voiceLeave,
                      style: AppText.secondary.copyWith(
                        color: AppColors.alert,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.xl),
            if (participants.isEmpty)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: AppSpacing.lg),
                child: Text(s.voiceRoomEmpty, style: AppText.secondary),
              )
            else
              Wrap(
                spacing: AppSpacing.lg,
                runSpacing: AppSpacing.md,
                alignment: WrapAlignment.center,
                children: participants.map((p) {
                  return Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Stack(
                        clipBehavior: Clip.none,
                        children: [
                          Avatar(
                            name: p.displayName,
                            size: 56,
                            ringState: p.isSpeaking && !p.isMuted
                                ? AvatarRingState.inRange
                                : AvatarRingState.none,
                          ),
                          if (p.isMuted)
                            PositionedDirectional(
                              bottom: 0,
                              end: 0,
                              child: Container(
                                width: 20,
                                height: 20,
                                alignment: Alignment.center,
                                decoration: BoxDecoration(
                                  color: AppColors.raised,
                                  shape: BoxShape.circle,
                                  border: Border.all(
                                    color: AppColors.ink,
                                    width: 1.5,
                                  ),
                                ),
                                child: const Icon(
                                  PhosphorIconsFill.microphoneSlash,
                                  size: 11,
                                  color: AppColors.alert,
                                ),
                              ),
                            ),
                        ],
                      ),
                      const SizedBox(height: 6),
                      Text(p.displayName, style: AppText.micro),
                    ],
                  );
                }).toList(),
              ),
            const SizedBox(height: AppSpacing.xl),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                _VoiceControlButton(
                  icon: isMuted
                      ? PhosphorIconsFill.microphoneSlash
                      : PhosphorIconsFill.microphone,
                  label: isMuted ? s.voiceUnmute : s.voiceMute,
                  active: !isMuted,
                  onTap: () => voice?.toggleMute(),
                ),
                const SizedBox(width: AppSpacing.xl),
                _VoiceControlButton(
                  icon: isSpeaker
                      ? PhosphorIconsFill.speakerHigh
                      : PhosphorIconsRegular.speakerLow,
                  label: s.voiceSpeaker,
                  active: isSpeaker,
                  onTap: () => voice?.toggleSpeaker(),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _VoiceControlButton extends StatelessWidget {
  const _VoiceControlButton({
    required this.icon,
    required this.label,
    required this.active,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final bool active;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 52,
            height: 52,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: active ? AppColors.accent : AppColors.raised,
              shape: BoxShape.circle,
              border: Border.all(
                color: active ? AppColors.accent : AppColors.hairline,
                width: 1,
              ),
            ),
            child: Icon(
              icon,
              size: 22,
              color: active ? AppColors.ink : AppColors.paper,
            ),
          ),
          const SizedBox(height: 6),
          Text(label, style: AppText.micro),
        ],
      ),
    );
  }
}
