import 'dart:async';

import 'package:flutter/foundation.dart';

import '../domain/voice_protocol.dart';
import '../net/transport.dart';
import '../net/voice_transport.dart';
import 'identity_controller.dart';

enum VoiceCallState {
  idle,
  ringingOut,
  ringingIn,
  connected,
  ended,
}

class VoiceRoomParticipant {
  const VoiceRoomParticipant({
    required this.peerId,
    required this.displayName,
    this.isMuted = false,
    this.isSpeaking = false,
  });

  final String peerId;
  final String displayName;
  final bool isMuted;
  final bool isSpeaking;

  VoiceRoomParticipant copyWith({
    bool? isMuted,
    bool? isSpeaking,
  }) =>
      VoiceRoomParticipant(
        peerId: peerId,
        displayName: displayName,
        isMuted: isMuted ?? this.isMuted,
        isSpeaking: isSpeaking ?? this.isSpeaking,
      );
}

/// Manages 1-on-1 encrypted mesh voice calls and neighborhood Voice Rooms.
class VoiceController extends ChangeNotifier {
  VoiceController({
    required this._identity,
    VoiceAudioEngine? audioEngine,
  }) : _audioEngine = audioEngine ?? SimulatedVoiceAudioEngine();

  final IdentityController _identity;
  final VoiceAudioEngine _audioEngine;

  VoiceCallState _callState = VoiceCallState.idle;
  String? _activePeerId;
  String? _activePeerName;
  String? _activeRoomId;
  String? _activeRoomName;
  bool _isMuted = false;
  bool _isSpeakerOn = false;
  int _sentAudioFrames = 0;
  int _receivedAudioFrames = 0;
  int _audioSeq = 0;

  final List<VoiceRoomParticipant> _participants = [];
  Channel? _channel;
  StreamSubscription<Uint8List>? _channelSub;
  StreamSubscription<Uint8List>? _captureSub;

  VoiceCallState get callState => _callState;
  String? get activePeerId => _activePeerId;
  String? get activePeerName => _activePeerName;
  String? get activeRoomId => _activeRoomId;
  String? get activeRoomName => _activeRoomName;
  bool get isInRoom => _activeRoomId != null;
  bool get isMuted => _isMuted;
  bool get isSpeakerOn => _isSpeakerOn;
  int get sentAudioFrames => _sentAudioFrames;
  int get receivedAudioFrames => _receivedAudioFrames;
  VoiceAudioEngine get audioEngine => _audioEngine;
  List<VoiceRoomParticipant> get participants =>
      List.unmodifiable(_participants);

  /// Plays a stored IMA-ADPCM voice note blob frame-by-frame (164 bytes / 20ms).
  Future<void> playVoiceNoteBytes(Uint8List bytes) async {
    if (bytes.isEmpty) return;
    const frameSize = 164;
    for (var offset = 0; offset < bytes.length; offset += frameSize) {
      final end = (offset + frameSize).clamp(0, bytes.length);
      await _audioEngine.playFrame(bytes.sublist(offset, end));
      await Future<void>.delayed(const Duration(milliseconds: 20));
    }
  }

  /// Binds a [Channel] for sending/receiving voice signaling & audio frames.
  void attachChannel(Channel channel) {
    _channelSub?.cancel();
    _channel = channel;
    _channelSub = channel.incoming.listen(_onIncomingBytes);
  }

  Future<void> _onIncomingBytes(Uint8List raw) async {
    if (VoiceAudioFrame.isAudioFrame(raw)) {
      final audio = VoiceAudioFrame.decode(raw);
      _receivedAudioFrames++;
      await _audioEngine.playFrame(audio.audioBytes);
      return;
    }

    final signal = VoiceSignalFrame.decode(raw);
    switch (signal.type) {
      case VoicePacketType.offer:
        _activePeerId = signal.senderId;
        _activePeerName =
            (signal.body['displayName'] as String?) ?? signal.senderId;
        _callState = VoiceCallState.ringingIn;
        notifyListeners();
        break;

      case VoicePacketType.answer:
        if (_callState == VoiceCallState.ringingOut) {
          _callState = VoiceCallState.connected;
          await _startAudioStream();
          notifyListeners();
        }
        break;

      case VoicePacketType.reject:
      case VoicePacketType.hangup:
        await _cleanupCall(state: VoiceCallState.ended);
        break;

      case VoicePacketType.roomJoin:
        final name =
            (signal.body['displayName'] as String?) ?? signal.senderId;
        if (!_participants.any((p) => p.peerId == signal.senderId)) {
          _participants.add(
            VoiceRoomParticipant(
              peerId: signal.senderId,
              displayName: name,
            ),
          );
          notifyListeners();
        }
        break;

      case VoicePacketType.roomLeave:
        _participants.removeWhere((p) => p.peerId == signal.senderId);
        notifyListeners();
        break;

      case VoicePacketType.muteState:
        final muted = signal.body['muted'] as bool? ?? false;
        final idx = _participants.indexWhere((p) => p.peerId == signal.senderId);
        if (idx != -1) {
          _participants[idx] = _participants[idx].copyWith(isMuted: muted);
          notifyListeners();
        }
        break;
    }
  }

  // ---- 1-on-1 Calls ----

  Future<void> startCall({
    required String peerId,
    required String peerName,
    Channel? channel,
  }) async {
    if (channel != null) attachChannel(channel);
    _activePeerId = peerId;
    _activePeerName = peerName;
    _callState = VoiceCallState.ringingOut;
    _sentAudioFrames = 0;
    _receivedAudioFrames = 0;
    notifyListeners();

    await _sendSignal(
      VoicePacketType.offer,
      {'displayName': _identity.displayName},
    );
  }

  Future<void> acceptCall() async {
    if (_callState != VoiceCallState.ringingIn) return;
    _callState = VoiceCallState.connected;
    await _sendSignal(VoicePacketType.answer, {});
    await _startAudioStream();
    notifyListeners();
  }

  Future<void> rejectCall() async {
    if (_callState != VoiceCallState.ringingIn) return;
    await _sendSignal(VoicePacketType.reject, {});
    await _cleanupCall(state: VoiceCallState.ended);
  }

  Future<void> endCall() async {
    if (_callState == VoiceCallState.idle) return;
    await _sendSignal(VoicePacketType.hangup, {});
    await _cleanupCall(state: VoiceCallState.ended);
  }

  // ---- Voice Rooms ----

  Future<void> joinRoom({
    required String roomId,
    required String roomName,
    Channel? channel,
  }) async {
    if (channel != null) attachChannel(channel);
    _activeRoomId = roomId;
    _activeRoomName = roomName;
    _participants.clear();
    _participants.add(
      VoiceRoomParticipant(
        peerId: _identity.userId.isEmpty ? 'me' : _identity.userId,
        displayName: _identity.displayName,
        isMuted: _isMuted,
        isSpeaking: !_isMuted,
      ),
    );
    await _sendSignal(
      VoicePacketType.roomJoin,
      {'roomId': roomId, 'displayName': _identity.displayName},
    );
    await _startAudioStream();
    notifyListeners();
  }

  Future<void> leaveRoom() async {
    if (!isInRoom) return;
    await _sendSignal(VoicePacketType.roomLeave, {'roomId': _activeRoomId});
    _activeRoomId = null;
    _activeRoomName = null;
    _participants.clear();
    await _stopAudioStream();
    notifyListeners();
  }

  Future<void> toggleMute() async {
    _isMuted = !_isMuted;
    await _audioEngine.setMuted(_isMuted);
    final myId = _identity.userId.isEmpty ? 'me' : _identity.userId;
    final idx = _participants.indexWhere((p) => p.peerId == myId);
    if (idx != -1) {
      _participants[idx] = _participants[idx].copyWith(
        isMuted: _isMuted,
        isSpeaking: !_isMuted,
      );
    }
    await _sendSignal(VoicePacketType.muteState, {'muted': _isMuted});
    notifyListeners();
  }

  Future<void> toggleSpeaker() async {
    _isSpeakerOn = !_isSpeakerOn;
    await _audioEngine.setSpeaker(_isSpeakerOn);
    notifyListeners();
  }

  Future<void> _startAudioStream() async {
    await _captureSub?.cancel();
    await _audioEngine.startCapture();
    _captureSub = _audioEngine.capturedFrames.listen((frame) async {
      final chan = _channel;
      if (chan == null || chan.isClosed || _isMuted) return;
      _audioSeq++;
      _sentAudioFrames++;
      final packet = VoiceAudioFrame(
        seq: _audioSeq,
        timestampMs: DateTime.now().millisecondsSinceEpoch,
        audioBytes: frame,
      ).encode();
      try {
        await chan.send(packet);
      } catch (_) {}
    });
  }

  Future<void> _stopAudioStream() async {
    await _captureSub?.cancel();
    _captureSub = null;
    await _audioEngine.stopCapture();
  }

  Future<void> _sendSignal(
    VoicePacketType type,
    Map<String, dynamic> body,
  ) async {
    final chan = _channel;
    if (chan == null || chan.isClosed) return;
    final sender = _identity.userId.isEmpty ? 'me' : _identity.userId;
    await chan.send(
      VoiceSignalFrame(type: type, senderId: sender, body: body).encode(),
    );
  }

  Future<void> _cleanupCall({required VoiceCallState state}) async {
    await _stopAudioStream();
    _callState = state;
    _activePeerId = null;
    _activePeerName = null;
    notifyListeners();
  }

  @override
  void dispose() {
    _channelSub?.cancel();
    _captureSub?.cancel();
    _audioEngine.dispose();
    super.dispose();
  }
}
