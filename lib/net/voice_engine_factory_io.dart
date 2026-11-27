import 'dart:io';

import 'native_voice_engine.dart';
import 'voice_transport.dart';

VoiceAudioEngine createPlatformVoiceAudioEngine() {
  if (Platform.isAndroid) {
    return NativeVoiceAudioEngine();
  }
  return SimulatedVoiceAudioEngine();
}
