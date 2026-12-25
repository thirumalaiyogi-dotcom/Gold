import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'voice.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'bio.dart';
import 'login.dart';
import 'ui.dart';

/// First screen decider: gold splash, then intro slides once, then the welcome screen.
class Boot extends StatefulWidget {
  const Boot({super.key});
  @override
  State<Boot> createState() => _BootState();
}

class _BootState extends State<Boot> {
  @override
  void initState() {
    super.initState();
    _go();
  }

  Future<void> _go() async {
    final seenF = _seenIntro();
    seenF.then((s) {
      if (!s) WelcomeVoice.greet();
    });
    final r = await Future.wait([seenF, Future.delayed(const Duration(milliseconds: 1700), () => true)]);
    if (!mounted) return;
    final seen = r[0];
    // GPay-style: a customer who turned on phone-lock unlock goes straight to the unlock prompt
    Widget next = seen ? const WelcomeScreen() : const Onboarding();
    if (seen) {
      final m = await SavedMobile.get();
      if (m != null && await Bio.enabledFor(m)) next = PinScreen(mobile: m, fromBoot: true);
    }
    if (!mounted) return;
    Navigator.of(context).pushReplacement(PageRouteBuilder(
      transitionDuration: const Duration(milliseconds: 500),
      pageBuilder: (_, __, ___) => next,
      transitionsBuilder: (_, a, __, child) => FadeTransition(opacity: a, child: child),
    ));
  }

  // 2026-12-26 Gen-Z (design 01-Splash): maroon page with gold rays, an ivory badge holding the logo,
  // a tilted lemon "புளியங்குடி" sticker, sparkles and a small spinning coin.
  @override
  Widget build(BuildContext context) {
    final w = MediaQuery.of(context).size.width;
    final badge = (w * .78).clamp(240.0, 330.0);
    return Scaffold(
      backgroundColor: C.navy,
      body: Stack(children: [
        const Positioned.fill(child: CustomPaint(painter: _Rays())),
        const Positioned(left: 30, top: 110, child: GzSparkle(size: 38)),
        const Positioned(right: 34, top: 170, child: GzSparkle(size: 28, color: C.ivory)),
        const Positioned(right: 46, bottom: 230, child: GzSparkle(size: 40)),
        const Positioned(left: 40, bottom: 260, child: GzSparkle(size: 24, color: C.ivory)),
        SafeArea(
          child: Column(children: [
            const Spacer(flex: 5),
            TweenAnimationBuilder<double>(
              tween: Tween<double>(begin: 0.0, end: 1.0),
              duration: const Duration(milliseconds: 600),
              curve: Curves.easeOutBack,
              builder: (_, v, child) => Opacity(opacity: v.clamp(0.0, 1.0), child: Transform.scale(scale: .8 + v * .2, child: child)),
              child: Container(
                width: badge,
                height: badge,
                decoration: BoxDecoration(
                  color: C.ivory,
                  shape: BoxShape.circle,
                  border: Border.all(color: C.edge, width: 3),
                  boxShadow: const [BoxShadow(color: C.edge, offset: Offset(6, 6))],
                ),
                alignment: Alignment.center,
                padding: EdgeInsets.all(badge * .1),
                child: Stack(children: [
                  Transform.translate(offset: const Offset(4, 4), child: Image.asset('assets/logo.png', color: C.edge, colorBlendMode: BlendMode.srcIn)),
                  Image.asset('assets/logo.png', filterQuality: FilterQuality.high),
                ]),
              ),
            ),
            const SizedBox(height: 26),
            Transform.rotate(
              angle: -4 * math.pi / 180,
              child: Container(
                padding: const EdgeInsets.fromLTRB(28, 6, 28, 4),
                decoration: gzBox(color: C.lemon, shadowColor: C.edge),
                child: Text('புளியங்குடி', style: serif(27, color: C.navy, weight: FontWeight.w800, height: 1.4)),
              ),
            ),
            const Spacer(flex: 4),
            // small coin that keeps turning while the app opens
            TweenAnimationBuilder<double>(
              tween: Tween<double>(begin: 0, end: 4 * math.pi),
              duration: const Duration(milliseconds: 1700),
              builder: (_, v, child) => Transform(alignment: Alignment.center, transform: Matrix4.rotationY(v), child: child),
              child: Container(
                width: 60,
                height: 60,
                decoration: BoxDecoration(shape: BoxShape.circle, border: Border.all(color: C.edge, width: 2.5)),
                child: ClipOval(child: Image.asset('assets/coin_hd.png', fit: BoxFit.cover)),
              ),
            ),
            const SizedBox(height: 40),
          ]),
        ),
      ]),
    );
  }
}

/// Gold sun-rays on the maroon splash (design 01-Splash).
class _Rays extends CustomPainter {
  const _Rays();
  @override
  void paint(Canvas c, Size s) {
    final o = Offset(s.width / 2, s.height * .42);
    final r = s.longestSide;
    final p = Paint()..color = const Color(0xFFC9973E);
    const n = 18;
    for (var i = 0; i < n; i++) {
      final a1 = i * 2 * math.pi / n, a2 = a1 + math.pi / n * .7;
      c.drawPath(Path()..moveTo(o.dx, o.dy)..lineTo(o.dx + r * math.cos(a1), o.dy + r * math.sin(a1))..lineTo(o.dx + r * math.cos(a2), o.dy + r * math.sin(a2))..close(), p);
    }
  }

  @override
  bool shouldRepaint(_) => false;
}

Future<bool> _seenIntro() async {
  // first open ever → welcome voice (see voice.dart)
  try {
    return (await SharedPreferences.getInstance()).getBool('ob_seen') ?? false;
  } catch (_) {
    return true;
  }
}

/// 2026-12-21 redesign (design image 02-onboarding): 3 slides. Top = the family on maroon velvet,
/// bottom = ivory sheet with an arched gold edge, maroon serif title, lotus, one grey line,
/// maroon "அடுத்து" pill and page dots. Same family (cut-outs from the character sheet) on every slide.
class Onboarding extends StatefulWidget {
  const Onboarding({super.key});
  @override
  State<Onboarding> createState() => _OnboardingState();
}

class _OnboardingState extends State<Onboarding> {
  final pc = PageController();
  int page = 0;
  static const n = 3;
  static const _slides = [
    ('11 மாதம் சேமியுங்கள்,\n12-வது மாதம்\nநகை வாங்குங்கள்', 'மாதம் ₹1,000 முதல்'),
    ('0 சேதாரம்,\nசெய்கூலி தள்ளுபடி', 'தங்க காயினுக்கு GST இல்லை'),
    ('உங்க Passbook\nஉங்க மொபைல்ல', 'சேமிப்பு · தவணை · தங்க விலை'),
  ];

  Future<void> _done() async {
    try {
      await (await SharedPreferences.getInstance()).setBool('ob_seen', true);
    } catch (_) {}
    if (!mounted) return;
    Navigator.of(context).pushReplacement(PageRouteBuilder(
      transitionDuration: const Duration(milliseconds: 450),
      pageBuilder: (_, __, ___) => const WelcomeScreen(),
      transitionsBuilder: (_, a, __, child) => FadeTransition(opacity: a, child: child),
    ));
  }

  @override
  void dispose() {
    pc.dispose();
    super.dispose();
  }

  /// Top picture of slide [i], filling a box of [h] height; lower bodies go under the sheet.
  Widget _top(int i, double w, double h) {
    if (i == 0) {
      return Image.asset('assets/onb1.jpg', width: w, height: h, fit: BoxFit.cover, alignment: Alignment.bottomCenter);
    }
    final pair = i == 1 ? const ['meenakshi', 'ramasamy'] : const ['kavya', 'kamatchi'];
    const aspect = {'meenakshi': 274 / 815, 'ramasamy': 300 / 815, 'kavya': 335 / 815, 'kamatchi': 268 / 815};
    // as tall as possible while both people still fit across the screen
    final fh = [h * 1.12, w * .98 / (aspect[pair[0]]! + aspect[pair[1]]! - .06)].reduce((a, b) => a < b ? a : b);
    return Stack(clipBehavior: Clip.hardEdge, children: [
      Positioned.fill(child: Image.asset('assets/splash-bg.jpg', fit: BoxFit.cover, alignment: Alignment.topCenter)),
      Positioned(
        left: 0,
        right: 0,
        top: h * .1,
        height: fh,
        child: Row(mainAxisAlignment: MainAxisAlignment.center, crossAxisAlignment: CrossAxisAlignment.start, children: [
          for (final c in pair)
            Transform.translate(
              offset: Offset(c == pair[0] ? fh * .03 : -fh * .03, 0),
              child: Image.asset('assets/cast/$c.webp', height: fh, fit: BoxFit.contain, filterQuality: FilterQuality.medium),
            ),
        ]),
      ),
    ]);
  }

  @override
  Widget build(BuildContext context) {
    final mq = MediaQuery.of(context);
    final w = mq.size.width, hAll = mq.size.height;
    final topH = hAll * .58;
    const arch = 40.0;
    final last = page == n - 1;
    return Scaffold(
      backgroundColor: C.ivory,
      body: Stack(children: [
        PageView.builder(
          controller: pc,
          itemCount: n,
          onPageChanged: (i) {
            HapticFeedback.selectionClick();
            setState(() => page = i);
          },
          itemBuilder: (_, i) => Stack(children: [
            Positioned(left: 0, right: 0, top: 0, height: topH + arch, child: _top(i, w, topH + arch)),
            Positioned(
              left: 0,
              right: 0,
              top: topH,
              bottom: 0,
              child: CustomPaint(
                painter: _ArchSheet(arch),
                child: Padding(
                  padding: EdgeInsets.fromLTRB(26, arch + 6, 26, 0),
                  child: Column(children: [
                    FittedBox(
                      fit: BoxFit.scaleDown,
                      child: HeavyText(_slides[i].$1, style: serif(33, color: C.navy, weight: FontWeight.w700).copyWith(height: 1.28)),
                    ),
                    const SizedBox(height: 10),
                    LotusDivider(width: w * .3, size: 22),
                    const SizedBox(height: 6),
                    FittedBox(fit: BoxFit.scaleDown, child: HeavyText(_slides[i].$2, weight: .02, style: serif(22, color: C.ink, weight: FontWeight.w600))),
                  ]),
                ),
              ),
            ),
          ]),
        ),
        // Skip (top-right) and the button + dots stay still while the slides move.
        Positioned(
          top: mq.padding.top + 4,
          right: 8,
          child: AnimatedOpacity(
            duration: const Duration(milliseconds: 200),
            opacity: last ? 0 : 1,
            child: TextButton(
              onPressed: last ? null : _done,
              child: Column(mainAxisSize: MainAxisSize.min, children: [
                Text('Skip', style: serif(19, color: Colors.white, weight: FontWeight.w600)),
                Container(width: 40, height: 2, margin: const EdgeInsets.only(top: 2), color: C.gold),
              ]),
            ),
          ),
        ),
        Positioned(
          left: 0,
          right: 0,
          bottom: 0,
          child: SafeArea(
            top: false,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(56, 0, 56, 18),
              child: Column(mainAxisSize: MainAxisSize.min, children: [
                SizedBox(
                  width: double.infinity,
                  height: 56,
                  child: DecoratedBox(
                    decoration: BoxDecoration(borderRadius: BorderRadius.circular(99), boxShadow: [BoxShadow(color: C.navy.withValues(alpha: .25), blurRadius: 14, offset: const Offset(0, 6))]),
                    child: ElevatedButton(
                      style: ElevatedButton.styleFrom(backgroundColor: C.navy, foregroundColor: Colors.white, elevation: 0, shape: const StadiumBorder(side: BorderSide(color: C.gold, width: 2))),
                      onPressed: () => last ? _done() : pc.nextPage(duration: const Duration(milliseconds: 380), curve: Curves.easeOutCubic),
                      child: Text(last ? 'தொடங்குவோம்' : 'அடுத்து', style: serif(21, color: Colors.white, weight: FontWeight.w700)),
                    ),
                  ),
                ),
                const SizedBox(height: 18),
                Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                  for (var i = 0; i < n; i++)
                    AnimatedContainer(
                      duration: const Duration(milliseconds: 250),
                      margin: const EdgeInsets.symmetric(horizontal: 5),
                      width: i == page ? 34 : 11,
                      height: 11,
                      decoration: BoxDecoration(color: i == page ? C.navy : C.goldSoft, borderRadius: BorderRadius.circular(99)),
                    ),
                ]),
              ]),
            ),
          ),
        ),
      ]),
    );
  }
}

/// Ivory sheet whose top edge is a gentle arch with a thin gold line (design image 02).
class _ArchSheet extends CustomPainter {
  _ArchSheet(this.arch);
  final double arch;
  @override
  void paint(Canvas canvas, Size s) {
    final p = Path()
      ..moveTo(0, arch)
      ..quadraticBezierTo(s.width / 2, -arch * .9, s.width, arch)
      ..lineTo(s.width, s.height)
      ..lineTo(0, s.height)
      ..close();
    canvas.drawShadow(p, Colors.black, 6, false);
    canvas.drawPath(p, Paint()..color = C.ivory);
    final edge = Path()
      ..moveTo(0, arch)
      ..quadraticBezierTo(s.width / 2, -arch * .9, s.width, arch);
    canvas.drawPath(
        edge,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 3
          ..shader = const LinearGradient(colors: [Color(0xFFB98A3C), Color(0xFFF1DCA4), Color(0xFFB98A3C)]).createShader(Offset.zero & s));
  }

  @override
  bool shouldRepaint(covariant _ArchSheet o) => o.arch != arch;
}
