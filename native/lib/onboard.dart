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

  // 2026-12-21 redesign (design image 01-splash): velvet, big Lakshmi coin, two-line gold name,
  // lotus divider, town, thin gold loading line at the bottom.
  @override
  Widget build(BuildContext context) {
    final w = MediaQuery.of(context).size.width;
    final coin = (w * .62).clamp(180.0, 300.0);
    Widget fade(int ms, Widget c) => TweenAnimationBuilder<double>(
          tween: Tween<double>(begin: 0.0, end: 1.0),
          duration: Duration(milliseconds: ms),
          curve: Curves.easeOut,
          builder: (_, v, child) => Opacity(opacity: v, child: child),
          child: c,
        );
    return Scaffold(
      backgroundColor: C.navy2,
      body: Container(
        decoration: const BoxDecoration(color: C.navy2, image: DecorationImage(image: AssetImage('assets/splash-bg.jpg'), fit: BoxFit.cover)),
        child: SafeArea(
          child: Column(children: [
            const Spacer(flex: 3),
            TweenAnimationBuilder<double>(
              tween: Tween<double>(begin: 0.0, end: 1.0),
              duration: const Duration(milliseconds: 700),
              curve: Curves.easeOutCubic,
              builder: (_, v, child) => Opacity(opacity: v, child: Transform.scale(scale: .88 + v * .12, child: child)),
              child: Container(
                width: coin,
                height: coin,
                decoration: BoxDecoration(shape: BoxShape.circle, boxShadow: [
                  BoxShadow(color: Colors.black.withValues(alpha: .35), blurRadius: 30, offset: const Offset(0, 14)),
                  BoxShadow(color: C.gold.withValues(alpha: .25), blurRadius: 40),
                ]),
                child: GoldShine(delay: const Duration(milliseconds: 650), child: ClipOval(child: Image.asset('assets/coin_hd.png', fit: BoxFit.cover))),
              ),
            ),
            const Spacer(flex: 2),
            fade(
              900,
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 24),
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: GoldText('சுப்புலட்சுமி\nதங்க மாளிகை', style: serif(46, weight: FontWeight.w700).copyWith(height: 1.3)),
                ),
              ),
            ),
            const SizedBox(height: 14),
            fade(1100, LotusDivider(width: w * .36, size: 30)),
            const SizedBox(height: 10),
            fade(1200, GoldText('புளியங்குடி', style: sans(22, weight: FontWeight.w700))),
            const Spacer(flex: 4),
            Padding(
              padding: EdgeInsets.symmetric(horizontal: w * .17),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(99),
                child: TweenAnimationBuilder<double>(
                  tween: Tween<double>(begin: 0.05, end: 1.0),
                  duration: const Duration(milliseconds: 1700),
                  curve: Curves.easeInOut,
                  builder: (_, v, __) => LinearProgressIndicator(value: v, minHeight: 5, backgroundColor: const Color(0x33F1DCA4), color: C.gold),
                ),
              ),
            ),
            const SizedBox(height: 48),
          ]),
        ),
      ),
    );
  }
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
    ('உங்க Passbook\nஉங்க மொபைல்ல', 'சேமிப்பு, தவணை, இன்றைய தங்க விலை'),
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
              padding: const EdgeInsets.fromLTRB(36, 0, 36, 18),
              child: Column(mainAxisSize: MainAxisSize.min, children: [
                SizedBox(
                  width: double.infinity,
                  height: 56,
                  child: DecoratedBox(
                    decoration: BoxDecoration(borderRadius: BorderRadius.circular(99), border: Border.all(color: C.gold, width: 1.6), boxShadow: [BoxShadow(color: C.navy.withValues(alpha: .25), blurRadius: 14, offset: const Offset(0, 6))]),
                    child: ElevatedButton(
                      style: ElevatedButton.styleFrom(backgroundColor: C.navy, foregroundColor: Colors.white, elevation: 0, shape: const StadiumBorder()),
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
