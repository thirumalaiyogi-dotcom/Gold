import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import 'data.dart';
import 'api.dart';
import 'chat.dart';
import 'links.dart';
import 'main.dart';
import 'usage.dart';
import 'ui.dart';
import 'calculator.dart';

/// திட்டங்கள் tab — list of all schemes (2026-12-21 redesign, design image 06-schemes).
class SchemesTab extends StatelessWidget {
  const SchemesTab({super.key});
  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(animation: app, builder: (context, _) => SafeArea(
      child: ListView(padding: const EdgeInsets.fromLTRB(16, 14, 16, 24), children: [
        FittedBox(fit: BoxFit.scaleDown, child: HeavyText('சேமிப்பு திட்டங்கள்', style: serif(32, color: C.navy, weight: FontWeight.w700))),
        const SizedBox(height: 4),
        LotusDivider(width: MediaQuery.of(context).size.width * .34, size: 24),
        const SizedBox(height: 2),
        FittedBox(fit: BoxFit.scaleDown, child: Text('உங்கள் தேவைக்கேற்ற திட்டத்தைத் தேர்வு செய்யுங்கள்', textAlign: TextAlign.center, style: sans(16, color: C.ink, weight: FontWeight.w600))),
        const SizedBox(height: 16),
        for (final s in app.schemes) ...[SchemeCard(s), const SizedBox(height: 16)],
        // savings calculator (Step 5)
        Material(
          color: const Color(0xFFFFFBF2),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20), side: const BorderSide(color: Color(0xFFE6CF94), width: 1.4)),
          child: InkWell(
            borderRadius: BorderRadius.circular(20),
            onTap: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => const CalculatorPage())),
            child: Padding(
              padding: const EdgeInsets.fromLTRB(14, 14, 10, 14),
              child: Row(children: [
                Container(
                  width: 52,
                  height: 52,
                  decoration: BoxDecoration(color: const Color(0xFFFBEFCF), shape: BoxShape.circle, border: Border.all(color: C.gold, width: 1.4)),
                  child: const Icon(Icons.calculate_rounded, color: C.navy, size: 28),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    FittedBox(fit: BoxFit.scaleDown, alignment: Alignment.centerLeft, child: Text('சேமிப்பு கணக்கிடு', style: serif(19, color: C.navy, weight: FontWeight.w700))),
                    Text('மாதம் எவ்வளவு கட்டினால் எவ்வளவு தங்கம்?', style: sans(14, color: C.ink)),
                  ]),
                ),
                const Icon(Icons.chevron_right_rounded, size: 30, color: C.navy),
              ]),
            ),
          ),
        ),
      ]),
    ));
  }
}

void openScheme(BuildContext context, Scheme s) =>
    Navigator.of(context).push(MaterialPageRoute(builder: (_) => SchemeDetailPage(s)));

void openEnrol(BuildContext context, Scheme s) =>
    Navigator.of(context).push(MaterialPageRoute(builder: (_) => EnrolPage(initial: s)));

String schemeTitle(Scheme s) => s.name.contains('திட்டம்') ? s.name : '${s.name} திட்டம்';

/// Scheme card: velvet top (chip, name, amount range, big coin with a 22K / வெள்ளி tag),
/// cream bottom with "விவரங்கள்" and "இப்போதே சேருங்கள்" pills.
class SchemeCard extends StatelessWidget {
  const SchemeCard(this.s, {super.key, this.width});
  final Scheme s;
  final double? width;
  @override
  Widget build(BuildContext context) {
    final card = Container(
      decoration: BoxDecoration(
        color: const Color(0xFFFFFBF2),
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: const Color(0xFFE6CF94), width: 1.4),
        boxShadow: const [BoxShadow(color: Color(0x1A4A0D18), blurRadius: 16, offset: Offset(0, 6))],
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        _grow(InkWell(
          onTap: () => openScheme(context, s),
          child: Container(
            padding: const EdgeInsets.fromLTRB(18, 20, 12, 20),
            decoration: schemeBgDeco(silver: s.silver),
            child: Row(children: [
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
                    decoration: BoxDecoration(
                      gradient: s.silver ? const LinearGradient(colors: [Color(0xFFF4F5F7), Color(0xFFCDD2D8)]) : const LinearGradient(colors: [Color(0xFFFBE6A6), Color(0xFFE2BE68)]),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Text('${s.months} மாத திட்டம்', style: serif(15, color: C.navy2, weight: FontWeight.w700)),
                  ),
                  const SizedBox(height: 10),
                  FittedBox(
                    fit: BoxFit.scaleDown,
                    alignment: Alignment.centerLeft,
                    child: s.silver
                        ? HeavyText(schemeTitle(s), textAlign: TextAlign.left, weight: .02, style: serif(25, color: const Color(0xFFF1F3F5), weight: FontWeight.w700))
                        : GoldText(schemeTitle(s), textAlign: TextAlign.left, style: serif(25, weight: FontWeight.w700)),
                  ),
                  const SizedBox(height: 6),
                  FittedBox(
                    fit: BoxFit.scaleDown,
                    alignment: Alignment.centerLeft,
                    child: HeavyText(s.amountRange, textAlign: TextAlign.left, weight: .02, style: serif(24, color: Colors.white, weight: FontWeight.w700)),
                  ),
                ]),
              ),
              const SizedBox(width: 14),
              _Coin(s, size: 98),
            ]),
          ),
        )),
        Padding(
          padding: const EdgeInsets.fromLTRB(14, 14, 14, 14),
          child: Row(children: [
            Expanded(
              child: SizedBox(
                height: 50,
                child: OutlinedButton(
                  onPressed: () => openScheme(context, s),
                  style: OutlinedButton.styleFrom(backgroundColor: Colors.white, side: const BorderSide(color: C.gold, width: 1.6), shape: const StadiumBorder()),
                  child: FittedBox(fit: BoxFit.scaleDown, child: Text('விவரங்கள்', style: serif(18, color: C.navy, weight: FontWeight.w700))),
                ),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: SizedBox(
                height: 50,
                child: ElevatedButton(
                  onPressed: () => openEnrol(context, s),
                  style: ElevatedButton.styleFrom(backgroundColor: C.navy, foregroundColor: Colors.white, elevation: 2, shadowColor: const Color(0x556E1423), shape: const StadiumBorder(), padding: const EdgeInsets.symmetric(horizontal: 10)),
                  child: FittedBox(fit: BoxFit.scaleDown, child: Text('இப்போதே சேருங்கள்', style: serif(17, color: Colors.white, weight: FontWeight.w700))),
                ),
              ),
            ),
          ]),
        ),
      ]),
    );
    return width == null ? card : SizedBox(width: width, child: card);
  }

  // In the home carousel all cards share the tallest height: the maroon header takes the extra space.
  Widget _grow(Widget w) => width == null ? w : Expanded(child: w);
}

/// Big Lakshmi coin with a small tag ("22K" / "வெள்ளி") at its lower right.
class _Coin extends StatelessWidget {
  const _Coin(this.s, {this.size = 104});
  final Scheme s;
  final double size;
  @override
  Widget build(BuildContext context) {
    final img = ClipOval(child: Image.asset('assets/coin_hd.png', width: size, height: size, fit: BoxFit.cover));
    return SizedBox(
      width: size + 6,
      height: size + 6,
      child: Stack(clipBehavior: Clip.none, children: [
        Container(
          width: size,
          height: size,
          decoration: BoxDecoration(shape: BoxShape.circle, boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: .35), blurRadius: 14, offset: const Offset(0, 6))]),
          child: s.silver ? ColorFiltered(colorFilter: const ColorFilter.matrix(<double>[0.33, 0.33, 0.33, 0, 20, 0.33, 0.33, 0.33, 0, 20, 0.33, 0.33, 0.33, 0, 24, 0, 0, 0, 1, 0]), child: img) : img,
        ),
        Positioned(
          right: 0,
          bottom: 0,
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 2),
            decoration: BoxDecoration(color: C.navy2, borderRadius: BorderRadius.circular(99), border: Border.all(color: s.silver ? const Color(0xFFD7DBE0) : C.gold, width: 1.6)),
            child: Text(s.coin, style: serif(15, color: s.silver ? const Color(0xFFEFF1F4) : C.goldSoft, weight: FontWeight.w700)),
          ),
        ),
      ]),
    );
  }
}

/// Full scheme page — same sections as the website.
class SchemeDetailPage extends StatelessWidget {
  const SchemeDetailPage(this.s, {super.key});
  final Scheme s;

  void _terms(BuildContext context) {
    final list = s.terms.isNotEmpty ? s.terms : s.acc.map((a) => '${a[0]}: ${a[1]}').toList();
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: C.ivory,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
      builder: (ctx) => DraggableScrollableSheet(
        expand: false,
        initialChildSize: .75,
        maxChildSize: .95,
        builder: (ctx, sc) => ListView(controller: sc, padding: const EdgeInsets.fromLTRB(20, 18, 20, 30), children: [
          Center(child: Container(width: 40, height: 4, decoration: BoxDecoration(color: C.line2, borderRadius: BorderRadius.circular(4)))),
          const SizedBox(height: 14),
          Text('${s.name} · விதிமுறைகள் & நிபந்தனைகள்', style: serif(18, color: C.ink, weight: FontWeight.w700)),
          const SizedBox(height: 12),
          for (final t in list)
            Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Padding(padding: const EdgeInsets.only(top: 8, right: 10), child: Container(width: 6, height: 6, decoration: const BoxDecoration(color: C.gold, shape: BoxShape.circle))),
                Expanded(child: Text(t, style: sans(14, height: 1.65))),
              ]),
            ),
        ]),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final steps = [
      [Icons.storefront_outlined, 'கடையில் சேர்ந்து Passbook பெறுங்க', 'கடையிலோ இந்த app-லோ பதிவு செய்யலாம்.'],
      [Icons.calendar_month_outlined, s.silver ? '${s.months} மாதம் சேமியுங்க' : 'மாதம் 1–7 தேதிக்குள் தவணை செலுத்துங்க', s.silver ? 'மாதம் பல முறை ₹100 முதல் செலுத்தலாம்.' : 'Passbook-லோ கடையிலோ செலுத்தலாம்.'],
      [Icons.diamond_outlined, s.silver ? '${s.months + 1} வது மாதம் வெள்ளி நகை வாங்குங்கள்' : '${s.months + 1} வது மாதம் நகை / காயின் வாங்குங்கள்', s.fixed ? 'சேர்ந்த தங்க எடைக்கு நகை / காயின்.' : (s.silver ? 'சேமித்த தொகைக்கு வெள்ளி நகை.' : 'அன்றைய தங்க விலைக்கு நகை / காயின்.')],
    ];
    final feats = [
      [Icons.calendar_month, '${s.months} தவணை'],
      [s.fixed ? Icons.lock : Icons.sync, s.fixed ? 'நிலையான தவணை' : (s.silver ? 'மாதம் பல முறை' : 'தவணை மாற்றலாம்')],
      [s.fixed ? Icons.scale : Icons.sell, s.fixed ? 'கிராம் கணக்கு' : (s.silver ? 'வெள்ளி நகை' : 'சேதாரம் & செய்கூலி தள்ளுபடி')],
    ];
    Widget tile(IconData icon, String t) => Expanded(
          child: Container(
            height: 128,
            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 10),
            decoration: BoxDecoration(color: const Color(0xFFFFFBF2), borderRadius: BorderRadius.circular(18), border: Border.all(color: const Color(0xFFE6CF94), width: 1.4), boxShadow: const [BoxShadow(color: Color(0x12000000), blurRadius: 8, offset: Offset(0, 3))]),
            child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
              Icon(icon, size: 40, color: C.navy),
              const SizedBox(height: 8),
              // each word on its own line and shrunk to fit, so a Tamil word is never split in the middle
              for (final w in (t.split(' ').length == 2 ? t.split(' ') : [t]))
                t.split(' ').length == 2
                    ? FittedBox(fit: BoxFit.scaleDown, child: Text(w, maxLines: 1, style: serif(17, color: C.ink, weight: FontWeight.w700).copyWith(height: 1.25)))
                    : Flexible(child: Text(w, textAlign: TextAlign.center, maxLines: 3, overflow: TextOverflow.ellipsis, style: serif(14.5, color: C.ink, weight: FontWeight.w700).copyWith(height: 1.25))),
            ]),
          ),
        );
    return Scaffold(
      backgroundColor: Colors.transparent,
      // the hero card carries the scheme name, so the header is only the back arrow (review 2026-12-21)
      appBar: stmBar(''),
      body: ListView(padding: const EdgeInsets.fromLTRB(16, 4, 16, 100), children: [
        Container(
          padding: const EdgeInsets.fromLTRB(20, 22, 14, 22),
          decoration: schemeBgDeco(silver: s.silver, radius: BorderRadius.circular(22), frame: Border.all(color: const Color(0xB3D6B56D), width: 1.4), shadow: const [BoxShadow(color: Color(0x336E1423), blurRadius: 18, offset: Offset(0, 8))]),
          child: Row(children: [
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.center, children: [
                FittedBox(
                  fit: BoxFit.scaleDown,
                  child: s.silver
                      ? HeavyText(schemeTitle(s).replaceFirst(' ', '\n'), weight: .02, style: serif(32, color: const Color(0xFFF1F3F5), weight: FontWeight.w700).copyWith(height: 1.25))
                      : GoldText(schemeTitle(s).replaceFirst(' ', '\n'), style: serif(32, weight: FontWeight.w700).copyWith(height: 1.25)),
                ),
                const SizedBox(height: 10),
                Text(s.tag, textAlign: TextAlign.center, style: serif(16.5, color: Colors.white, weight: FontWeight.w600).copyWith(height: 1.35)),
              ]),
            ),
            const SizedBox(width: 10),
            _Coin(s, size: 116),
          ]),
        ),
        const SizedBox(height: 16),
        Row(children: [
          for (var i = 0; i < feats.length; i++) ...[
            if (i > 0) const SizedBox(width: 10),
            tile(feats[i][0] as IconData, feats[i][1] as String),
          ],
        ]),
        const SizedBox(height: 22),
        // "எப்படி வேலை செய்யும்?" on a maroon velvet strip, then three numbered cream cards
        Container(
          padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 16),
          decoration: schemeBgDeco(radius: BorderRadius.circular(22)),
          child: Center(child: FittedBox(fit: BoxFit.scaleDown, child: GoldText('எப்படி வேலை செய்யும்?', style: serif(24, weight: FontWeight.w700)))),
        ),
        const SizedBox(height: 12),
        for (var i = 0; i < steps.length; i++)
          Container(
            margin: const EdgeInsets.only(bottom: 10),
            padding: const EdgeInsets.fromLTRB(14, 14, 16, 14),
            decoration: BoxDecoration(color: const Color(0xFFFFFBF2), borderRadius: BorderRadius.circular(18), border: Border.all(color: const Color(0xFFE6CF94), width: 1.2), boxShadow: const [BoxShadow(color: Color(0x10000000), blurRadius: 8, offset: Offset(0, 3))]),
            child: Row(children: [
              Container(
                width: 46,
                height: 46,
                alignment: Alignment.center,
                decoration: const BoxDecoration(shape: BoxShape.circle, color: C.navy),
                child: Text('${i + 1}', style: serif(22, color: Colors.white, weight: FontWeight.w700)),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(steps[i][1] as String, style: serif(17, color: C.ink, weight: FontWeight.w700).copyWith(height: 1.4)),
                  Text(steps[i][2] as String, style: sans(13.5, color: C.mute, height: 1.5)),
                ]),
              ),
            ]),
          ),
        const SizedBox(height: 22),
        SectionTitle('ஏன் ${s.name}?', center: true),
        const SizedBox(height: 8),
        Text(s.why, style: sans(14.5, height: 1.75)),
        TextButton.icon(
          onPressed: () => _terms(context),
          icon: const Icon(Icons.description_outlined, size: 18, color: C.navy),
          label: Text('முழு விதிமுறைகள் & நிபந்தனைகள்', style: sans(14, color: C.navy, weight: FontWeight.w600)),
        ),
        const SizedBox(height: 8),
        SectionTitle('திட்ட விவரங்கள்', center: true),
        const SizedBox(height: 10),
        for (final a in s.acc) _Acc(a[0], a[1]),
        const SizedBox(height: 14),
        SectionTitle('அடிக்கடி கேட்கப்படும் கேள்விகள்', center: true),
        const SizedBox(height: 10),
        for (final a in s.faq) _Acc(a[0], a[1]),
        const SizedBox(height: 14),
        LuxCard(
          child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            Text('சந்தேகமா? எங்களை தொடர்பு கொள்ளுங்க', style: sans(15, weight: FontWeight.w700)),
            const SizedBox(height: 12),
            Row(children: [
              Expanded(child: OutlineBtn('97919 18344', icon: Icons.call_outlined, onTap: () => callShop(context))),
              const SizedBox(width: 10),
              Expanded(child: OutlineBtn('93443 95078', icon: Icons.call_outlined, onTap: () => callShop(context, Shop.phone2))),
            ]),
            const SizedBox(height: 10),
            OutlineBtn('எங்களிடம் கேளுங்கள்', icon: Icons.chat_outlined, onTap: () => askShop(context, message: 'வணக்கம், ${s.name} திட்டம் பற்றி விபரம் வேண்டும்.')),
          ]),
        ),
      ]),
      // maroon action bar with a gold button (same as the design page)
      bottomNavigationBar: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [Color(0xFF7E1F2E), C.navy2]),
          borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
          boxShadow: [BoxShadow(color: Color(0x334A0D18), blurRadius: 16, offset: Offset(0, -4))],
        ),
        child: SafeArea(
          top: false,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
            child: SizedBox(
              height: 60,
              child: Material(
                shape: const StadiumBorder(side: BorderSide(color: Color(0xFFF1DCA4), width: 1.2)),
                clipBehavior: Clip.antiAlias,
                child: Ink(
                  decoration: const BoxDecoration(gradient: LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [Color(0xFFFBE6A6), Color(0xFFE2BE68)])),
                  child: InkWell(
                    onTap: () => openEnrol(context, s),
                    child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                      Flexible(child: FittedBox(fit: BoxFit.scaleDown, child: Text('இப்போதே சேருங்கள்', style: serif(22, color: C.navy2, weight: FontWeight.w700)))),
                      const SizedBox(width: 10),
                      const Icon(Icons.arrow_forward_rounded, size: 28, color: C.navy2),
                    ]),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _Acc extends StatelessWidget {
  const _Acc(this.q, this.a);
  final String q, a;
  @override
  Widget build(BuildContext context) => Container(
        margin: const EdgeInsets.only(bottom: 10),
        decoration: BoxDecoration(color: C.paper, borderRadius: BorderRadius.circular(14), border: Border.all(color: C.cardLine)),
        clipBehavior: Clip.antiAlias,
        child: Theme(
          data: Theme.of(context).copyWith(dividerColor: Colors.transparent),
          child: ExpansionTile(
            tilePadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 2),
            childrenPadding: const EdgeInsets.fromLTRB(16, 0, 16, 14),
            iconColor: C.navy,
            collapsedIconColor: C.navy,
            title: Text(q, style: sans(15, color: C.navy, weight: FontWeight.w700)),
            expandedAlignment: Alignment.centerLeft,
            children: [Text(a, style: sans(14, height: 1.65))],
          ),
        ),
      );
}

/// சேரும் படிவம் — 4 steps like the website (prototype: nothing is sent).
class EnrolPage extends StatefulWidget {
  const EnrolPage({super.key, required this.initial});
  final Scheme initial;
  @override
  State<EnrolPage> createState() => _EnrolPageState();
}

class _EnrolPageState extends State<EnrolPage> {
  int step = 0;
  late Scheme sch = widget.initial;
  final name = TextEditingController(), mobile = TextEditingController(), addr = TextEditingController(), city = TextEditingController(), pin = TextEditingController();
  final amount = TextEditingController(), nominee = TextEditingController(), refc = TextEditingController();
  final panC = TextEditingController(), aadC = TextEditingController();
  bool kyc = false; // optional KYC (PAN + Aadhaar last 4 only)
  String rel = 'கணவர் / மனைவி';
  bool agree = false;
  bool busy = false;
  String err = '';

  @override
  void initState() {
    super.initState();
    Usage.screen('சேர் படிவம்');
    if (app.mobile.length == 10) mobile.text = app.mobile;
    // website link with a friend's code (…/?ref=CODE) fills the reference box
    if (kIsWeb) {
      final r = (Uri.base.queryParameters['ref'] ?? '').trim().toUpperCase();
      if (RegExp(r'^[A-Z0-9]{3,12}$').hasMatch(r)) refc.text = r;
    }
    // an old error message disappears as soon as the customer corrects the field
    for (final c in [name, mobile, addr, city, pin, amount, nominee, refc, panC, aadC]) {
      c.addListener(() {
        if (err.isNotEmpty && mounted) setState(() => err = '');
      });
    }
  }

  @override
  void dispose() {
    for (final c in [name, mobile, addr, city, pin, amount, nominee, refc, panC, aadC]) {
      c.dispose();
    }
    super.dispose();
  }

  bool _check() {
    String e = '';
    if (step == 0) {
      if (name.text.trim().length < 2) {
        e = 'உங்கள் பெயரை உள்ளிடவும்';
      } else if (!RegExp(r'^[6-9][0-9]{9}$').hasMatch(mobile.text.trim())) {
        e = 'சரியான 10 இலக்க மொபைல் எண்ணை உள்ளிடவும்';
      }
    } else if (step == 1) {
      if (addr.text.trim().length < 4 || city.text.trim().isEmpty) e = 'முகவரி மற்றும் ஊரை உள்ளிடவும்';
      if (pin.text.trim().isNotEmpty && !RegExp(r'^[0-9]{6}$').hasMatch(pin.text.trim())) e = 'Pincode 6 இலக்கமாக இருக்க வேண்டும்';
    } else if (step == 2) {
      final a = int.tryParse(amount.text.trim()) ?? 0;
      if (a < sch.minAmount || a > 100000) e = 'மாதத் தவணை ${rupees(sch.minAmount)} முதல் ₹1,00,000 வரை இருக்கலாம்';
    } else if (step == 3) {
      final r = refc.text.trim().toUpperCase();
      final pan = panC.text.trim().toUpperCase(), aad = aadC.text.trim();
      if (kyc && pan.isNotEmpty && !RegExp(r'^[A-Z]{5}[0-9]{4}[A-Z]$').hasMatch(pan)) {
        e = 'PAN எண் சரியில்லை (எ.கா. ABCDE1234F)';
      } else if (kyc && aad.isNotEmpty && !RegExp(r'^[0-9]{4}$').hasMatch(aad)) {
        e = 'Aadhaar-ன் கடைசி 4 இலக்கங்களை மட்டும் உள்ளிடவும்';
      } else if (r.isNotEmpty && !RegExp(r'^[A-Z0-9]{3,12}$').hasMatch(r)) {
        e = 'Reference code சரியில்லை (எழுத்தும் எண்ணும் மட்டும், எ.கா. SL1024)';
      } else if (!agree) {
        e = 'விதிமுறைகளை ஒப்புக்கொள்ளுங்க';
      }
    }
    setState(() => err = e);
    return e.isEmpty;
  }

  Future<void> _next() async {
    if (busy || !_check()) return;
    if (step < 3) {
      setState(() => step++);
      return;
    }
    setState(() => busy = true);
    try {
      await Api.enrol({
        'name': name.text.trim(),
        'mobile': mobile.text.trim(),
        'address': addr.text.trim(),
        'city': city.text.trim(),
        'pincode': pin.text.trim().isEmpty ? null : pin.text.trim(),
        'scheme': sch.key,
        'monthly_amount': int.tryParse(amount.text.trim()),
        'nominee': nominee.text.trim().isEmpty ? null : nominee.text.trim(),
        'nominee_rel': nominee.text.trim().isEmpty ? null : rel,
        'ref_code': refc.text.trim().isEmpty ? null : refc.text.trim().toUpperCase(),
        if (kyc && panC.text.trim().isNotEmpty) 'pan': panC.text.trim().toUpperCase(),
        if (kyc && aadC.text.trim().isNotEmpty) 'aadhaar_last4': aadC.text.trim(),
      });
      if (!mounted) return;
      Navigator.of(context).pushReplacement(MaterialPageRoute(builder: (_) => _EnrolDone(name: name.text.trim(), scheme: sch)));
    } on ApiError catch (e) {
      setState(() {
        busy = false;
        err = e.duplicate ? 'இந்த மொபைல் எண்ணுக்கு ஏற்கனவே ஒரு விண்ணப்பம் நிலுவையில் இருக்கு. கடையை தொடர்பு கொள்ளுங்க.' : 'அனுப்ப முடியல. விவரங்களை சரிபார்த்து மறுபடி முயற்சிக்கவும்.';
      });
    } catch (_) {
      setState(() {
        busy = false;
        err = 'இணைய இணைப்பை சரிபார்த்து மறுபடி முயற்சிக்கவும்.';
      });
    }
  }

  InputDecoration _dec(String l, {String? hint, IconData? icon}) => formDeco(label: l, hint: hint, icon: icon);

  // field icons (mockup): person / phone / home / place / pin / nominee / ref / money
  static IconData? _iconFor(String l) {
    if (l.startsWith('பெயர்')) return Icons.person_outline;
    if (l.startsWith('மொபைல்')) return Icons.phone_outlined;
    if (l.startsWith('முகவரி')) return Icons.home_outlined;
    if (l.startsWith('ஊர்')) return Icons.location_city_outlined;
    if (l.startsWith('Pincode')) return Icons.pin_drop_outlined;
    if (l.startsWith('Nominee')) return Icons.people;
    if (l.startsWith('Reference')) return Icons.card_giftcard_outlined;
    if (l.contains('தொகை')) return Icons.currency_rupee_rounded;
    return null;
  }

  Widget _field(TextEditingController c, String l, {TextInputType? kb, String? hint, int lines = 1}) => Padding(
        padding: const EdgeInsets.only(bottom: 12),
        child: TextField(controller: c, keyboardType: kb, maxLines: lines, decoration: _dec(l, hint: hint, icon: _iconFor(l)), style: sans(17, weight: FontWeight.w600)),
      );

  @override
  Widget build(BuildContext context) {
    const titles = ['உங்கள் விவரம்', 'முகவரி', 'திட்டம் & தொகை', 'Nominee & உறுதி'];
    final chips = sch.silver ? [100, 200, 500, 1000] : [1000, 2000, 5000, 10000];
    Widget body;
    if (step == 0) {
      body = Column(children: [
        _field(name, 'பெயர்*'),
        _field(mobile, 'மொபைல் எண்*', kb: TextInputType.phone, hint: '10 இலக்கம்'),
      ]);
    } else if (step == 1) {
      body = Column(children: [
        _field(addr, 'முகவரி*', lines: 2),
        _field(city, 'ஊர்*'),
        _field(pin, 'Pincode', kb: TextInputType.number),
      ]);
    } else if (step == 2) {
      body = Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Text('திட்டம்', style: sans(13, color: C.mute, weight: FontWeight.w600)),
        const SizedBox(height: 8),
        for (final s in app.schemes)
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: InkWell(
              borderRadius: BorderRadius.circular(12),
              onTap: () => setState(() {
                sch = s;
                amount.clear();
              }),
              child: Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: s.key == sch.key ? const Color(0xFFFBF1DC) : const Color(0xFFFFFBF2),
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: s.key == sch.key ? C.gold : C.line2, width: s.key == sch.key ? 1.6 : 1),
                ),
                child: Row(children: [
                  Icon(s.key == sch.key ? Icons.radio_button_checked : Icons.radio_button_off, color: C.navy),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Text(s.name, style: sans(15, weight: FontWeight.w700)),
                      Text('${s.months} மாதம் · ${const {'dhana': 'தவணை உங்கள் விருப்பம்', 'kubera': 'நிலையான தவணை · தங்க எடையில் சேமிப்பு'}[s.key] ?? s.tag} · ${s.amountRange}', style: sans(12.5, color: C.mute)),
                    ]),
                  ),
                ]),
              ),
            ),
          ),
        const SizedBox(height: 8),
        Text(sch.silver ? 'தொகை (ஒவ்வொரு முறையும்)' : 'மாத தவணை', style: sans(13, color: C.mute, weight: FontWeight.w600)),
        const SizedBox(height: 8),
        // amount tiles (mockup): selected = maroon with white text
        Row(children: [
          for (var k = 0; k < chips.length; k++) ...[
            if (k > 0) const SizedBox(width: 8),
            Expanded(
              child: Semantics(
                button: true,
                selected: amount.text == '${chips[k]}',
                child: GestureDetector(
                  onTap: () {
                    tapFeel();
                    setState(() => amount.text = '${chips[k]}');
                  },
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 180),
                    padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 4),
                    decoration: BoxDecoration(
                      color: amount.text == '${chips[k]}' ? C.navy : const Color(0xFFFFFBF2),
                      borderRadius: BorderRadius.circular(18),
                      border: Border.all(color: amount.text == '${chips[k]}' ? C.gold : const Color(0xFFE6CF94), width: amount.text == '${chips[k]}' ? 2.2 : 1.4),
                      boxShadow: amount.text == '${chips[k]}' ? const [BoxShadow(color: Color(0x336E1423), blurRadius: 10, offset: Offset(0, 4))] : const [],
                    ),
                    child: Column(children: [
                      if (amount.text == '${chips[k]}') const Padding(padding: EdgeInsets.only(bottom: 4), child: Icon(Icons.check_circle, size: 24, color: Colors.white)),
                      FittedBox(fit: BoxFit.scaleDown, child: Text(rupees(chips[k]), maxLines: 1, style: serif(19, color: amount.text == '${chips[k]}' ? Colors.white : C.navy, weight: FontWeight.w700))),
                      FittedBox(fit: BoxFit.scaleDown, child: Text(sch.silver ? 'ஒரு முறை' : '/மாதம்', maxLines: 1, style: serif(14, color: amount.text == '${chips[k]}' ? Colors.white : C.ink, weight: FontWeight.w600))),
                    ]),
                  ),
                ),
              ),
            ),
          ],
        ]),
        const SizedBox(height: 10),
        _field(amount, 'அல்லது வேறு தொகை', kb: TextInputType.number, hint: '${rupees(sch.minAmount)} – ₹1,00,000'),
        if (sch.fixed) Text('குறிப்பு: குபேரலட்சுமியில் முதல் மாதத் தொகையையே 11 மாதமும் செலுத்த வேண்டும்.', style: sans(12.5, color: C.goldText, height: 1.5)),
      ]);
    } else {
      body = Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        _field(nominee, 'Nominee பெயர்'),
        DropdownButtonFormField<String>(
          initialValue: rel,
          decoration: _dec('உறவு'),
          items: const ['கணவர் / மனைவி', 'மகன்', 'மகள்', 'தந்தை', 'தாய்', 'மற்றவர்'].map((e) => DropdownMenuItem(value: e, child: Text(e))).toList(),
          onChanged: (v) => setState(() => rel = v ?? rel),
        ),
        const SizedBox(height: 12),
        _field(refc, 'Reference code (இருந்தால்)', hint: 'நண்பர் கொடுத்த code, எ.கா. SL1024'),
        // optional KYC: tick → PAN + Aadhaar (last 4 digits only)
        Container(
          margin: const EdgeInsets.only(bottom: 12),
          decoration: BoxDecoration(color: C.paper, borderRadius: BorderRadius.circular(16), border: Border.all(color: kyc ? C.goldLine : C.cardLine)),
          child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            CheckboxListTile(
              value: kyc,
              onChanged: (v) => setState(() => kyc = v ?? false),
              activeColor: C.navy,
              controlAffinity: ListTileControlAffinity.leading,
              title: Text('KYC விவரம் சேர்க்க (விருப்பம்)', style: sans(14.5, weight: FontWeight.w600)),
              subtitle: Text('PAN, Aadhaar — நகை வாங்கும்போது கடையில் நேரம் மிச்சமாகும்', style: sans(12.5, color: C.mute)),
            ),
            AnimatedSize(
              duration: const Duration(milliseconds: 220),
              child: !kyc
                  ? const SizedBox(width: double.infinity)
                  : Padding(
                      padding: const EdgeInsets.fromLTRB(14, 0, 14, 4),
                      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                        Padding(
                          padding: const EdgeInsets.only(bottom: 12),
                          child: TextField(
                            controller: panC,
                            textCapitalization: TextCapitalization.characters,
                            maxLength: 10,
                            decoration: _dec('PAN எண்', hint: 'ABCDE1234F').copyWith(counterText: ''),
                            style: sans(15).copyWith(letterSpacing: 1.2),
                          ),
                        ),
                        TextField(
                          controller: aadC,
                          keyboardType: TextInputType.number,
                          maxLength: 4,
                          decoration: _dec('Aadhaar கடைசி 4 இலக்கம்', hint: 'XXXX XXXX 1234').copyWith(counterText: ''),
                          style: sans(15).copyWith(letterSpacing: 2),
                        ),
                        Padding(
                          padding: const EdgeInsets.fromLTRB(2, 6, 2, 8),
                          child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                            const Icon(Icons.lock_outline, size: 15, color: C.goldText),
                            const SizedBox(width: 6),
                            Expanded(child: Text('உங்கள் பாதுகாப்புக்காக Aadhaar-ன் கடைசி 4 இலக்கம் மட்டுமே சேமிக்கப்படும். இந்த விவரங்கள் கடை ஊழியர்களுக்கு மட்டுமே தெரியும்.', style: sans(12.5, color: C.mute, height: 1.5))),
                          ]),
                        ),
                      ]),
                    ),
            ),
          ]),
        ),
        LuxCard(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text('சுருக்கம்', style: sans(13, color: C.mute, weight: FontWeight.w600)),
            const SizedBox(height: 6),
            Text('${name.text.trim()} · ${mobile.text.trim()}', style: sans(15, weight: FontWeight.w700)),
            Text('${sch.name} · ${rupees(int.tryParse(amount.text) ?? 0)}', style: sans(14)),
          ]),
        ),
        CheckboxListTile(
          value: agree,
          onChanged: (v) => setState(() => agree = v ?? false),
          activeColor: C.navy,
          controlAffinity: ListTileControlAffinity.leading,
          contentPadding: EdgeInsets.zero,
          title: Text('திட்ட விதிமுறைகளை படித்து ஒப்புக்கொள்கிறேன்', style: serif(17, color: C.ink, weight: FontWeight.w600)),
        ),
      ]);
    }
    return Scaffold(
      backgroundColor: Colors.transparent,
      appBar: stmBar('திட்டத்தில் சேர'),
      body: ListView(padding: EdgeInsets.fromLTRB(16, 16, 16, 24 + MediaQuery.of(context).viewPadding.bottom), children: [
        // 1-2-3-4 circles joined by a gold line; the current step is filled maroon (design image 08-join)
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 18),
          child: Row(children: [
            for (var i = 0; i < 4; i++) ...[
              if (i > 0) Expanded(child: Container(height: 2, color: i <= step ? C.gold : const Color(0xFFE6CF94))),
              AnimatedContainer(
                duration: const Duration(milliseconds: 220),
                width: i == step ? 50 : 42,
                height: i == step ? 50 : 42,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: i == step ? C.navy : (i < step ? const Color(0xFFF6E7BF) : const Color(0xFFFFFBF2)),
                  border: Border.all(color: i == step ? C.navy : C.navy.withValues(alpha: .7), width: 1.6),
                  boxShadow: i == step ? const [BoxShadow(color: Color(0x406E1423), blurRadius: 10, offset: Offset(0, 4))] : null,
                ),
                child: i < step
                    ? const Icon(Icons.check, color: C.navy, size: 22)
                    : Text('${i + 1}', style: serif(i == step ? 24 : 20, color: i == step ? Colors.white : C.navy, weight: FontWeight.w700)),
              ),
            ],
          ]),
        ),
        const SizedBox(height: 18),
        Center(child: FittedBox(fit: BoxFit.scaleDown, child: HeavyText(titles[step], style: serif(30, color: C.navy, weight: FontWeight.w700)))),
        const SizedBox(height: 16),
        body,
        if (err.isNotEmpty) Padding(padding: const EdgeInsets.only(top: 6), child: Text(err, style: sans(13.5, color: C.red))),
        const SizedBox(height: 18),
        Row(children: [
          if (step > 0) ...[
            Expanded(child: OutlineBtn('பின்செல்', onTap: () => setState(() {
                  step--;
                  err = '';
                }))),
            const SizedBox(width: 10),
          ],
          Expanded(flex: 2, child: PrimaryButton(step < 3 ? 'அடுத்து' : (busy ? 'அனுப்புகிறது…' : 'விண்ணப்பம் அனுப்பு'), busy: busy, onTap: _next)),
        ]),
        const SizedBox(height: 14),
        Row(mainAxisAlignment: MainAxisAlignment.center, children: [
          const Icon(Icons.lock, size: 22, color: C.navy),
          Container(width: 1.3, height: 20, margin: const EdgeInsets.symmetric(horizontal: 10), color: C.gold),
          Flexible(child: Text('உங்கள் விவரம் பாதுகாப்பானது', style: sans(15, color: C.ink, weight: FontWeight.w600))),
        ]),
        if (step == 3) ...[
          const SizedBox(height: 10),
          Center(child: Text('விண்ணப்பம் எங்கள் நிறுவனத்திற்குச் செல்லும். எங்கள் நிறுவனம் approve செய்தவுடன் உங்களுடைய WhatsApp-ல் தகவல் வரும்.', textAlign: TextAlign.center, style: sans(12.5, color: C.mute))),
        ],
      ]),
    );
  }
}

class _EnrolDone extends StatelessWidget {
  const _EnrolDone({required this.name, required this.scheme});
  final String name;
  final Scheme scheme;
  @override
  Widget build(BuildContext context) => Scaffold(
        backgroundColor: Colors.transparent,
        body: SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(mainAxisAlignment: MainAxisAlignment.center, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              const Center(child: RingIcon(Icons.check, size: 76, color: C.green)),
              const SizedBox(height: 18),
              Text('விண்ணப்பம் அனுப்பப்பட்டது', textAlign: TextAlign.center, style: serif(22, color: C.ink, weight: FontWeight.w700)),
              const SizedBox(height: 8),
              Text('நன்றி $name! ${scheme.name} திட்டத்திற்கான உங்களுடைய விண்ணப்பம் எங்கள் நிறுவனத்திற்கு வந்துவிட்டது. எங்கள் நிறுவனம் உங்கள் விண்ணப்பத்தை approve செய்தவுடன் உங்களுடைய WhatsApp-ல் Activation code வரும்.',
                  textAlign: TextAlign.center, style: sans(14.5, color: C.mute, height: 1.7)),
              const SizedBox(height: 24),
              PrimaryButton('முகப்புக்கு செல்ல', onTap: () => Navigator.of(context).pop()),
            ]),
          ),
        ),
      );
}
