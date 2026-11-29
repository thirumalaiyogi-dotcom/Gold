import 'package:audioplayers/audioplayers.dart';

/// "சுப்புலட்சுமி தங்க மாளிகை, உங்களை அன்புடன் வரவேற்கிறது." — played once on the very first app open,
/// and again from கணக்கு → அமைப்புகள் → வரவேற்புக் குரல். Respects the phone's silent / vibrate mode.
class WelcomeVoice {
  static AudioPlayer? _p;
  static Future<void> play() async {
    try {
      final p = _p ??= AudioPlayer();
      await p.setAudioContext(AudioContextConfig(respectSilence: true, focus: AudioContextConfigFocus.mixWithOthers).build());
      await p.stop();
      await p.play(AssetSource('welcome.mp3'), volume: 0.9);
    } catch (_) {}
  }
}
