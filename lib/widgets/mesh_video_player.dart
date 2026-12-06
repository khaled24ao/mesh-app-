import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:phosphoricons_flutter/phosphoricons_flutter.dart';

import '../core/theme.dart';
import 'media_thumb.dart';

/// Plays a video stored as raw bytes in [Store] using Android's native
/// [VideoView] PlatformView, falling back to [MediaThumb] on web/tests.
class MeshVideoPlayer extends StatefulWidget {
  const MeshVideoPlayer({
    super.key,
    required this.videoBytes,
    required this.fallbackSeed,
    this.duration,
    this.borderRadius = AppRadii.card,
    this.autoPlay = false,
  });

  final Uint8List videoBytes;
  final int fallbackSeed;
  final String? duration;
  final double borderRadius;
  final bool autoPlay;

  @override
  State<MeshVideoPlayer> createState() => _MeshVideoPlayerState();
}

class _MeshVideoPlayerState extends State<MeshVideoPlayer> {
  String? _filePath;

  @override
  void initState() {
    super.initState();
    _prepareFile();
  }

  Future<void> _prepareFile() async {
    if (kIsWeb || !Platform.isAndroid || widget.videoBytes.isEmpty) return;
    try {
      final file = File(
        '${Directory.systemTemp.path}/mesh_vid_${widget.videoBytes.hashCode}.mp4',
      );
      if (!await file.exists()) {
        await file.writeAsBytes(widget.videoBytes, flush: true);
      }
      if (mounted) {
        setState(() => _filePath = file.path);
      }
    } catch (_) {}
  }

  @override
  Widget build(BuildContext context) {
    final path = _filePath;
    if (kIsWeb || !Platform.isAndroid || path == null) {
      return MediaThumb(
        seed: widget.fallbackSeed,
        borderRadius: widget.borderRadius,
        duration: widget.duration,
        child: Center(
          child: Container(
            width: 56,
            height: 56,
            alignment: Alignment.center,
            decoration: const BoxDecoration(
              color: Color(0x990C0D0C),
              shape: BoxShape.circle,
            ),
            child: const Icon(
              PhosphorIconsFill.play,
              size: 26,
              color: AppColors.paper,
            ),
          ),
        ),
      );
    }

    return ClipRRect(
      borderRadius: BorderRadius.circular(widget.borderRadius),
      child: AndroidView(
        viewType: 'com.example.mesh_app/video_view',
        creationParams: <String, dynamic>{
          'path': path,
          'autoPlay': widget.autoPlay,
        },
        creationParamsCodec: const StandardMessageCodec(),
      ),
    );
  }
}
