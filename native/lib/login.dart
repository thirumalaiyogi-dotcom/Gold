import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'api.dart';
import 'bio.dart';
import 'home.dart';
import 'links.dart';
import 'main.dart';
import 'ui.dart';

/// The mobile number is remembered after the first successful login (like the website),
/// so next time only the mPIN is asked. "எண் மாற்ற" on the mPIN page changes it.
class SavedMobile {
  static Future<String?> get() async {
    try {
      final m = (await SharedPreferences.getInstance()).getString('mobile');
      return (m != null && RegExp(r'^[6-9]\d{9}$').hasMatch(m)) ? m : null;
    } catch (_) {
      return null;
    }
  }

  static Future<void> set(String m) async {
    try {
      await (await SharedPreferences.getInstance()).setString('mobile', m);
    } catch (_) {}
  }

  static Future<void> clear() async {
    try {
      await (await SharedPreferences.getInstance()).remove('mobile');
    } catch (_) {}
  }
}

/// Opens the mPIN page directly when a number is remembered, else the mobile page.
Future<void> openPassbookLogin(BuildContext context) async {
  final m = await SavedMobile.get();
  if (!context.mounted) return;
  Navigator.of(context).push(MaterialPageRoute(builder: (_) => m != null ? PinScreen(mobile: m) : const MobileScreen()));
}

/// 2026-12-21 redesign (design image 03-welcome): velvet top with the coin and gold name,
/// ivory page with the greeting and two big choice cards, grandmother Kamatchi waving at the bottom.
class WelcomeScreen extends StatelessWidget {
  const WelcomeScreen({super.key});
  // 2026-12-26 Gen-Z (design 03-Welcome): gold page, logo with a hard shadow, big greeting,
  // two big outlined cards, grandmother waving at the bottom-right, a few sparkles.
  @override
  Widget build(BuildContext context) {
    final mq = MediaQuery.of(context);
    final w = mq.size.width, h = mq.size.height;
    final showGran = h >= 690;
    final granW = (w * .58).clamp(180.0, 250.0);

    Widget option({required Widget icon, required String title, required String pill, required bool primary, required VoidCallback onTap}) => GestureDetector(
          onTap: () {
            tapFeel();
            onTap();
          },
          child: Semantics(
            button: true,
            label: title.replaceAll('\n', ' '),
            child: Padding(
              padding: const EdgeInsets.only(right: 6, bottom: 6),
              child: Container(
                constraints: const BoxConstraints(minHeight: 140),
                padding: const EdgeInsets.fromLTRB(16, 14, 14, 14),
                decoration: gzBox(color: primary ? C.navy : C.ivory, shadowColor: primary ? C.edge : C.navy),
                child: Row(children: [
                  SizedBox(width: 76, child: Center(child: icon)),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [
                      FittedBox(fit: BoxFit.scaleDown, alignment: Alignment.centerLeft, child: Text(title, style: serif(primary ? 24 : 22, color: primary ? C.ivory : C.navy, weight: FontWeight.w800, height: 1.4))),
                      const SizedBox(height: 10),
                      Container(
                        padding: const EdgeInsets.fromLTRB(13, 3, 13, 2),
                        decoration: BoxDecoration(color: primary ? C.lemon : C.mint, borderRadius: BorderRadius.circular(18), border: Border.all(color: C.edge, width: 2)),
                        child: FittedBox(fit: BoxFit.scaleDown, child: Text(pill, maxLines: 1, style: sans(15, color: primary ? C.navy : C.edge, weight: FontWeight.w700))),
                      ),
                    ]),
                  ),
                ]),
              ),
            ),
          ),
        );

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.dark.copyWith(statusBarColor: Colors.transparent),
      child: Scaffold(
        backgroundColor: C.page,
        body: Stack(children: [
          const Positioned(left: 22, top: 70, child: GzSparkle(size: 40)),
          const Positioned(right: 26, top: 46, child: GzSparkle(size: 30, color: C.ivory)),
          if (showGran) const Positioned(left: 28, bottom: 120, child: GzSparkle(size: 34, color: C.ivory)),
          if (showGran)
            Positioned(
              right: 0,
              bottom: 0,
              width: granW,
              child: Container(
                decoration: const BoxDecoration(color: C.lemon, shape: BoxShape.circle, border: Border.fromBorderSide(BorderSide(color: C.edge, width: 2.5))),
                transform: Matrix4.translationValues(granW * .12, granW * .22, 0),
                child: AspectRatio(aspectRatio: 1, child: Image.asset('assets/cast/kamatchi_wave.webp', fit: BoxFit.contain, alignment: Alignment.bottomCenter, filterQuality: FilterQuality.medium)),
              ),
            ),
          SafeArea(
            child: ListView(padding: EdgeInsets.fromLTRB(16, 18, 16, showGran ? granW * .8 : 24), children: [
              Center(
                child: Hero(
                  tag: 'logo',
                  child: Stack(children: [
                    Transform.translate(offset: const Offset(5, 5), child: Image.asset('assets/logo.png', width: math.min(w * .56, 230), color: C.edge, colorBlendMode: BlendMode.srcIn)),
                    Image.asset('assets/logo.png', width: math.min(w * .56, 230), filterQuality: FilterQuality.high),
                  ]),
                ),
              ),
              const SizedBox(height: 18),
              Center(child: FittedBox(fit: BoxFit.scaleDown, child: Text('வணக்கம்.. வருக!', maxLines: 1, style: serif(36, color: C.navy, weight: FontWeight.w800, height: 1.4)))),
              const SizedBox(height: 16),
              option(
                icon: Image.asset('assets/lock_gold.webp', height: 70),
                title: 'என் சேமிப்பு\n(Passbook)',
                pill: 'மொபைல் எண் + mPIN',
                primary: true,
                onTap: () => openPassbookLogin(context),
              ),
              const SizedBox(height: 18),
              option(
                icon: const Icon(Icons.diamond_rounded, size: 64, color: C.navy),
                title: 'திட்டங்கள் &\nடிசைன்கள் பார்க்க',
                pill: 'Login தேவையில்லை',
                primary: false,
                onTap: () => Navigator.of(context).pushAndRemoveUntil(MaterialPageRoute(builder: (_) => const MainShell()), (_) => false),
              ),
            ]),
          ),
        ]),
      ),
    );
  }
}

Path _bowPath(Size s, {double bow = 26}) => Path()
  ..moveTo(0, 0)
  ..lineTo(s.width, 0)
  ..lineTo(s.width, s.height - bow)
  ..quadraticBezierTo(s.width / 2, s.height + bow * .6, 0, s.height - bow)
  ..close();

class _BowClip extends CustomClipper<Path> {
  @override
  Path getClip(Size size) => _bowPath(size);
  @override
  bool shouldReclip(covariant CustomClipper<Path> oldClipper) => false;
}

class _BowEdge extends CustomPainter {
  @override
  void paint(Canvas canvas, Size s) {
    canvas.drawShadow(_bowPath(s), Colors.black, 6, false);
    const bow = 26.0;
    final edge = Path()
      ..moveTo(0, s.height - bow)
      ..quadraticBezierTo(s.width / 2, s.height + bow * .6, s.width, s.height - bow);
    // painted after the child via foregroundPainter-like order: CustomPaint paints before child, so draw the rim slightly below
    canvas.save();
    canvas.translate(0, 2);
    canvas.drawPath(
        edge,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 4
          ..shader = const LinearGradient(colors: [Color(0xFFB98A3C), Color(0xFFF1DCA4), Color(0xFFB98A3C)]).createShader(Offset.zero & s));
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

/// Maroon wave with a gold top line along the bottom of the welcome page.
class _BottomWave extends CustomPainter {
  const _BottomWave();
  @override
  void paint(Canvas canvas, Size s) {
    final p = Path()
      ..moveTo(0, s.height * .45)
      ..quadraticBezierTo(s.width * .45, -s.height * .15, s.width, s.height * .35)
      ..lineTo(s.width, s.height)
      ..lineTo(0, s.height)
      ..close();
    canvas.drawPath(p, Paint()..shader = const LinearGradient(colors: [C.navy2, C.navy]).createShader(Offset.zero & s));
    final edge = Path()
      ..moveTo(0, s.height * .45)
      ..quadraticBezierTo(s.width * .45, -s.height * .15, s.width, s.height * .35);
    canvas.drawPath(
        edge,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 3
          ..shader = const LinearGradient(colors: [Color(0xFFB98A3C), Color(0xFFF1DCA4), Color(0xFFB98A3C)]).createShader(Offset.zero & s));
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

/// 2026-12-21 redesign (design image 04-login): plain ivory page, ONE simple header
/// (back arrow + centred maroon title + lotus), no logo bar.
class _PadPage extends StatelessWidget {
  const _PadPage({required this.title, required this.onBack, required this.children});
  final String title;
  final VoidCallback onBack;
  final List<Widget> children;
  @override
  Widget build(BuildContext context) => AnnotatedRegion<SystemUiOverlayStyle>(
        value: SystemUiOverlayStyle.dark.copyWith(statusBarColor: Colors.transparent),
        child: Scaffold(
          backgroundColor: C.page,
          body: SafeArea(
            child: LayoutBuilder(
              builder: (context, box) => SingleChildScrollView(
                child: ConstrainedBox(
                  constraints: BoxConstraints(minHeight: box.maxHeight),
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(16, 10, 16, 14),
                    child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                      // 2026-12-26 Gen-Z header: round back button + big title on the left
                      Row(children: [
                        GzBack(onTap: onBack),
                        const SizedBox(width: 14),
                        Expanded(child: FittedBox(fit: BoxFit.scaleDown, alignment: Alignment.centerLeft, child: Text(title, maxLines: 1, style: serif(30, color: C.navy, weight: FontWeight.w800, height: 1.4)))),
                      ]),
                      const SizedBox(height: 16),
                      ...children,
                    ]),
                  ),
                ),
              ),
            ),
          ),
        ),
      );
}

/// Cream field with a maroon phone icon and the number (design image 04-login).
class _PhoneBox extends StatelessWidget {
  const _PhoneBox(this.text, {this.hint = false, this.onEdit});
  final String text;
  final bool hint;
  final VoidCallback? onEdit;
  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(right: 6, bottom: 6),
        child: Container(
          height: 70,
          padding: const EdgeInsets.fromLTRB(20, 0, 10, 0),
          decoration: gzBox(),
          child: Row(children: [
            Expanded(
              child: FittedBox(
                fit: BoxFit.scaleDown,
                alignment: Alignment.centerLeft,
                child: Text(text, maxLines: 1, style: hint ? sans(18, color: C.mute, weight: FontWeight.w700) : serif(25, color: C.navy, weight: FontWeight.w800).copyWith(letterSpacing: .5)),
              ),
            ),
            if (onEdit != null)
              GestureDetector(
                onTap: () {
                  tapFeel();
                  onEdit!();
                },
                child: Semantics(
                  button: true,
                  label: 'எண் மாற்ற',
                  child: Container(
                    width: 46,
                    height: 46,
                    decoration: BoxDecoration(color: C.lemon, shape: BoxShape.circle, border: Border.all(color: C.edge, width: 2.5)),
                    child: const Icon(Icons.edit_rounded, size: 22, color: C.navy),
                  ),
                ),
              ),
          ]),
        ),
      );
}

/// Big maroon pill with a gold rim (design: "தொடரவும்").
class _BigPill extends StatelessWidget {
  const _BigPill(this.label, {required this.onTap, this.busy = false, this.enabled = true});
  final String label;
  final VoidCallback onTap;
  final bool busy, enabled;
  @override
  Widget build(BuildContext context) => AnimatedOpacity(
        duration: const Duration(milliseconds: 200),
        opacity: enabled ? 1 : .8,
        child: PrimaryButton(label, busy: busy, onTap: onTap),
      );
}

/// Cream pill with gold rim, an icon, a thin gold divider and the label (design: Activation code).
class _CreamPill extends StatelessWidget {
  const _CreamPill(this.label, {required this.icon, required this.onTap});
  final String label;
  final IconData icon;
  final VoidCallback onTap;
  @override
  Widget build(BuildContext context) => GzPress(
        onTap: onTap,
        color: C.ivory,
        shadowColor: C.navy,
        shadow: 4,
        radius: 22,
        height: 56,
        padding: const EdgeInsets.symmetric(horizontal: 16),
        semantics: label,
        child: Row(children: [
          Icon(icon, size: 24, color: C.navy),
          const SizedBox(width: 10),
          Expanded(child: FittedBox(fit: BoxFit.scaleDown, alignment: Alignment.centerLeft, child: Text(label, style: sans(16, color: C.navy, weight: FontWeight.w700)))),
        ]),
      );
}

class _Dots extends StatelessWidget {
  const _Dots(this.filled, {this.count = 6});
  final int filled, count;
  @override
  Widget build(BuildContext context) => Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: List.generate(
          count,
          (i) => AnimatedContainer(
            duration: const Duration(milliseconds: 140),
            margin: const EdgeInsets.symmetric(horizontal: 8),
            width: 28,
            height: 28,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: i < filled ? C.pink : C.ivory,
              border: Border.all(color: C.edge, width: 2.5),
            ),
          ),
        ),
      );
}

class MobileScreen extends StatefulWidget {
  const MobileScreen({super.key});
  @override
  State<MobileScreen> createState() => _MobileScreenState();
}

class _MobileScreenState extends State<MobileScreen> {
  String v = '';
  String err = '';
  int shake = 0;

  void _key(String k) {
    setState(() {
      err = '';
      if (k == 'del') {
        if (v.isNotEmpty) v = v.substring(0, v.length - 1);
      } else if (v.length < 10) {
        v += k;
      }
    });
  }

  bool busy = false;
  Future<void> _next() async {
    if (busy) return;
    if (!RegExp(r'^[6-9]\d{9}$').hasMatch(v)) {
      HapticFeedback.heavyImpact();
      setState(() {
        err = 'சரியான 10 இலக்க மொபைல் எண்ணை உள்ளிடவும்';
        shake++;
      });
      return;
    }
    setState(() => busy = true);
    bool? ok;
    try {
      ok = await Api.mobileOk(v);
    } catch (_) {
      ok = null; // network problem: let the mPIN step decide
    }
    if (!mounted) return;
    setState(() => busy = false);
    if (ok == false) {
      HapticFeedback.heavyImpact();
      setState(() {
        err = 'இந்த எண் பதிவு செய்யப்படவில்லை. கடையில் கொடுத்த மொபைல் எண்ணை உள்ளிடவும்.';
        shake++;
      });
      return;
    }
    Navigator.of(context).push(MaterialPageRoute(builder: (_) => PinScreen(mobile: v)));
  }

  @override
  Widget build(BuildContext context) {
    final shown = v.isEmpty ? 'கடையில் கொடுத்த 10 இலக்க எண்' : '+91 ${v.length > 5 ? '${v.substring(0, 5)} ${v.substring(5)}' : v}';
    return _PadPage(
      title: 'உள்ளே நுழைய',
      onBack: () => Navigator.of(context).pop(),
      children: [
        Shake(trigger: shake, child: _PhoneBox(shown, hint: v.isEmpty)),
        _ErrLine(err),
        const SizedBox(height: 4),
        KeyPad(onKey: _key),
        const SizedBox(height: 18),
        _BigPill('தொடரவும்', busy: busy, enabled: v.length == 10, onTap: _next),
        const SizedBox(height: 14),
        // first-time customers: straight to "Activation code + new mPIN" (code comes on the shop's WhatsApp receipt)
        _CreamPill('முதல் முறையா? Activation code போட', icon: Icons.vpn_key, onTap: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => CreatePinScreen(mobile: v)))),
      ],
    );
  }
}

class PinScreen extends StatefulWidget {
  const PinScreen({super.key, required this.mobile, this.fromBoot = false});
  final String mobile;
  /// Opened straight from the splash (GPay-style unlock): back goes to the welcome page.
  final bool fromBoot;
  @override
  State<PinScreen> createState() => _PinScreenState();
}

class _PinScreenState extends State<PinScreen> {
  String v = '';
  String err = '';
  int shake = 0;
  bool busy = false;

  bool bio = false;

  @override
  void initState() {
    super.initState();
    Bio.enabledFor(widget.mobile).then((on) {
      if (!mounted || !on) return;
      setState(() => bio = true);
      _bio(); // open the fingerprint prompt straight away
    });
  }

  Future<void> _bio() async {
    if (busy) return;
    final p = await Bio.unlock(widget.mobile);
    if (p == null || !mounted) return;
    setState(() => v = p);
    await _login(viaBio: true);
  }

  Future<void> _key(String k) async {
    if (busy) return;
    if (k == 'bio') {
      _bio();
      return;
    }
    setState(() {
      err = '';
      if (k == 'del') {
        if (v.isNotEmpty) v = v.substring(0, v.length - 1);
      } else if (v.length < 6) {
        v += k;
      }
    });
    if (v.length == 6) await _login();
  }

  Future<void> _login({bool viaBio = false}) async {
    {
      setState(() => busy = true);
      Map<String, dynamic>? d;
      String? fail;
      try {
        d = await Api.login(widget.mobile, v);
      } catch (_) {
        fail = 'இணைய இணைப்பை சரிபார்த்து மறுபடி முயற்சிக்கவும்.';
      }
      if (!mounted) return;
      if (fail == null && d != null && d['locked'] == true) {
        fail = 'பல தவறான முயற்சிகள். ${d['minutes'] ?? ''} நிமிடம் கழித்து முயற்சிக்கவும்.';
      } else if (fail == null && d != null && d['locked_otp'] == true) {
        fail = '5 முறை தவறு. mPIN பூட்டப்பட்டது. "mPIN மறந்துவிட்டீர்களா?" வழியாக புது mPIN வைங்க.';
      } else if (fail == null && (d == null || d['wrong'] == true || d['name'] == null)) {
        final left = d?['left'];
        fail = left is num ? 'mPIN தவறு. இன்னும் $left முயற்சி மட்டும்.' : 'மொபைல் எண் / mPIN தவறு.';
      }
      if (fail == null && d != null) {
        HapticFeedback.mediumImpact();
        app.login(widget.mobile, v, d);
        SavedMobile.set(widget.mobile);
        if (!viaBio) await Bio.offer(context, widget.mobile, v);
        if (!mounted) return;
        Navigator.of(context).pushAndRemoveUntil(
          PageRouteBuilder(
            transitionDuration: const Duration(milliseconds: 450),
            pageBuilder: (_, __, ___) => const IvoryBg(child: MainShell()),
            transitionsBuilder: (_, a, __, child) => FadeTransition(opacity: a, child: child),
          ),
          (_) => false,
        );
      } else {
        HapticFeedback.heavyImpact();
        if (viaBio && d != null && (d['wrong'] == true || d['locked_otp'] == true)) {
          // stored mPIN no longer matches (changed elsewhere): forget it, ask for the mPIN
          await Bio.disable();
          bio = false;
          fail = 'உங்கள் mPIN மாற்றப்பட்டுள்ளது. புதிய mPIN-ஐ உள்ளிடவும்; பிறகு கைரேகையை மீண்டும் இயக்கலாம்.';
        }
        if (!mounted) return;
        setState(() {
          busy = false;
          v = '';
          err = fail ?? 'mPIN தவறு';
          shake++;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final m = widget.mobile;
    return _PadPage(
      title: 'உள்ளே நுழைய',
      onBack: widget.fromBoot
          ? () => Navigator.of(context).pushReplacement(MaterialPageRoute(builder: (_) => const WelcomeScreen()))
          : () => Navigator.of(context).pop(),
      children: [
        _PhoneBox('+91 ••••• •${m.substring(m.length - 4)}', onEdit: () {
          SavedMobile.clear();
          Navigator.of(context).pushReplacement(MaterialPageRoute(builder: (_) => const MobileScreen()));
        }),
        const SizedBox(height: 20),
        Shake(trigger: shake, child: _Dots(v.length)),
        _ErrLine(err.isEmpty && bio ? 'கைரேகை / phone lock அல்லது 6 இலக்க mPIN' : err),
        KeyPad(onKey: _key, bio: bio),
        const SizedBox(height: 18),
        _BigPill('தொடரவும்', busy: busy, enabled: v.length == 6, onTap: () {
          if (v.length == 6) _login();
        }),
        const SizedBox(height: 14),
        _CreamPill('முதல் முறையா? Activation code போட', icon: Icons.vpn_key, onTap: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => CreatePinScreen(mobile: m)))),
        const SizedBox(height: 6),
        Center(
          child: TextButton(
            onPressed: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => EmailOtpScreen(mobile: widget.mobile))),
            child: Text('mPIN மறந்துவிட்டேன்', style: serif(18, color: C.navy, weight: FontWeight.w600).copyWith(decoration: TextDecoration.underline, decorationColor: C.navy)),
          ),
        ),
      ],
    );
  }
}

class CreatePinScreen extends StatefulWidget {
  const CreatePinScreen({super.key, required this.mobile});
  final String mobile;
  @override
  State<CreatePinScreen> createState() => _CreatePinScreenState();
}

class _CreatePinScreenState extends State<CreatePinScreen> {
  late final _m = TextEditingController(text: widget.mobile);
  final _c = TextEditingController();
  final _p1 = TextEditingController();
  final _p2 = TextEditingController();
  String err = '';

  @override
  void dispose() {
    for (final c in [_m, _c, _p1, _p2]) {
      c.dispose();
    }
    super.dispose();
  }


  Widget _field(String label, TextEditingController c, {int max = 6, bool secret = false, bool focus = false, bool paste = false}) => Padding(
        padding: const EdgeInsets.only(bottom: 14),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(label, style: sans(14, color: C.navy, weight: FontWeight.w700)),
          const SizedBox(height: 6),
          DigitField(controller: c, max: max, secret: secret, focus: focus, paste: paste),
        ]),
      );

  bool busy = false;
  Future<void> _save() async {
    if (busy) return;
    String? e;
    if (!RegExp(r'^[6-9]\d{9}$').hasMatch(_m.text)) {
      e = 'சரியான மொபைல் எண்ணை உள்ளிடவும்';
    } else if (_c.text.length != 6) {
      e = '6 இலக்க Activation code-ஐ உள்ளிடவும்';
    } else if (_p1.text.length != 6) {
      e = '6 இலக்க mPIN-ஐ உள்ளிடவும்';
    } else if (_p1.text != _p2.text) {
      e = 'இரண்டு mPIN-களும் பொருந்தவில்லை';
    }
    if (e != null) {
      HapticFeedback.heavyImpact();
      setState(() => err = e!);
      return;
    }
    setState(() {
      busy = true;
      err = '';
    });
    Map<String, dynamic>? r;
    try {
      r = await Api.activate(_m.text, _c.text, _p1.text);
    } catch (_) {
      if (mounted) setState(() => err = 'இணைய இணைப்பை சரிபார்த்து மறுபடி முயற்சிக்கவும்.');
    }
    if (!mounted) return;
    if (r != null && r['locked'] == true) {
      setState(() => err = 'பல தவறான முயற்சிகள். ${r!['minutes'] ?? ''} நிமிடம் கழித்து முயற்சிக்கவும்.');
    } else if (r == null || r['ok'] != true) {
      if (err.isEmpty) setState(() => err = 'மொபைல் / code தவறு. கடையை தொடர்பு கொள்ளுங்க.');
    } else {
      HapticFeedback.mediumImpact();
      try {
        final d = await Api.login(_m.text, _p1.text);
        if (!mounted) return;
        if (d != null && d['name'] != null) {
          Bio.disable();
          app.login(_m.text, _p1.text, d);
          Navigator.of(context).pushAndRemoveUntil(MaterialPageRoute(builder: (_) => const MainShell()), (_) => false);
          return;
        }
      } catch (_) {}
      if (!mounted) return;
      showNote(context, 'mPIN அமைக்கப்பட்டது ✓ இப்போது உள்நுழையலாம்');
      Navigator.of(context).pop();
    }
    if (mounted) setState(() => busy = false);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        backgroundColor: C.ivory,
        surfaceTintColor: C.ivory,
        foregroundColor: C.navy,
        title: Text('புது mPIN உருவாக்க', style: serif(19)),
      ),
      body: ListView(padding: EdgeInsets.fromLTRB(20, 4, 20, 30 + MediaQuery.of(context).viewPadding.bottom), children: [
        Center(child: Image.asset('assets/logo.png', height: 70)),
        const SizedBox(height: 14),
        Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(color: const Color(0xFFFFF7E0), borderRadius: BorderRadius.circular(12), border: Border.all(color: const Color(0xFFE7D49B))),
          child: Text('கடையில முதல் தவணை கட்டும்போது WhatsApp ரசீதுல 6 இலக்க Activation code வரும். உங்க மொபைல் எண்ணும் அந்த code-ம் போட்டு, உங்க சொந்த 6 இலக்க mPIN வைங்க.',
              style: sans(13.5, color: const Color(0xFF5A4410), height: 1.6)),
        ),
        const SizedBox(height: 16),
        _field('மொபைல் எண்*', _m, max: 10),
        _field('Activation code*', _c, focus: true),
        _field('புது 6 இலக்க mPIN*', _p1, secret: true),
        _field('mPIN மறுபடி*', _p2, secret: true),
        if (err.isNotEmpty) Padding(padding: const EdgeInsets.only(bottom: 10), child: Text(err, style: sans(13.5, color: C.red))),
        PrimaryButton(busy ? 'சரிபார்க்கிறது…' : 'mPIN அமை', busy: busy, onTap: _save),
        const SizedBox(height: 14),
        OutlineBtn('Activation code இல்லையா? OTP பெற', icon: Icons.sms_outlined, onTap: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => EmailOtpScreen(mobile: _m.text)))),
        const SizedBox(height: 14),
        Text('Code கிடைக்கவில்லையா? இங்கே கேட்கலாம்:', textAlign: TextAlign.center, style: sans(13.5, color: C.mute)),
        const SizedBox(height: 8),
        Row(children: [
          Expanded(child: OutlineBtn('WhatsApp-ல் கேட்க', icon: Icons.chat_outlined, onTap: () => whatsApp(context, 'வணக்கம், எனக்கு Activation code கிடைக்கவில்லை. புதிய code அனுப்பவும்.\nமொபைல் எண்: ${_m.text}'))),
          const SizedBox(width: 10),
          Expanded(child: OutlineBtn('கடைக்கு அழை', icon: Icons.call_outlined, onTap: () => callShop(context))),
        ]),
      ]),
    );
  }
}


/// mPIN மறந்தால் / Activation code இல்லையென்றால்: பதிவில் உள்ள email-க்கு OTP → புது mPIN.
class EmailOtpScreen extends StatefulWidget {
  const EmailOtpScreen({super.key, required this.mobile});
  final String mobile;
  @override
  State<EmailOtpScreen> createState() => _EmailOtpScreenState();
}

class _EmailOtpScreenState extends State<EmailOtpScreen> {
  // Gmail-ல் OTP-ஐ copy செய்து App-க்கு திரும்பி வந்தா, தானா நிரப்பும்.
  late final AppLifecycleListener _life = AppLifecycleListener(onResume: () async {
    if (!sent || _c.text.isNotEmpty) return;
    final code = await clipCode();
    if (code != null && mounted) {
      setState(() => _c.text = code);
      showNote(context, 'OTP தானா நிரப்பப்பட்டது ✓');
    }
  });
  @override
  void initState() {
    super.initState();
    _life;
  }

  late final _m = TextEditingController(text: widget.mobile);
  final _c = TextEditingController();
  final _p1 = TextEditingController();
  final _p2 = TextEditingController();
  String err = '', to = '', via = '';
  bool busy = false, sent = false;
  DateTime _next = DateTime(2000);

  @override
  void dispose() {
    _life.dispose();
    for (final c in [_m, _c, _p1, _p2]) {
      c.dispose();
    }
    super.dispose();
  }

  String _msg(String? e) {
    switch (e) {
      case 'nomatch':
        return 'இந்த மொபைல் எண் பதிவு செய்யப்படவில்லை. கடையைத் தொடர்பு கொள்ளவும்.';
      case 'noemail':
        return 'உங்க பதிவில் Email இல்ல. கடையில் Email சேர்க்கச் சொல்லுங்க, அல்லது கீழே WhatsApp-ல் Activation code கேளுங்க.';
      case 'not_ready':
        return 'Email OTP தற்போது கிடைக்கவில்லை. கீழே WhatsApp மூலம் Activation code கேட்கலாம்.';
      case 'wait':
        return '1 நிமிடம் கழித்து மறுபடி அனுப்பலாம்.';
      case 'too_many':
        return 'இன்றைக்கான OTP வரம்பு முடிந்தது. நாளை முயற்சிக்கவும் அல்லது கடையை அணுகவும்.';
      case 'expired':
        return 'OTP காலாவதியானது. புதிய OTP பெறவும்.';
      case 'code_invalid':
        return 'OTP தவறு. வந்த 6 இலக்க எண்ணைச் சரியாக உள்ளிடவும்.';
      case 'code_max_attempts_exceeded':
        return 'நிறைய தவறான முயற்சி. மறுபடி OTP அனுப்புங்க.';
      case 'net':
        return 'இணைய இணைப்பை சரிபார்த்து மறுபடி முயற்சிக்கவும்.';
      default:
        return 'தற்போது இயலவில்லை. சிறிது நேரம் கழித்து முயற்சிக்கவும்.${e == null ? '' : ' ($e)'}';
    }
  }

  Future<void> _send() async {
    if (busy) return;
    if (!RegExp(r'^[6-9]\d{9}$').hasMatch(_m.text)) {
      HapticFeedback.heavyImpact();
      setState(() => err = 'சரியான 10 இலக்க மொபைல் எண்ணை உள்ளிடவும்');
      return;
    }
    final left = _next.difference(DateTime.now()).inSeconds;
    if (left > 0) {
      setState(() => err = '$left வினாடி கழித்து மறுபடி அனுப்பலாம்');
      return;
    }
    setState(() {
      busy = true;
      err = '';
    });
    final d = await Api.emailOtp({'action': 'send', 'mobile': _m.text});
    if (!mounted) return;
    setState(() {
      busy = false;
      if (d['ok'] == true) {
        sent = true;
        to = '${d['to'] ?? ''}';
        via = '${d['via'] ?? 'email'}';
        _next = DateTime.now().add(const Duration(seconds: 60));
        _c.clear();
      } else {
        err = _msg(d['err'] as String?);
      }
    });
    if (d['ok'] != true) HapticFeedback.heavyImpact();
  }

  Future<void> _save() async {
    if (busy) return;
    String? e;
    if (_c.text.length != 6) {
      e = '6 இலக்க OTP-ஐ உள்ளிடவும்';
    } else if (_p1.text.length != 6) {
      e = '6 இலக்க mPIN-ஐ உள்ளிடவும்';
    } else if (_p1.text != _p2.text) {
      e = 'இரண்டு mPIN-களும் பொருந்தவில்லை';
    }
    if (e != null) {
      HapticFeedback.heavyImpact();
      setState(() => err = e!);
      return;
    }
    setState(() {
      busy = true;
      err = '';
    });
    final d = await Api.emailOtp({'action': 'set', 'mobile': _m.text, 'code': _c.text, 'pin': _p1.text});
    if (!mounted) return;
    if (d['ok'] != true) {
      HapticFeedback.heavyImpact();
      setState(() {
        busy = false;
        err = _msg(d['err'] as String?);
      });
      return;
    }
    HapticFeedback.mediumImpact();
    try {
      final l = await Api.login(_m.text, _p1.text);
      if (!mounted) return;
      if (l != null && l['name'] != null) {
        Bio.disable();
        app.login(_m.text, _p1.text, l);
        Navigator.of(context).pushAndRemoveUntil(MaterialPageRoute(builder: (_) => const MainShell()), (_) => false);
        return;
      }
    } catch (_) {}
    if (!mounted) return;
    showNote(context, 'புதிய mPIN அமைக்கப்பட்டது ✓ இப்போது உள்நுழையலாம்');
    Navigator.of(context).pop();
  }

  Widget _field(String label, TextEditingController c, {int max = 6, bool secret = false, bool focus = false, bool paste = false}) => Padding(
        padding: const EdgeInsets.only(bottom: 14),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(label, style: sans(14, color: C.navy, weight: FontWeight.w700)),
          const SizedBox(height: 6),
          DigitField(controller: c, max: max, secret: secret, focus: focus, paste: paste),
        ]),
      );

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        backgroundColor: C.ivory,
        surfaceTintColor: C.ivory,
        foregroundColor: C.navy,
        title: Text('OTP மூலம் mPIN', style: serif(19)),
      ),
      body: ListView(padding: EdgeInsets.fromLTRB(20, 4, 20, 30 + MediaQuery.of(context).viewPadding.bottom), children: [
        Center(child: Image.asset('assets/lock.png', height: 58)),
        const SizedBox(height: 12),
        Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(color: const Color(0xFFFFF7E0), borderRadius: BorderRadius.circular(12), border: Border.all(color: const Color(0xFFE7D49B))),
          child: Text(
              sent
                  ? (via == 'wa'
                      ? 'OTP உங்க WhatsApp-க்கு அனுப்பியாச்சு: $to\nWhatsApp-ல் "Copy code" அழுத்தி இங்கே வந்தா தானா நிரப்பும். 10 நிமிடம் மட்டும் செல்லும்.'
                      : 'OTP அனுப்பியாச்சு: $to\nInbox-ல் வரலைன்னா Spam / Promotions folder-லயும் பாருங்க. 10 நிமிடம் மட்டும் செல்லும்.')
                  : 'உங்க WhatsApp அல்லது கடையில் பதிவு செய்த Email-க்கு 6 இலக்க OTP அனுப்புவோம். அதை போட்டு உங்க சொந்த 6 இலக்க mPIN வைக்கலாம்.',
              style: sans(13.5, color: const Color(0xFF5A4410), height: 1.6)),
        ),
        const SizedBox(height: 16),
        _field('மொபைல் எண்*', _m, max: 10),
        if (!sent) ...[
          if (err.isNotEmpty) Padding(padding: const EdgeInsets.only(bottom: 10), child: Text(err, style: sans(13.5, color: C.red))),
          PrimaryButton(busy ? 'அனுப்புகிறது…' : 'OTP அனுப்பு', busy: busy, onTap: _send),
        ] else ...[
          _field(via == 'wa' ? 'WhatsApp-ல் வந்த OTP*' : 'Email-ல் வந்த OTP*', _c, focus: true, paste: true),
          _field('புது 6 இலக்க mPIN*', _p1, secret: true),
          _field('mPIN மறுபடி*', _p2, secret: true),
          if (err.isNotEmpty) Padding(padding: const EdgeInsets.only(bottom: 10), child: Text(err, style: sans(13.5, color: C.red))),
          PrimaryButton(busy ? 'சரிபார்க்கிறது…' : 'mPIN அமை', busy: busy, onTap: _save),
          Center(
            child: TextButton(
              onPressed: busy ? null : _send,
              child: Text('OTP கிடைக்கவில்லையா? மீண்டும் அனுப்பு', style: sans(14, color: C.navy, weight: FontWeight.w700)),
            ),
          ),
        ],
        const SizedBox(height: 14),
        Text('Email இல்லையா? Activation code இங்கேயே கேளுங்க:', textAlign: TextAlign.center, style: sans(13.5, color: C.mute)),
        const SizedBox(height: 8),
        Row(children: [
          Expanded(child: OutlineBtn('WhatsApp-ல் கேட்க', icon: Icons.chat_outlined, onTap: () => whatsApp(context, 'வணக்கம், என் mPIN மறந்துட்டேன் / Activation code வேண்டும்.\nமொபைல் எண்: ${_m.text}'))),
          const SizedBox(width: 10),
          Expanded(child: OutlineBtn('கடைக்கு அழை', icon: Icons.call_outlined, onTap: () => callShop(context))),
        ]),
      ]),
    );
  }
}

/// Clipboard-ல் 6 இலக்க எண் இருந்தா அதை தரும் (Email-ல் இருந்து copy செய்த OTP).
Future<String?> clipCode() async {
  try {
    final d = await Clipboard.getData(Clipboard.kTextPlain);
    final m = RegExp(r'(?<!\d)(\d{6})(?!\d)').firstMatch(d?.text ?? '');
    return m?.group(1);
  } catch (_) {
    return null;
  }
}

/// எண் மட்டும் field: PIN-க்கு கண் (காட்ட / மறைக்க), OTP-க்கு Paste.
class DigitField extends StatefulWidget {
  const DigitField({super.key, required this.controller, this.max = 6, this.secret = false, this.focus = false, this.paste = false});
  final TextEditingController controller;
  final int max;
  final bool secret, focus, paste;
  @override
  State<DigitField> createState() => _DigitFieldState();
}

class _DigitFieldState extends State<DigitField> {
  bool hide = true;
  @override
  Widget build(BuildContext context) {
    Widget? suffix;
    if (widget.secret) {
      suffix = IconButton(
        tooltip: hide ? 'காட்டு' : 'மறை',
        icon: Icon(hide ? Icons.visibility_outlined : Icons.visibility_off_outlined, color: C.navy),
        onPressed: () => setState(() => hide = !hide),
      );
    } else if (widget.paste) {
      suffix = TextButton.icon(
        onPressed: () async {
          final code = await clipCode();
          if (!mounted) return;
          if (code != null) {
            widget.controller.text = code;
          } else {
            showNote(context, 'Copy செய்த OTP இல்லை. Email-ல் உள்ள OTP-ஐ நீண்ட நேரம் அழுத்தி Copy செய்யவும்.');
          }
        },
        icon: const Icon(Icons.content_paste, size: 18, color: C.navy),
        label: Text('Paste', style: sans(13.5, color: C.navy, weight: FontWeight.w700)),
      );
    }
    return TextField(
      controller: widget.controller,
      autofocus: widget.focus,
      obscureText: widget.secret && hide,
      keyboardType: TextInputType.number,
      maxLength: widget.max,
      autofillHints: widget.paste ? const [AutofillHints.oneTimeCode] : null,
      inputFormatters: [FilteringTextInputFormatter.digitsOnly],
      style: sans(17, color: C.ink, weight: FontWeight.w600).copyWith(letterSpacing: widget.secret && hide ? 0 : 2),
      decoration: formDeco().copyWith(suffixIcon: suffix),
    );
  }
}

/// Error / info line above the keypad: at least one line tall, grows to two or three lines
/// on narrow phones or big font settings instead of hiding behind the keys.
class _ErrLine extends StatelessWidget {
  const _ErrLine(this.text);
  final String text;
  @override
  Widget build(BuildContext context) => AnimatedSize(
        duration: const Duration(milliseconds: 180),
        alignment: Alignment.topCenter,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 24),
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 4),
            child: Center(
              child: Text(text, textAlign: TextAlign.center, style: sans(13, color: C.red, weight: FontWeight.w600, height: 1.45)),
            ),
          ),
        ),
      );
}
