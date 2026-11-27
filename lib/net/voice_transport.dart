import 'dart:async';
import 'dart:typed_data';

/// Platform abstraction for microphone capture and speaker playback.
///
/// Android native Opus/AudioRecord plugs into this interface in M7;
/// [SimulatedVoiceAudioEngine] runs in Chrome preview and unit tests.
abstract class VoiceAudioEngine {
  Stream<Uint8List> get capturedFrames;
  Future<void> startCapture();
  Future<void> stopCapture();
  Future<void> playFrame(Uint8List audioBytes);
  Future<void> setMuted(bool muted);
  Future<void> setSpeaker(bool speakerOn);
  Future<void> dispose();
}

/// In-memory simulated audio engine for tests & Chrome web preview.
class SimulatedVoiceAudioEngine implements VoiceAudioEngine {
  final StreamController<Uint8List> _captureController =
      StreamController<Uint8List>.broadcast();
  final List<Uint8List> playedFrames = [];
  bool _capturing = false;
  bool _muted = false;
  bool _speakerOn = false;
  Timer? _timer;

  bool get isCapturing => _capturing;
  bool get isMuted => _muted;
  bool get isSpeakerOn => _speakerOn;

  @override
  Stream<Uint8List> get capturedFrames => _captureController.stream;

  @override
  Future<void> startCapture() async {
    if (_capturing) return;
    _capturing = true;
    _timer = Timer.periodic(const Duration(milliseconds: 20), (_) {
      if (!_capturing || _muted || _captureController.isClosed) return;
      // 60-byte simulated Opus 20ms frame (24 kbps).
      _captureController.add(Uint8List(60));
    });
  }

  @override
  Future<void> stopCapture() async {
    _capturing = false;
    _timer?.cancel();
    _timer = null;
  }

  @override
  Future<void> playFrame(Uint8List audioBytes) async {
    playedFrames.add(audioBytes);
  }

  @override
  Future<void> setMuted(bool muted) async {
    _muted = muted;
  }

  @override
  Future<void> setSpeaker(bool speakerOn) async {
    _speakerOn = speakerOn;
  }

  @override
  Future<void> dispose() async {
    await stopCapture();
    if (!_captureController.isClosed) {
      await _captureController.close();
    }
  }
}
