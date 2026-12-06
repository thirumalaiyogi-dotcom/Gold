import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/gestures.dart';

/// "சுப்புலட்சுமி தங்க மாளிகை, உங்களை அன்புடன் வரவேற்கிறது." — played once on the very first app open,
/// and again from கணக்கு → அமைப்புகள் → வரவேற்புக் குரல். Respects the phone's silent / vibrate mode.
/// Website: browsers block sound until the visitor touches the page, so there it plays on the first tap.
class WelcomeVoice {
  static AudioPlayer? _p;
  static bool _waiting = false;

  /// First open: play now on the phone app; on the website wait for the first touch.
  static void greet() {
    if (!kIsWeb) {
      play();
      return;
    }
    if (_waiting) return;
    _waiting = true;
    void onTap(PointerEvent e) {
      if (e is! PointerUpEvent) return;
      GestureBinding.instance.pointerRouter.removeGlobalRoute(onTap);
      _waiting = false;
      play();
    }

    GestureBinding.instance.pointerRouter.addGlobalRoute(onTap);
  }

  static Future<void> play() async {
    try {
      final p = _p ??= AudioPlayer();
      if (!kIsWeb) {
        await p.setAudioContext(AudioContextConfig(respectSilence: true, focus: AudioContextConfigFocus.mixWithOthers).build());
      }
      await p.stop();
      await p.play(AssetSource('welcome.mp3'), volume: 0.9);
    } catch (e) {
      debugPrint('welcome voice: $e');
    }
  }
}
