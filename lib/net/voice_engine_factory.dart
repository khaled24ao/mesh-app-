import 'voice_transport.dart';
import 'voice_engine_factory_web.dart'
    if (dart.library.io) 'voice_engine_factory_io.dart' as impl;

/// Selects [NativeVoiceAudioEngine] on Android and [SimulatedVoiceAudioEngine]
/// on web/desktop/tests.
VoiceAudioEngine createPlatformVoiceAudioEngine() =>
    impl.createPlatformVoiceAudioEngine();
