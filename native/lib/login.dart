import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'api.dart';
import 'bio.dart';
import 'home.dart';
import 'links.dart';
import 'main.dart';
import 'ui.dart';
import 'info.dart';

/// Navy hero with the logo, ivory sheet below (shared by the login screens).
class _LoginFrame extends StatelessWidget {
  const _LoginFrame({required this.child, this.heroHeight = 250, this.onBack});
  final Widget child;
  final double heroHeight;
  final VoidCallback? onBack;
  @override
  Widget build(BuildContext context) {
    final top = MediaQuery.of(context).padding.top;
    final sh = MediaQuery.of(context).size.height;
    final heroHeight = sh < 700 ? this.heroHeight * .72 : this.heroHeight;
    // white status-bar icons over the maroon header (they were invisible before)
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light.copyWith(statusBarColor: Colors.transparent),
      child: Scaffold(
      backgroundColor: C.navy,
      // maroon glow + dot-kolam behind the logo (and behind the rounded corners of the sheet)
      body: Container(
        decoration: velvetDeco(),
        child: KolamBg(
          festive: true,
          child: Column(children: [
        Container(
          height: heroHeight + top,
          width: double.infinity,
          padding: EdgeInsets.only(top: top),
          child: Stack(children: [
            Center(child: Hero(tag: 'logo', child: Image.asset('assets/logo.png', height: heroHeight * .42))),
            if (onBack != null)
              Positioned(
                left: 8,
                top: 8,
                child: IconButton(onPressed: onBack, tooltip: 'பின் செல்ல', icon: const Icon(Icons.arrow_back_ios_new, color: C.goldSoft)),
              ),
          ]),
        ),
        Expanded(
          child: Container(
            width: double.infinity,
            decoration: const BoxDecoration(
              color: C.ivory,
              borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
              // 2026-11-21 (option A): plain cream, only the gold wave at the bottom — no mandala / side flourish behind the text
              image: DecorationImage(image: ResizeImage(AssetImage('assets/ivory_plain.jpg'), width: 900), fit: BoxFit.cover, alignment: Alignment.bottomCenter),
            ),
            child: SafeArea(top: false, child: child),
          ),
        ),
      ]),
        ),
      ),
    ));
  }
}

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
  @override
  Widget build(BuildContext context) {
    final mq = MediaQuery.of(context);
    final w = mq.size.width, h = mq.size.height;
    final topH = (h * .3).clamp(200.0, 280.0) + mq.padding.top;
    final showGran = h >= 700;
    final granH = (h * .18).clamp(120.0, 165.0);

    Widget chip(String t, {required bool onMaroon}) => Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(99),
            gradient: onMaroon ? const LinearGradient(colors: [Color(0xFFFBE6A6), Color(0xFFE2BE68)]) : null,
            color: onMaroon ? null : const Color(0xFFF6E7BF),
          ),
          child: Text(t, textAlign: TextAlign.center, style: sans(14.5, color: onMaroon ? C.navy2 : C.ink, weight: FontWeight.w700)),
        );

    Widget option({required Widget icon, required String title, required String sub, required bool primary, required VoidCallback onTap}) {
      final card = Material(
        color: Colors.transparent,
        child: Ink(
          decoration: primary
              ? velvetDeco(radius: BorderRadius.circular(22), frame: Border.all(color: C.gold, width: 1.6), alignment: Alignment.centerRight, shadow: [BoxShadow(color: C.navy.withValues(alpha: .28), blurRadius: 16, offset: const Offset(0, 6))])
              : BoxDecoration(color: const Color(0xFFFFFBF2), borderRadius: BorderRadius.circular(22), border: Border.all(color: C.gold, width: 1.4), boxShadow: const [BoxShadow(color: Color(0x14000000), blurRadius: 12, offset: Offset(0, 4))]),
          child: InkWell(
            borderRadius: BorderRadius.circular(22),
            onTap: () {
              tapFeel();
              onTap();
            },
            child: Padding(
              padding: const EdgeInsets.fromLTRB(14, 12, 12, 12),
              child: IntrinsicHeight(
                child: Row(children: [
                  SizedBox(width: 70, child: Center(child: icon)),
                  Container(width: 1.4, margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 4), color: primary ? C.gold : C.goldLine),
                  Expanded(
                    child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
                      FittedBox(
                        fit: BoxFit.scaleDown,
                        child: HeavyText(title, weight: .02, style: serif(20, color: primary ? Colors.white : C.navy, weight: FontWeight.w700).copyWith(height: 1.25)),
                      ),
                      const SizedBox(height: 6),
                      chip(sub, onMaroon: primary),
                    ]),
                  ),
                ]),
              ),
            ),
          ),
        ),
      );
      return primary
          ? GoldShine(loop: true, delay: const Duration(milliseconds: 1200), pause: const Duration(milliseconds: 4000), color: const Color(0x66FFF1BF), child: card)
          : card;
    }

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light.copyWith(statusBarColor: Colors.transparent),
      child: Scaffold(
        backgroundColor: C.ivory,
        body: Stack(children: [
          // bottom maroon wave + grandmother waving (behind the scrolling content)
          Positioned(left: 0, right: 0, bottom: 0, height: 56 + mq.padding.bottom, child: const CustomPaint(painter: _BottomWave())),
          if (showGran)
            Positioned(
              right: 0,
              bottom: 0,
              child: Image.asset('assets/cast/kamatchi_wave.webp', height: granH, filterQuality: FilterQuality.medium),
            ),
          ListView(padding: EdgeInsets.zero, children: [
            // velvet top with the coin and the shop name; its bottom edge bows down with a gold rim
            SizedBox(
              height: topH + 26,
              child: CustomPaint(
                painter: _BowEdge(),
                child: ClipPath(
                  clipper: _BowClip(),
                  child: Container(
                    decoration: const BoxDecoration(color: C.navy2, image: DecorationImage(image: AssetImage('assets/splash-bg.jpg'), fit: BoxFit.cover, alignment: Alignment.topCenter)),
                    padding: EdgeInsets.only(top: mq.padding.top + 10, bottom: 30),
                    child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
                      Flexible(
                        child: Container(
                          constraints: const BoxConstraints(maxWidth: 118, maxHeight: 118),
                          decoration: BoxDecoration(shape: BoxShape.circle, boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: .35), blurRadius: 18, offset: const Offset(0, 8))]),
                          child: Hero(tag: 'logo', child: ClipOval(child: Image.asset('assets/coin_hd.png', fit: BoxFit.cover))),
                        ),
                      ),
                      const SizedBox(height: 8),
                      FittedBox(fit: BoxFit.scaleDown, child: GoldText('சுப்புலட்சுமி\nதங்க மாளிகை', style: serif(29, weight: FontWeight.w700).copyWith(height: 1.25))),
                      const SizedBox(height: 4),
                      LotusDivider(width: w * .26, size: 20),
                      GoldText('புளியங்குடி', style: sans(16, weight: FontWeight.w700)),
                    ]),
                  ),
                ),
              ),
            ),
            Padding(
              padding: EdgeInsets.fromLTRB(20, 6, 20, showGran ? granH + 6 : 30),
              child: Column(children: [
                FittedBox(fit: BoxFit.scaleDown, child: HeavyText('வணக்கம்.. வருக..!', style: serif(32, color: C.navy, weight: FontWeight.w700))),
                const SizedBox(height: 6),
                LotusDivider(width: w * .32, size: 22),
                const SizedBox(height: 4),
                FittedBox(fit: BoxFit.scaleDown, child: Text('உங்கள் தங்க சேமிப்பு, உங்கள் கையில்.', style: sans(17, color: C.ink, weight: FontWeight.w700))),
                const SizedBox(height: 14),
                option(
                  icon: Image.asset('assets/lock_gold.webp', height: 62),
                  title: 'என் சேமிப்பு\n(Passbook)',
                  sub: 'மொபைல் எண் + mPIN',
                  primary: true,
                  onTap: () => openPassbookLogin(context),
                ),
                const SizedBox(height: 12),
                option(
                  icon: const Icon(Icons.diamond_outlined, size: 62, color: C.navy),
                  title: 'திட்டங்கள் &\nடிசைன்கள் பார்க்க',
                  sub: 'Login தேவையில்லை',
                  primary: false,
                  onTap: () => Navigator.of(context).pushAndRemoveUntil(MaterialPageRoute(builder: (_) => const MainShell()), (_) => false),
                ),
              ]),
            ),
          ]),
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

/// Shared top part of the mobile / mPIN pages: lock image + title.
class _PadHeader extends StatelessWidget {
  const _PadHeader(this.title, this.sub);
  final String title, sub;
  @override
  Widget build(BuildContext context) => Column(children: [
        Image.asset('assets/lock.png', height: 58),
        const SizedBox(height: 4),
        Text(title, style: serif(24, color: C.navy, weight: FontWeight.w700)),
        const SizedBox(height: 2),
        const LotusDivider(width: 40),
        Text(sub, style: sans(14, color: C.mute), textAlign: TextAlign.center),
      ]);
}

class _HelpTiles extends StatelessWidget {
  const _HelpTiles();
  @override
  Widget build(BuildContext context) {
    Widget tile(IconData i, String t, VoidCallback onTap) => Expanded(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 4),
            child: Material(
              color: C.paper,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14), side: const BorderSide(color: C.line2)),
              child: InkWell(
                borderRadius: BorderRadius.circular(14),
                onTap: onTap,
                child: SizedBox(
                  height: 66,
                  child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
                    Icon(i, color: C.navy, size: 22),
                    const SizedBox(height: 4),
                    Text(t, style: sans(11.5, color: C.navy, weight: FontWeight.w600), textAlign: TextAlign.center, maxLines: 2),
                  ]),
                ),
              ),
            ),
          ),
        );
    return Row(children: [
      tile(Icons.chat_outlined, 'WhatsApp', () => whatsApp(context)),
      tile(Icons.info_outline, 'எங்களைப் பற்றி', () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => const AboutPage(fromLogin: true)))),
      tile(Icons.call_outlined, 'அழைக்க', () => callShop(context)),
      tile(Icons.place_outlined, 'வழி காட்டு', () => openMaps(context)),
    ]);
  }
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
            margin: const EdgeInsets.symmetric(horizontal: 7),
            width: 15,
            height: 15,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: i < filled ? C.navy : Colors.transparent,
              border: Border.all(color: i < filled ? C.navy : C.goldLine, width: 1.6),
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
    final shown = v.isEmpty ? '10 இலக்க மொபைல் எண்' : '${v.length > 5 ? '${v.substring(0, 5)} ${v.substring(5)}' : v}';
    return _LoginFrame(
      heroHeight: 130,
      onBack: () => Navigator.of(context).pop(),
      child: ListView(padding: const EdgeInsets.fromLTRB(22, 18, 22, 16), children: [
        const _PadHeader('மொபைல் எண்', 'கடையில் பதிவு செய்த மொபைல் எண்ணை உள்ளிடவும்'),
        const SizedBox(height: 14),
        Shake(
          trigger: shake,
          child: SizedBox(height: 40, child: Center(child: FittedBox(child: Text(shown, maxLines: 1, style: sans(v.isEmpty ? 17 : 26, color: v.isEmpty ? const Color(0xFFB8A690) : C.navy, weight: FontWeight.w600).copyWith(letterSpacing: v.isEmpty ? 0 : 1.5))))),
        ),
        _ErrLine(err),
        KeyPad(onKey: _key),
        const SizedBox(height: 14),
        AnimatedOpacity(
          duration: const Duration(milliseconds: 200),
          opacity: v.length == 10 ? 1 : .5,
          child: PrimaryButton('தொடரவும்', busy: busy, onTap: _next),
        ),
        const SizedBox(height: 10),
        // first-time customers: straight to "Activation code + new mPIN" (code comes on the shop's WhatsApp receipt)
        OutlineBtn('முதல் முறையா? Activation code போட', icon: Icons.vpn_key_outlined, onTap: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => CreatePinScreen(mobile: v)))),
        const SizedBox(height: 14),
        const _HelpTiles(),
      ]),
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
    return _LoginFrame(
      heroHeight: 130,
      onBack: widget.fromBoot
          ? () => Navigator.of(context).pushReplacement(MaterialPageRoute(builder: (_) => const WelcomeScreen()))
          : () => Navigator.of(context).pop(),
      // 2026-11-24: the whole mPIN page fits on one screen (no scrolling, nothing cut) — it shrinks a little on small phones.
      child: LayoutBuilder(builder: (context, box) => FittedBox(
        fit: BoxFit.scaleDown,
        alignment: Alignment.topCenter,
        child: SizedBox(width: box.maxWidth, child: Padding(padding: const EdgeInsets.fromLTRB(22, 14, 22, 10), child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        _PadHeader('mPIN', bio ? 'கைரேகை / phone lock அல்லது 6 இலக்க mPIN மூலம் உள்நுழையவும்' : 'உங்கள் 6 இலக்க mPIN-ஐ உள்ளிடவும்'),
        const SizedBox(height: 8),
        Center(
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
            decoration: BoxDecoration(color: C.paper, borderRadius: BorderRadius.circular(12), border: Border.all(color: C.line2)),
            child: Text('+91 ••••• •${m.substring(m.length - 4)}', style: sans(15, color: C.navy, weight: FontWeight.w600)),
          ),
        ),
        Center(
          child: TextButton.icon(
            onPressed: () {
              SavedMobile.clear();
              Navigator.of(context).pushReplacement(MaterialPageRoute(builder: (_) => const MobileScreen()));
            },
            icon: const Icon(Icons.edit_outlined, size: 16, color: C.navy),
            label: Text('எண் மாற்ற', style: sans(13.5, color: C.navy, weight: FontWeight.w600)),
          ),
        ),
        const SizedBox(height: 14),
        Shake(trigger: shake, child: _Dots(v.length)),
        _ErrLine(err),
        KeyPad(onKey: _key, bio: bio),
        Align(
          alignment: Alignment.centerRight,
          child: TextButton(
            onPressed: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => EmailOtpScreen(mobile: widget.mobile))),
            child: Text('mPIN மறந்துவிட்டீர்களா?', style: sans(14, color: C.navy, weight: FontWeight.w700)),
          ),
        ),
        Row(mainAxisAlignment: MainAxisAlignment.center, children: [
          Text('புதிய வாடிக்கையாளரா? ', style: sans(14, color: C.mute)),
          InkWell(
            onTap: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => CreatePinScreen(mobile: m))),
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 8),
              child: Text('mPIN உருவாக்க', style: sans(14.5, color: C.navy, weight: FontWeight.w700).copyWith(decoration: TextDecoration.underline)),
            ),
          ),
        ]),
        const SizedBox(height: 8),
        const _HelpTiles(),
      ]))))),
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
