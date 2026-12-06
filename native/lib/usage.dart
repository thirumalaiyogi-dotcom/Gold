import 'dart:math';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'api.dart';
import 'main.dart' show app;

/// App usage counts for the staff dashboard (📊 App பயன்பாடு).
/// One small record per visit: platform, logged in or not, seconds, which screens / categories were opened.
/// No name, mobile or PIN is sent; the device id is a random number kept on this phone.
class Usage {
  static String _device = '';
  static DateTime? _start;
  static final List<String> _screens = [], _cats = [];
  static AppLifecycleListener? _life;

  static Future<void> start() async {
    try {
      final sp = await SharedPreferences.getInstance();
      _device = sp.getString('usage_device') ?? '';
      if (_device.isEmpty) {
        final r = Random.secure();
        _device = List.generate(16, (_) => r.nextInt(16).toRadixString(16)).join();
        await sp.setString('usage_device', _device);
      }
    } catch (_) {}
    _begin();
    _life ??= AppLifecycleListener(
      onHide: _send, // app sent to background / tab hidden → close this visit
      onShow: _begin,
    );
  }

  static void _begin() {
    _start = DateTime.now();
    _screens.clear();
    _cats.clear();
    screen('முகப்பு');
  }

  /// A screen / tab was opened (kept in order, without repeats).
  static void screen(String name) {
    if (name.isEmpty || _screens.contains(name) || _screens.length >= 20) return;
    _screens.add(name);
  }

  /// A jewellery category was opened.
  static void cat(String name) {
    screen('நகை வகை');
    if (name.isEmpty || _cats.contains(name) || _cats.length >= 20) return;
    _cats.add(name);
  }

  static void _send() {
    final s = _start;
    if (s == null || _device.isEmpty) return;
    _start = null;
    final sec = DateTime.now().difference(s).inSeconds.clamp(0, 7200);
    if (sec < 2) return;
    final pf = kIsWeb ? 'web' : (defaultTargetPlatform == TargetPlatform.android ? 'android' : (defaultTargetPlatform == TargetPlatform.iOS ? 'ios' : 'other'));
    Api.rpc('gold_track', {
      'p': {
        'device': _device,
        'platform': pf,
        'logged_in': app.loggedIn,
        'seconds': sec,
        'screens': List<String>.from(_screens),
        'cats': List<String>.from(_cats),
      }
    }).catchError((_) => null);
  }
}
