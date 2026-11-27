import 'dart:convert';
import 'dart:typed_data';

const int kMaxVoiceSignalBytes = 16 * 1024; // 16 KB
const int kVoiceAudioTag = 0x02;

/// Opus-targeted low-bandwidth voice configuration for local mesh.
class VoiceCodecConfig {
  const VoiceCodecConfig({
    this.sampleRateHz = 16000,
    this.bitrateBps = 24000,
    this.frameDurationMs = 20,
    this.channels = 1,
  });

  final int sampleRateHz;
  final int bitrateBps;
  final int frameDurationMs;
  final int channels;

  /// Expected encoded bytes per 20ms frame at 24 kbps (~60 bytes).
  int get bytesPerFrame => (bitrateBps * frameDurationMs) ~/ (8 * 1000);
}

enum VoicePacketType {
  offer,
  answer,
  reject,
  hangup,
  roomJoin,
  roomLeave,
  muteState,
}

/// Length-prefixed JSON signaling frame for 1-on-1 calls and voice rooms.
class VoiceSignalFrame {
  const VoiceSignalFrame({
    required this.type,
    required this.senderId,
    required this.body,
  });

  final VoicePacketType type;
  final String senderId;
  final Map<String, dynamic> body;

  Uint8List encode() {
    final payload = utf8.encode(
      jsonEncode({
        't': type.name,
        'from': senderId,
        'b': body,
      }),
    );
    if (payload.length > kMaxVoiceSignalBytes) {
      throw ArgumentError(
        'VoiceSignalFrame exceeds max size (${payload.length} > $kMaxVoiceSignalBytes)',
      );
    }
    final out = Uint8List(4 + payload.length);
    final bd = ByteData.sublistView(out);
    bd.setUint32(0, payload.length, Endian.big);
    out.setRange(4, out.length, payload);
    return out;
  }

  static VoiceSignalFrame decode(Uint8List frameBytes) {
    if (frameBytes.length < 4) {
      throw const FormatException('VoiceSignalFrame too short');
    }
    final bd = ByteData.sublistView(frameBytes);
    final len = bd.getUint32(0, Endian.big);
    if (len > kMaxVoiceSignalBytes) {
      throw FormatException('VoiceSignalFrame exceeds max size: $len');
    }
    if (frameBytes.length != 4 + len) {
      throw FormatException(
        'VoiceSignalFrame length mismatch: expected ${4 + len}, got ${frameBytes.length}',
      );
    }
    final map =
        jsonDecode(utf8.decode(frameBytes.sublist(4))) as Map<String, dynamic>;
    final typeName = map['t'] as String;
    final type = VoicePacketType.values.firstWhere(
      (e) => e.name == typeName,
      orElse: () => throw FormatException('Unknown voice packet type: $typeName'),
    );
    return VoiceSignalFrame(
      type: type,
      senderId: (map['from'] as String?) ?? '',
      body: Map<String, dynamic>.from(map['b'] as Map? ?? const {}),
    );
  }
}

/// Compact zero-copy binary voice audio frame.
///
/// Wire format:
/// `[4-byte big-endian length][0x02 tag][4-byte seq][8-byte timestampMs][audio bytes]`
class VoiceAudioFrame {
  const VoiceAudioFrame({
    required this.seq,
    required this.timestampMs,
    required this.audioBytes,
  });

  final int seq;
  final int timestampMs;
  final Uint8List audioBytes;

  static bool isAudioFrame(Uint8List frameBytes) {
    return frameBytes.length > 4 && frameBytes[4] == kVoiceAudioTag;
  }

  Uint8List encode() {
    // tag(1) + seq(4) + timestampMs(8) + audioBytes
    final payloadLen = 1 + 4 + 8 + audioBytes.length;
    final out = Uint8List(4 + payloadLen);
    final bd = ByteData.sublistView(out);
    bd.setUint32(0, payloadLen, Endian.big);
    out[4] = kVoiceAudioTag;
    bd.setUint32(5, seq, Endian.big);
    bd.setInt64(9, timestampMs, Endian.big);
    out.setRange(17, out.length, audioBytes);
    return out;
  }

  static VoiceAudioFrame decode(Uint8List frameBytes) {
    if (frameBytes.length < 17) {
      throw const FormatException('VoiceAudioFrame too short');
    }
    final bd = ByteData.sublistView(frameBytes);
    final payloadLen = bd.getUint32(0, Endian.big);
    if (frameBytes[4] != kVoiceAudioTag) {
      throw const FormatException('Not a VoiceAudioFrame (bad tag)');
    }
    if (frameBytes.length != 4 + payloadLen) {
      throw FormatException(
        'VoiceAudioFrame length mismatch: expected ${4 + payloadLen}, got ${frameBytes.length}',
      );
    }
    final seq = bd.getUint32(5, Endian.big);
    final timestampMs = bd.getInt64(9, Endian.big);
    final audioBytes = Uint8List.sublistView(frameBytes, 17);
    return VoiceAudioFrame(
      seq: seq,
      timestampMs: timestampMs,
      audioBytes: audioBytes,
    );
  }
}
