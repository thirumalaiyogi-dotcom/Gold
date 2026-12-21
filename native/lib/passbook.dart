import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'api.dart';
import 'links.dart';
import 'main.dart';
import 'visit.dart';
import 'ui.dart';
import 'pay.dart';
import 'schemes.dart' show SchemesTab;
import 'share_card.dart';
import 'statement.dart';
import 'chat.dart' show requestAccountDeletion;
import 'celebrate.dart';
import 'likes.dart' show appLink;
import 'package:shared_preferences/shared_preferences.dart';

String _inr(double v) => rupees(v.round());

/// One instalment: "தவணை 7 · நவம்பர் 2026 … ₹10,000" / "09 நவ. 2026 · ₹13,255/கி · 0.754 கி".
class PaymentRow extends StatelessWidget {
  const PaymentRow(this.p, {super.key, this.last = false, this.receipt = false, this.entry = false});
  final List<Object> p;
  final bool last;
  final bool receipt;
  final bool entry; // silver: a payment inside a month block
  @override
  Widget build(BuildContext context) {
    final n = p[0] as String, date = p[1] as String, amt = p[2] as int, g = p[3] as double;
    final rate = p.length > 4 ? p[4] as double : 0.0;
    final mon = p.length > 6 ? p[6] as String : (p.length > 5 ? p[5] as String : '');
    final sub = [date, if (g > 0 && rate > 0) '${_inr(rate)}/கி', if (g > 0) '${g.toStringAsFixed(3)} கி'].join(' · ');
    final row = Container(
      padding: const EdgeInsets.symmetric(vertical: 13),
      decoration: BoxDecoration(border: last ? null : const Border(bottom: BorderSide(color: Color(0xFFF0EADB)))),
      child: Row(children: [
        Container(
          width: entry ? 30 : 38,
          height: entry ? 30 : 38,
          alignment: Alignment.center,
          decoration: BoxDecoration(shape: BoxShape.circle, color: C.navy, border: Border.all(color: C.gold, width: 1.2)),
          child: Text(entry && p.length > 7 ? '${p[7]}' : n, style: serif(entry ? 13.5 : 16, color: Colors.white)),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Row(children: [
              Expanded(
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.centerLeft,
                  child: Text(
                      entry
                          ? 'வரவு ${p[7]}'
                          : Demo.silver
                          ? (p.length > 8 && (p[8] as int) > 1 ? '$mon · வரவு ${p[7]}' : mon)
                          : (mon.isEmpty ? 'தவணை $n' : 'தவணை $n · $mon'),
                      maxLines: 1, style: sans(14.5, weight: FontWeight.w700)),
                ),
              ),
              const SizedBox(width: 8),
              Text(rupees(amt), style: serif(17, color: C.green, weight: FontWeight.w700)),
            ]),
            const SizedBox(height: 3),
            Text(sub, maxLines: 1, overflow: TextOverflow.ellipsis, style: sans(12.5, color: C.mute)),
          ]),
        ),
        if (receipt) const Padding(padding: EdgeInsets.only(left: 4), child: Icon(Icons.chevron_right, color: C.mute)),
      ]),
    );
    if (!receipt) return row;
    // the whole row opens the receipt (design audit: no button on every line)
    return InkWell(onTap: () => showReceipt(context, p), child: row);
  }
}

/// Silver scheme: month heading with how many payments and the month's total.
class _MonthHead extends StatelessWidget {
  const _MonthHead(this.items, {this.first = false});
  final List<List<Object>> items;
  final bool first;
  @override
  Widget build(BuildContext context) {
    final p = items.first;
    final name = p.length > 5 ? p[5] as String : '';
    final tot = items.fold<int>(0, (s, x) => s + (x[2] as int));
    return Container(
      padding: const EdgeInsets.only(top: 14, bottom: 4),
      decoration: BoxDecoration(border: first ? null : const Border(top: BorderSide(color: Color(0xFFE9DFC8)))),
      child: Row(children: [
        Container(
          width: 38,
          height: 38,
          alignment: Alignment.center,
          decoration: BoxDecoration(shape: BoxShape.circle, color: C.navy, border: Border.all(color: C.goldLine)),
          child: Text(p[0] as String, style: serif(16, color: Colors.white)),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text('$name · மாதம் ${p[0]}/${Demo.months}', maxLines: 1, overflow: TextOverflow.ellipsis, style: sans(14.5, weight: FontWeight.w700)),
            Text('${items.length} முறை சேமிப்பு', style: sans(12.5, color: C.mute)),
          ]),
        ),
        Text(rupees(tot), style: serif(18, color: C.navy, weight: FontWeight.w700)),
      ]),
    );
  }
}

enum _Box { paid, late, due, next }

/// 11-month grid: ✓ paid · ! pending from earlier months · ● this month · ○ coming.
class MonthGrid extends StatelessWidget {
  const MonthGrid({super.key});
  @override
  Widget build(BuildContext context) {
    final total = Demo.months, paid = Demo.paidCount, cur = Demo.currentIndex, s = Demo.startDate;
    _Box st(int k) {
      if (k < paid) return _Box.paid;
      if (cur < 0) return k == paid ? _Box.due : _Box.next;
      if (k < cur) return Demo.silver ? _Box.next : _Box.late;
      if (k == cur) return Demo.paidThisMonth ? (Demo.silver ? _Box.next : _Box.late) : _Box.due;
      return _Box.next;
    }

    // 2026-12-21 redesign (design image 09-passbook): rounded gold boxes with a dark tick,
    // the month name under each box; this month has a maroon rim and a small "நடப்பு" tag.
    Widget box(int k) {
      final b = st(k);
      final lbl = s == null ? '${k + 1}' : taMonth(s.month + k).replaceAll('.', '');
      final Widget inner = switch (b) {
        _Box.paid => Container(
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(14),
              gradient: const LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight, colors: [Color(0xFFFCE7A8), Color(0xFFE2BE68)]),
              border: Border.all(color: const Color(0xFFD6B56D)),
              boxShadow: const [BoxShadow(color: Color(0x26B98A3C), blurRadius: 6, offset: Offset(0, 3))],
            ),
            child: const Center(child: Icon(Icons.check_rounded, size: 26, color: C.navy2)),
          ),
        _Box.late => Container(
            decoration: BoxDecoration(borderRadius: BorderRadius.circular(14), color: const Color(0xFFFFF1DC), border: Border.all(color: const Color(0xFFE0A33A), width: 1.6)),
            child: const Center(child: Icon(Icons.priority_high_rounded, size: 26, color: Color(0xFF9A5B00))),
          ),
        _Box.due => Container(
            decoration: BoxDecoration(borderRadius: BorderRadius.circular(14), color: const Color(0xFFFFFBF2), border: Border.all(color: C.navy, width: 2)),
            child: Center(child: Container(width: 26, height: 26, decoration: BoxDecoration(shape: BoxShape.circle, border: Border.all(color: C.navy, width: 2.2)), child: Center(child: Container(width: 10, height: 10, decoration: const BoxDecoration(color: C.navy, shape: BoxShape.circle))))),
          ),
        _Box.next => Container(
            decoration: BoxDecoration(borderRadius: BorderRadius.circular(14), color: const Color(0xFFFFFBF2), border: Border.all(color: const Color(0xFFE6CF94), width: 1.4)),
            child: Center(child: Container(width: 24, height: 24, decoration: BoxDecoration(shape: BoxShape.circle, border: Border.all(color: const Color(0xFFE6CF94), width: 1.6)))),
          ),
      };
      return Semantics(
        label: '${k + 1} ஆம் தவணை, ${switch (b) { _Box.paid => 'செலுத்தப்பட்டது', _Box.late => 'நிலுவை', _Box.due => 'நடப்பு மாதம்', _Box.next => 'வரவிருப்பது' }}',
        child: Column(children: [
          Expanded(child: inner),
          const SizedBox(height: 4),
          b == _Box.due
              ? Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 1),
                  decoration: BoxDecoration(color: C.navy, borderRadius: BorderRadius.circular(99)),
                  child: FittedBox(fit: BoxFit.scaleDown, child: Text('நடப்பு', maxLines: 1, style: sans(12, color: Colors.white, weight: FontWeight.w700))),
                )
              : FittedBox(fit: BoxFit.scaleDown, child: Text(lbl, maxLines: 1, style: serif(14, color: C.ink, weight: FontWeight.w600))),
        ]),
      );
    }

    final late = [for (var k = 0; k < total; k++) st(k)].where((b) => b == _Box.late).length;
    Widget legend(Color c, String t, {bool ring = false}) => Row(mainAxisSize: MainAxisSize.min, children: [
          Container(width: 10, height: 10, decoration: BoxDecoration(color: ring ? C.paper : c, shape: BoxShape.circle, border: Border.all(color: c, width: 1.4))),
          const SizedBox(width: 5),
          Text(t, style: sans(12, color: C.mute)),
        ]);
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      GridView.count(
        crossAxisCount: 6,
        shrinkWrap: true,
        physics: const NeverScrollableScrollPhysics(),
        mainAxisSpacing: 10,
        crossAxisSpacing: 8,
        childAspectRatio: .78,
        children: [for (var k = 0; k < total; k++) box(k)],
      ),
      const SizedBox(height: 10),
      FittedBox(
        fit: BoxFit.scaleDown,
        child: Row(mainAxisSize: MainAxisSize.min, children: [
          legend(C.gold, 'செலுத்தப்பட்டது'),
          if (late > 0) ...[const SizedBox(width: 14), legend(const Color(0xFFE0A33A), 'நிலுவை ($late)')],
          const SizedBox(width: 14),
          legend(C.navy, 'நடப்பு மாதம்', ring: true),
          const SizedBox(width: 14),
          legend(C.line2, 'வரவிருப்பவை', ring: true),
        ]),
      ),
    ]);
  }
}

class PassbookTab extends StatefulWidget {
  const PassbookTab({super.key, required this.onBack});
  final VoidCallback onBack;
  @override
  State<PassbookTab> createState() => _PassbookTabState();
}

class _PassbookTabState extends State<PassbookTab> {
  int get paid => Demo.paidCount;
  int get total => Demo.total;
  double get grams => Demo.gramsTotal;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _maybeCertificate());
  }

  /// First time a customer finishes every installment, open the greeting card once.
  Future<void> _maybeCertificate() async {
    if (app.demoPb != null || !app.loggedIn || Demo.silver || !Demo.schemeDone || Demo.paidCount == 0) return;
    if (Demo.closed && Demo.status != 'redeemed') return; // refund / nominee: no celebration card
    try {
      final sp = await SharedPreferences.getInstance();
      final k = 'cert_${app.mobile}_${Demo.schemeKey}_${(app.pb?['start'] ?? '')}';
      if (sp.getBool(k) == true || !mounted) return;
      await sp.setBool(k, true);
      if (!mounted) return;
      Navigator.of(context).push(MaterialPageRoute(builder: (_) => const CelebrationPage()));
    } catch (_) {}
  }

  @override
  Widget build(BuildContext context) {
    final top = MediaQuery.of(context).padding.top;
    return AnimatedBuilder(animation: app, builder: (context, _) => Column(children: [
      // 2026-12-21 redesign: ONE simple header on ivory — back, centred "Passbook" with a lotus, share
      SafeArea(
        bottom: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(6, 4, 6, 0),
          child: Column(children: [
            SizedBox(
              height: 52,
              child: Stack(alignment: Alignment.center, children: [
                Align(alignment: Alignment.centerLeft, child: IconButton(onPressed: widget.onBack, tooltip: 'முகப்பு', icon: const Icon(Icons.arrow_back, size: 28, color: C.navy))),
                HeavyText('Passbook', style: serif(30, color: C.navy, weight: FontWeight.w700)),
                Align(
                  alignment: Alignment.centerRight,
                  child: IconButton(
                    onPressed: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => const ShareCardPage())),
                    tooltip: 'பகிர்',
                    icon: const Icon(Icons.share_outlined, size: 26, color: C.navy),
                  ),
                ),
              ]),
            ),
            const LotusDivider(width: 110, size: 22),
          ]),
        ),
      ),
      Expanded(child: _savings(context)),
      // one-hand use: the pay coin stays at the bottom, in thumb reach
      if (Demo.canPay)
        Container(
          padding: const EdgeInsets.fromLTRB(16, 10, 16, 10),
          decoration: const BoxDecoration(
            color: C.paper,
            border: Border(top: BorderSide(color: C.line)),
            boxShadow: [BoxShadow(color: Color(0x146E1423), blurRadius: 16, offset: Offset(0, -4))],
          ),
          child: SwipeToPay(
            label: Demo.silver && Demo.paidThisMonth ? 'மேலும் சேமிக்க' : 'தவணை செலுத்த',
            amount: Demo.fixed ? rupees(Demo.monthly) : null,
            silver: Demo.silver,
            onDone: () => _pay(context),
          ),
        ),
    ]));
  }

  int _tab = 0;

  Widget _savings(BuildContext context) {
    final done = Demo.schemeDone;
    final day = nowIst().day;
    final st = Demo.paidThisMonth
        ? (Demo.silver ? 'சேமித்தது ✓' : 'செலுத்தப்பட்டது')
        : paid == 0
            ? 'முதல் தவணை'
            : day <= 7
                ? 'நிலுவையில்'
                : 'தாமதம்';
    final stColor = Demo.paidThisMonth ? C.green : (st == 'தாமதம்' ? C.red : C.goldText);
    final canPay = Demo.canPay;
    final avg = Demo.avgRate;
    return RefreshIndicator(color: C.navy, onRefresh: app.refreshPassbook, child: ListView(padding: const EdgeInsets.fromLTRB(16, 10, 16, 28), children: [
      // 0. closed by the shop
      if (Demo.closed) ...[
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(color: const Color(0xFFEFF7F2), borderRadius: BorderRadius.circular(18), border: Border.all(color: const Color(0xFFBFE0CD))),
          child: Row(children: [
            const Icon(Icons.verified_rounded, color: C.green, size: 30),
            const SizedBox(width: 12),
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(Demo.closeTitle, style: sans(15, color: C.ink, weight: FontWeight.w700, height: 1.4)),
                if (Demo.closedOn.isNotEmpty) Text(Demo.closedOn, style: sans(13, color: C.mute)),
                const SizedBox(height: 2),
                Text('உங்கள் தவணைப் பதிவுகள் கீழே உள்ளன. நன்றி!', style: sans(13, color: C.mute, height: 1.5)),
              ]),
            ),
          ]),
        ),
        const SizedBox(height: 12),
        PrimaryButton('புதிய திட்டத்தில் சேர', icon: Icons.add_circle_outline, onTap: () => Navigator.of(context).push(MaterialPageRoute(
            builder: (_) => Scaffold(
                  backgroundColor: C.ivory,
                  appBar: AppBar(backgroundColor: C.ivory, surfaceTintColor: C.ivory, foregroundColor: C.navy),
                  body: const SchemesTab(),
                )))),
        const SizedBox(height: 16),
      ],
      const _PastSchemes(),
      // online payments still being checked / failed (2026-12-22)
      if (app.loggedIn && app.demoPb == null) const PendingPayments(),
      // 1. summary
      LuxCard(
        inner: true,
        padding: EdgeInsets.zero,
        child: Column(children: [
          // 2026-12-19 mockup: the money part sits on maroon velvet, the details stay on cream below
          Container(
            width: double.infinity,
            padding: const EdgeInsets.fromLTRB(20, 18, 20, 18),
            decoration: schemeBgDeco(alignment: const Alignment(-0.5, 0), silver: Demo.silver),
            child: Column(children: [
          FittedBox(
            fit: BoxFit.scaleDown,
            child: Demo.silver
                ? HeavyText('${Demo.scheme} திட்டம்', weight: .02, style: serif(28, color: const Color(0xFFE6E9EE), weight: FontWeight.w700))
                : GoldText('${Demo.scheme} திட்டம்', style: serif(28, weight: FontWeight.w700)),
          ),
          LotusDivider(width: 90, size: 20),
          if (Demo.member.isNotEmpty)
            Padding(
              padding: const EdgeInsets.only(top: 2),
              child: Text('கணக்கு எண்  ${Demo.member}', textAlign: TextAlign.center, style: serif(17, color: Colors.white, weight: FontWeight.w700)),
            ),
          const SizedBox(height: 12),
          Text('மொத்த சேமிப்பு', style: serif(19, color: C.goldSoft, weight: FontWeight.w700)),
          GoldShine(
            delay: const Duration(milliseconds: 1000),
            child: TweenAnimationBuilder<double>(
              tween: Tween(begin: 0, end: total.toDouble()),
              duration: const Duration(milliseconds: 900),
              curve: Curves.easeOutCubic,
              builder: (_, v, __) => HeavyText(rupees(v), weight: .02, style: serif(50, color: Colors.white, height: 1.15, weight: FontWeight.w700)),
            ),
          ),
          if (Demo.grams)
            Text.rich(TextSpan(children: [
              TextSpan(text: 'சேர்ந்த தங்கம் ', style: sans(14, color: Colors.white)),
              TextSpan(text: '${grams.toStringAsFixed(3)} கிராம்', style: sans(14, color: C.goldSoft, weight: FontWeight.w700)),
            ])),
          const SizedBox(height: 14),
          // progress: thick gold bar in a dark track with a gold rim, count centred under it
          SizedBox(
            height: 16,
            child: DecoratedBox(
              decoration: BoxDecoration(color: const Color(0x66000000), borderRadius: BorderRadius.circular(99), border: Border.all(color: const Color(0xB3E2BE68), width: 1.4)),
              child: Align(
                alignment: Alignment.centerLeft,
                child: FractionallySizedBox(
                  widthFactor: Demo.months == 0 ? 0 : (paid / Demo.months).clamp(0.0, 1.0),
                  heightFactor: 1,
                  child: DecoratedBox(decoration: BoxDecoration(borderRadius: BorderRadius.circular(99), gradient: const LinearGradient(colors: [Color(0xFFE2BE68), Color(0xFFFBE6A6)]))),
                ),
              ),
            ),
          ),
          const SizedBox(height: 8),
          Text('$paid / ${Demo.months} ${Demo.silver ? 'மாதம்' : 'தவணை'}${done ? ' · நிறைவு ✓' : ''}', textAlign: TextAlign.center, style: serif(18, color: C.goldSoft, weight: FontWeight.w700)),
            ]),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
            child: Column(children: [
          const SizedBox(height: 16),
          const MonthGrid(),
          const SizedBox(height: 14),
          const Divider(height: 1, color: C.line),
          const SizedBox(height: 12),
          IntrinsicHeight(
            child: Row(children: [
              Expanded(child: _dateCell(Icons.calendar_month, 'சேர்ந்த நாள்', Demo.startText, C.ink)),
              Container(width: 1.4, margin: const EdgeInsets.symmetric(horizontal: 8, vertical: 4), color: C.gold),
              Expanded(child: _dateCell(Icons.diamond, 'நகை வாங்கலாம்', Demo.buyMonth, C.navy)),
            ]),
          ),
          // 6. average rate (gram schemes) — a plain fact, no promise
          if (Demo.grams && avg > 0) ...[
            const SizedBox(height: 12),
            InfoBox(
              padding: const EdgeInsets.fromLTRB(12, 10, 12, 10),
              child: Row(children: [
                const Icon(Icons.scale_outlined, size: 20, color: C.goldText),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text('நீங்கள் தங்கம் சேர்த்த சராசரி விலை', style: sans(12.5, color: C.mute)),
                    Text('${_inr(avg)} / கிராம்', style: sans(15, weight: FontWeight.w700)),
                    if (Demo.gold22 > 0) Text('இன்றைய 22K விலை ${rupees(Demo.gold22)} / கிராம்', style: sans(12, color: C.mute, height: 1.5)),
                  ]),
                ),
              ]),
            ),
          ],
          if (done && !Demo.silver && paid > 0) ...[
            const SizedBox(height: 14),
            GoldShine(
              loop: true,
              child: PrimaryButton('🎉 நிறைவு வாழ்த்து அட்டை', gold: true, onTap: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => const ShareCardPage(certificate: true)))),
            ),
          ],
            ]),
          ),
        ]),
      ),
      const SizedBox(height: 16),
      // next instalment
      LuxCard(
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Row(children: [
            Expanded(
                child: Text(
                    done
                        ? 'திட்டம்'
                        : Demo.silver
                            ? 'இந்த மாதம் (${Demo.paidThisMonth ? paid : paid + 1}/${Demo.months})'
                            : (Demo.paidThisMonth ? 'அடுத்த தவணை (${paid + 1}/${Demo.months})' : 'தவணை (${paid + 1}/${Demo.months})'),
                    style: sans(13, color: C.mute))),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 2),
              decoration: BoxDecoration(borderRadius: BorderRadius.circular(99), border: Border.all(color: stColor.withValues(alpha: .45))),
              child: Text(done ? 'முடிந்தது ✓' : st, style: sans(12, color: done ? C.green : stColor, weight: FontWeight.w700)),
            ),
          ]),
          const SizedBox(height: 6),
          Text(
              done
                  ? 'எல்லா தவணையும் முடிந்தது'
                  : (Demo.fixed
                      ? rupees(Demo.monthly)
                      : (Demo.silver ? (Demo.paidThisMonth ? rupees(Demo.thisMonthTotal) : '₹100 முதல்') : 'உங்க விருப்பத் தொகை')),
              style: serif(done || (!Demo.fixed && !(Demo.silver && Demo.paidThisMonth)) ? 22 : 30)),
          if (!done && Demo.silver) ...[
            const SizedBox(height: 4),
            Text(Demo.paidThisMonth ? 'இந்த மாதம் எத்தனை முறை வேண்டுமானாலும் மேலும் சேர்க்கலாம் (₹100 முதல்).' : 'இந்த மாதம் ₹100 முதல் எத்தனை முறை வேண்டுமானாலும் சேர்க்கலாம்.',
                style: sans(13, color: C.mute, height: 1.5)),
          ],
          if (!done && !Demo.silver) ...[
            const SizedBox(height: 4),
            Row(children: [
              const Icon(Icons.event_outlined, size: 16, color: C.mute),
              const SizedBox(width: 6),
              Expanded(child: Text(Demo.dueText, style: sans(13, color: C.mute))),
            ]),
          ],
          if (canPay) ...[
            const SizedBox(height: 10),
            Row(children: [
              const Icon(Icons.south_rounded, size: 16, color: C.goldText),
              const SizedBox(width: 6),
              Expanded(child: Text('செலுத்த, காசை வலப்பக்கமாக இழுக்கவும்', style: sans(12.5, color: C.goldText, weight: FontWeight.w600))),
            ]),
          ],
        ]),
      ),
      const SizedBox(height: 18),
      // 4. tabs
      Container(
        padding: const EdgeInsets.all(4),
        decoration: BoxDecoration(color: const Color(0xFFF1E8D2), borderRadius: BorderRadius.circular(14)),
        child: Row(children: [
          for (final (i, t) in [(0, Demo.silver ? 'மாதங்கள் (${Demo.paidCount})' : 'தவணைகள் (${Demo.payments.length})'), (1, 'Referral பரிசு')])
            Expanded(
              child: Semantics(
                selected: _tab == i,
                button: true,
                child: GestureDetector(
                  onTap: () => setState(() => _tab = i),
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 200),
                    padding: const EdgeInsets.symmetric(vertical: 11),
                    decoration: BoxDecoration(
                      color: _tab == i ? C.paper : Colors.transparent,
                      borderRadius: BorderRadius.circular(11),
                      boxShadow: _tab == i ? const [BoxShadow(color: Color(0x14000000), blurRadius: 6, offset: Offset(0, 2))] : null,
                    ),
                    child: Text(t, textAlign: TextAlign.center, style: sans(14, color: _tab == i ? C.navy : C.mute, weight: FontWeight.w700)),
                  ),
                ),
              ),
            ),
        ]),
      ),
      const SizedBox(height: 12),
      if (_tab == 0) ...[
        LuxCard(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: Demo.payments.isEmpty
              ? Padding(padding: const EdgeInsets.all(18), child: Text('இன்னும் தவணை எதுவும் இல்லை. முதல் தவணை கட்டியதும் இங்கே தெரியும்.', style: sans(13.5, color: C.mute, height: 1.6)))
              : Builder(builder: (_) {
                  final ps = Demo.payments;
                  if (!Demo.silver) {
                    return Column(children: [for (var i = 0; i < ps.length; i++) PaymentRow(ps[i], last: i == ps.length - 1, receipt: true)]);
                  }
                  // silver: one block per month — "நவம்பர் 2026 · 2 முறை · ₹1,200", then each payment
                  final groups = <String, List<List<Object>>>{};
                  for (final x in ps) {
                    (groups[x[0] as String] ??= []).add(x);
                  }
                  final keys = groups.keys.toList();
                  return Column(children: [
                    for (var g = 0; g < keys.length; g++) ...[
                      _MonthHead(groups[keys[g]]!, first: g == 0),
                      for (var i = 0; i < groups[keys[g]]!.length; i++)
                        Padding(
                          padding: const EdgeInsets.only(left: 22),
                          child: PaymentRow(groups[keys[g]]![i], last: g == keys.length - 1 && i == groups[keys[g]]!.length - 1, receipt: true, entry: true),
                        ),
                    ],
                  ]);
                }),
        ),
        // 5. full statement
        if (Demo.payments.isNotEmpty) ...[
          const SizedBox(height: 14),
          OutlineBtn('கணக்கு அறிக்கை (PDF)', icon: Icons.picture_as_pdf_outlined, onTap: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => const StatementPage()))),
        ],
        // 6. last month / scheme complete → book a shop visit to choose jewellery
        if (app.loggedIn && app.demoPb == null && Demo.paidCount > 0 && Demo.months - Demo.paidCount <= 1) ...[
          const SizedBox(height: 14),
          visitCard(context),
        ],
      ] else
        referralCard(context),
    ]));
  }

  Widget _dateCell(IconData icon, String k, String v, Color vc) => Row(children: [
        Icon(icon, size: 30, color: C.navy),
        const SizedBox(width: 8),
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            FittedBox(fit: BoxFit.scaleDown, alignment: Alignment.centerLeft, child: Text(k, maxLines: 1, style: sans(14, color: C.ink, weight: FontWeight.w600))),
            FittedBox(fit: BoxFit.scaleDown, alignment: Alignment.centerLeft, child: Text(v, maxLines: 1, style: serif(20, color: vc, weight: FontWeight.w700))),
          ]),
        ),
      ]);

  Widget _stat(String v, String l) => Expanded(
        child: Column(children: [
          Text(v, style: serif(22)),
          Text(l, style: sans(12, color: C.mute)),
        ]),
      );


  /// Online payment runs on the website (same Cashfree flow, same database checks).
  Future<void> _pay(BuildContext context) async {
    if (app.demoPb != null) {
      showNote(context, 'இது மாதிரி Passbook. உண்மையான பணம் எதுவும் கட்டப்படாது.');
      return;
    }
    final ok = await Navigator.of(context).push<bool>(MaterialPageRoute(builder: (_) => const PayPage()));
    if (ok == true) app.refreshPassbook();
  }

  // ignore: unused_element
  void _demoPay(BuildContext context) {
    showModalBottomSheet(
      context: context,
      backgroundColor: C.ivory,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(24, 24, 24, 20),
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            TweenAnimationBuilder<double>(
              tween: Tween(begin: .4, end: 1),
              duration: const Duration(milliseconds: 520),
              curve: Curves.elasticOut,
              builder: (_, v, child) => Transform.scale(scale: v, child: child),
              child: Container(
                width: 72,
                height: 72,
                decoration: const BoxDecoration(shape: BoxShape.circle, color: C.green),
                child: const Icon(Icons.check, color: Colors.white, size: 40),
              ),
            ),
            const SizedBox(height: 12),
            Text('${rupees(Demo.monthly)} சேமிப்பில் சேர்ந்தது ✓', style: serif(20)),
            const SizedBox(height: 6),
            Text('இது மாதிரி மட்டும். உண்மையான பணப் பரிவர்த்தனை நடைபெறவில்லை.', style: sans(13.5, color: C.mute)),
            const SizedBox(height: 16),
            SizedBox(width: double.infinity, child: PrimaryButton('சரி', onTap: () => Navigator.of(ctx).pop())),
          ]),
        ),
      ),
    );
    HapticFeedback.mediumImpact();
  }

}


void showReceipt(BuildContext context, List<Object> p) {
  final n = p[0] as String, date = p[1] as String, amt = p[2] as int, g = p[3] as double;
  final rate = p.length > 4 ? p[4] as double : 0.0;
  final mon = p.length > 5 ? p[5] as String : '';
  final key = GlobalKey();
  final rows = [
    ['பெயர்', Demo.name],
    if (Demo.member.isNotEmpty) ['கணக்கு எண்', Demo.member],
    ['திட்டம்', Demo.scheme],
    if (Demo.silver) ...[
      ['மாதம்', '${p.length > 5 ? p[5] : ''} ($n / ${Demo.months})'],
      if (p.length > 7) ['இந்த மாத வரவு', '${p[7]}'],
    ] else
      ['தவணை எண்', '$n / ${Demo.months}'],
    if (mon.isNotEmpty && !Demo.silver) ['தவணை மாதம்', mon],
    ['செலுத்திய தேதி', date],
    ['தொகை', rupees(amt)],
    if (g > 0 && rate > 0) ['அன்றைய விலை', '${_inr(rate)} / கிராம்'],
    if (g > 0) ['சேர்ந்த தங்கம்', '${g.toStringAsFixed(3)} கிராம்'],
  ];
  final text = 'சுப்புலட்சுமி தங்க மாளிகை · தவணை ரசீது\n${Demo.name} · ${Demo.scheme}\n${Demo.silver ? 'மாதம் $n/${Demo.months}${p.length > 7 ? ' · வரவு ${p[7]}' : ''}' : 'தவணை $n'} · $date\nதொகை ${rupees(amt)}${g > 0 ? '\nதங்கம் ${g.toStringAsFixed(3)} கி' : ''}';
  showModalBottomSheet(
    context: context,
    backgroundColor: C.ivory,
    isScrollControlled: true,
    shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
    builder: (ctx) => SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 16, 20, 18),
        child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          RepaintBoundary(
            key: key,
            child: Container(
              padding: const EdgeInsets.fromLTRB(18, 16, 18, 14),
              decoration: BoxDecoration(color: const Color(0xFFFFFBF2), borderRadius: BorderRadius.circular(18), border: Border.all(color: C.goldLine)),
              child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                // 2026-12-21 redesign: Lakshmi coin + "தவணை ரசீது" (same as the payment receipt)
                Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                  Container(width: 46, height: 46, decoration: BoxDecoration(shape: BoxShape.circle, border: Border.all(color: C.gold, width: 1.2)), child: ClipOval(child: Image.asset('assets/coin_hd.png', fit: BoxFit.cover))),
                  Container(width: 1.3, height: 36, margin: const EdgeInsets.symmetric(horizontal: 12), color: C.gold),
                  HeavyText('தவணை ரசீது', weight: .02, style: serif(23, color: C.navy, weight: FontWeight.w700)),
                ]),
                const SizedBox(height: 4),
                const LotusDivider(width: 40),
                const SizedBox(height: 6),
                for (final r in rows)
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 5),
                    child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      SizedBox(width: 132, child: Text(r[0], style: sans(13.5, color: C.mute))),
                      Expanded(child: Text(r[1], style: r[0] == 'தொகை' ? serif(18, color: C.navy, weight: FontWeight.w700) : sans(14.5, weight: FontWeight.w700))),
                    ]),
                  ),
                const Divider(height: 22, color: C.line),
                Text('சுப்புலட்சுமி தங்க மாளிகை · புளியங்குடி · 97919 18344', textAlign: TextAlign.center, style: sans(11.5, color: C.mute)),
              ]),
            ),
          ),
          const SizedBox(height: 14),
          PrimaryButton('படமாக பகிர்', icon: Icons.share_outlined, onTap: () => shareImage(context, key, text, 'receipt-$n.png')),
          const SizedBox(height: 8),
          OutlineBtn('எழுத்தாக WhatsApp-ல் அனுப்ப', onTap: () {
            Navigator.of(ctx).pop();
            shareWhatsApp(context, text);
          }),
        ]),
      ),
    ),
  );
}


Widget _page(String title, Widget body) => Builder(
      builder: (context) => Scaffold(
        backgroundColor: Colors.transparent,
        appBar: stmBar(title),
        body: AnimatedBuilder(animation: app, builder: (_, __) => body),
      ),
    );

/// என் விவரம் — opened from the கணக்கு tab.
class MyDetailsPage extends StatelessWidget {
  const MyDetailsPage({super.key});
  @override
  Widget build(BuildContext context) {
    final m = app.mobile;
    Widget row(String k, String v) => Padding(
          padding: const EdgeInsets.symmetric(vertical: 10),
          child: Row(children: [
            SizedBox(width: 130, child: Text(k, style: sans(13.5, color: C.mute))),
            Expanded(child: Text(v, style: sans(14.5, weight: FontWeight.w600))),
          ]),
        );
    return _page('என் விவரம்', ListView(padding: const EdgeInsets.fromLTRB(16, 18, 16, 24), children: [
      LuxCard(
        child: Column(children: [
          Row(children: [
            Container(
              width: 56,
              height: 56,
              alignment: Alignment.center,
              decoration: BoxDecoration(shape: BoxShape.circle, border: Border.all(color: C.gold, width: 1.5)),
              child: Text(Demo.name.characters.first, style: serif(24)),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(Demo.name, style: serif(20)),
                Text('${Demo.scheme} திட்டம்', style: sans(13, color: C.mute)),
              ]),
            ),
          ]),
          const SizedBox(height: 8),
          const Divider(color: C.line),
          row('மொபைல்', m.length == 10 ? '+91 ${m.substring(0, 5)} ${m.substring(5)}' : '—'),
          row('உறுப்பினர் எண்', Demo.member),
          row('சேர்ந்த நாள்', taDate((app.pb?['start'] ?? '').toString())),
          row('நகை வாங்கலாம்', Demo.buyMonth),
        ]),
      ),
      const SizedBox(height: 16),
      const KycCard(),
      const SizedBox(height: 16),
      LuxCard(
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Text('கணக்கை நீக்க கோரிக்கை', style: serif(17)),
          const SizedBox(height: 6),
          Text('உங்கள் கணக்கையும் தகவல்களையும் நீக்க App வழியாகவே கடைக்கு கோரிக்கை அனுப்பலாம். கடை உங்களைத் தொடர்பு கொண்டு உறுதி செய்யும்.', style: sans(13.5, color: C.mute, height: 1.6)),
          const SizedBox(height: 12),
          SizedBox(
            height: 46,
            child: OutlinedButton(
              onPressed: () => requestAccountDeletion(context),
              style: OutlinedButton.styleFrom(
                foregroundColor: C.red,
                side: const BorderSide(color: C.red, width: 1.4),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
              ),
              child: Text('கணக்கை நீக்க கோரிக்கை அனுப்பு', style: sans(14.5, color: C.red, weight: FontWeight.w700)),
            ),
          ),
        ]),
      ),
    ]));
  }
}

/// "முந்தைய திட்டங்கள்" — schemes finished before this one (gold_history RPC, summary only).
class _PastSchemes extends StatefulWidget {
  const _PastSchemes();
  @override
  State<_PastSchemes> createState() => _PastSchemesState();
}

class _PastSchemesState extends State<_PastSchemes> {
  List<dynamic> h = [];
  @override
  void initState() {
    super.initState();
    if (app.demoPb == null && app.loggedIn) {
      Api.rpc('gold_history', {'p_mobile': app.mobile, 'p_pin': app.pin}).then((d) {
        if (mounted && d is Map && d['ok'] == true) setState(() => h = (d['history'] as List?) ?? []);
      }, onError: (_) {});
    }
  }

  @override
  Widget build(BuildContext context) {
    if (h.isEmpty) return const SizedBox.shrink();
    const st = {'redeemed': 'நகை வாங்கப்பட்டது', 'refunded': 'தொகை திருப்பித் தரப்பட்டது', 'nominee': 'Nominee-க்கு வழங்கப்பட்டது'};
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: LuxCard(
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Text('முந்தைய திட்டங்கள்', style: serif(17)),
          const SizedBox(height: 6),
          for (final x in h)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 8),
              child: Row(children: [
                const Icon(Icons.history_rounded, color: C.goldText, size: 20),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text(app.schemeName('${x['scheme']}'), style: sans(14.5, weight: FontWeight.w700)),
                    Text('${taDate('${x['start']}')} – ${taDate('${x['closed_on'] ?? ''}')} · ${st['${x['status']}'] ?? ''}', style: sans(12.5, color: C.mute)),
                  ]),
                ),
                Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
                  Text(rupees(num.tryParse('${x['total']}') ?? 0), style: sans(14.5, weight: FontWeight.w700)),
                  Text('${x['n']} தவணை', style: sans(12.5, color: C.mute)),
                ]),
              ]),
            ),
        ]),
      ),
    );
  }
}

/// Optional KYC (PAN + Aadhaar last 4) for existing customers — gold_kyc RPC (mobile + mPIN checked, masked values only).
class KycCard extends StatefulWidget {
  const KycCard({super.key});
  @override
  State<KycCard> createState() => _KycCardState();
}

class _KycCardState extends State<KycCard> {
  String? pan, aad;
  bool loaded = false;

  @override
  void initState() {
    super.initState();
    _call();
  }

  Future<String> _call({bool save = false, String? p, String? a}) async {
    try {
      final d = await Api.rpc('gold_kyc', {'p_mobile': app.mobile, 'p_pin': app.pin, 'p_save': save, if (save && p != null) 'p_pan': p, if (save) 'p_aadhaar_last4': a ?? ''});
      if (d is Map && d['ok'] == true) {
        if (mounted) {
          setState(() {
            pan = d['pan'] as String?;
            aad = d['aadhaar'] as String?;
            loaded = true;
          });
        }
        return '';
      }
      return '${d is Map ? d['err'] : 'x'}';
    } catch (_) {
      return 'net';
    }
  }

  Future<void> _edit() async {
    final pc = TextEditingController(), ac = TextEditingController(text: aad ?? '');
    String err = '';
    bool busy = false;
    final ok = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      backgroundColor: C.formBg,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, set) => Padding(
          padding: EdgeInsets.fromLTRB(20, 18, 20, MediaQuery.of(ctx).viewInsets.bottom + MediaQuery.of(ctx).padding.bottom + 18),
          child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            Text('KYC விவரம்', style: serif(20)),
            const SizedBox(height: 4),
            Text(pan != null ? 'PAN மாற்ற வேண்டுமென்றால் மட்டும் புதிய எண்ணை உள்ளிடவும்' : 'விருப்பம்', style: sans(13, color: C.mute)),
            const SizedBox(height: 16),
            TextField(
              controller: pc,
              textCapitalization: TextCapitalization.characters,
              maxLength: 10,
              decoration: formDeco(label: pan != null ? 'PAN எண் (இப்போது: $pan)' : 'PAN எண்', hint: 'ABCDE1234F').copyWith(counterText: ''),
              style: sans(15).copyWith(letterSpacing: 1.2),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: ac,
              keyboardType: TextInputType.number,
              maxLength: 4,
              decoration: formDeco(label: 'Aadhaar கடைசி 4 இலக்கம்', hint: 'XXXX XXXX 1234').copyWith(counterText: ''),
              style: sans(15).copyWith(letterSpacing: 2),
            ),
            const SizedBox(height: 8),
            Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
              const Icon(Icons.lock_outline, size: 15, color: C.goldText),
              const SizedBox(width: 6),
              Expanded(child: Text('Aadhaar-ன் கடைசி 4 இலக்கம் மட்டுமே சேமிக்கப்படும். இந்த விவரங்கள் கடை ஊழியர்களுக்கு மட்டுமே தெரியும்.', style: sans(12.5, color: C.mute, height: 1.5))),
            ]),
            if (err.isNotEmpty) Padding(padding: const EdgeInsets.only(top: 8), child: Text(err, style: sans(13.5, color: C.red))),
            const SizedBox(height: 16),
            PrimaryButton(busy ? 'சேமிக்கிறது…' : 'சேமி', busy: busy, onTap: () async {
              if (busy) return;
              final p = pc.text.trim().toUpperCase();
              final a = ac.text.trim();
              if (p.isNotEmpty && !RegExp(r'^[A-Z]{5}[0-9]{4}[A-Z]$').hasMatch(p)) {
                set(() => err = 'PAN எண் சரியில்லை (எ.கா. ABCDE1234F)');
                return;
              }
              if (a.isNotEmpty && !RegExp(r'^[0-9]{4}$').hasMatch(a)) {
                set(() => err = 'Aadhaar-ன் கடைசி 4 இலக்கங்களை மட்டும் உள்ளிடவும்');
                return;
              }
              set(() {
                busy = true;
                err = '';
              });
              final e = await _call(save: true, p: p.isEmpty ? null : p, a: a.isEmpty ? null : a);
              if (!ctx.mounted) return;
              if (e.isEmpty) {
                Navigator.pop(ctx, true);
              } else {
                set(() {
                  busy = false;
                  err = e == 'net' ? 'இணைய இணைப்பைச் சரிபார்க்கவும்.' : 'சேமிக்க முடியவில்லை. விவரங்களைச் சரிபார்க்கவும்.';
                });
              }
            }),
          ]),
        ),
      ),
    );
    pc.dispose();
    ac.dispose();
    if (ok == true && mounted) showNote(context, 'KYC விவரம் சேமிக்கப்பட்டது');
  }

  @override
  Widget build(BuildContext context) {
    final has = pan != null || aad != null;
    return LuxCard(
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Row(children: [
          const Icon(Icons.verified_user_outlined, color: C.navy, size: 22),
          const SizedBox(width: 8),
          Expanded(child: Text('KYC (விருப்பம்)', style: serif(17))),
          if (loaded)
            TextButton(onPressed: _edit, child: Text(has ? 'மாற்ற' : 'சேர்க்க', style: sans(14, color: C.navy, weight: FontWeight.w700))),
        ]),
        const SizedBox(height: 4),
        if (!loaded)
          const Skeleton(height: 14, width: 160)
        else if (!has)
          Text('PAN, Aadhaar விவரம் சேர்த்தால் நகை வாங்கும்போது கடையில் நேரம் மிச்சமாகும்.', style: sans(13.5, color: C.mute, height: 1.6))
        else ...[
          Text('PAN: ${pan ?? '—'}', style: sans(14.5, weight: FontWeight.w600)),
          const SizedBox(height: 4),
          Text('Aadhaar: ${aad != null ? 'XXXX XXXX $aad' : '—'}', style: sans(14.5, weight: FontWeight.w600)),
        ],
      ]),
    );
  }
}

/// Referral — opened from the கணக்கு tab.
Widget _refStat(String v, String l) => Expanded(
      child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
        FittedBox(fit: BoxFit.scaleDown, child: Text(v, style: serif(19, color: C.navy, weight: FontWeight.w700))),
        const SizedBox(height: 2),
        FittedBox(fit: BoxFit.scaleDown, child: Text(l, maxLines: 1, textAlign: TextAlign.center, style: sans(13, color: C.ink, weight: FontWeight.w600))),
      ]),
    );

Widget _refStep(String n, String t) => Padding(
      padding: const EdgeInsets.symmetric(vertical: 5),
      child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Container(
          width: 24,
          height: 24,
          margin: const EdgeInsets.only(top: 1, right: 10),
          alignment: Alignment.center,
          decoration: const BoxDecoration(color: C.navy, shape: BoxShape.circle),
          child: Text(n, style: sans(12.5, color: Colors.white, weight: FontWeight.w700)),
        ),
        Expanded(child: Text(t, style: sans(13.5, color: C.ink, height: 1.6))),
      ]),
    );

class ReferralPage extends StatelessWidget {
  const ReferralPage({super.key});
  @override
  Widget build(BuildContext context) => _page('நண்பரை சேர்க்க', ListView(padding: const EdgeInsets.fromLTRB(16, 18, 16, 24), children: [
        referralCard(context),
      ]));
}

/// Referral card — used on the referral page and in the Passbook "Referral பரிசு" tab.
Widget referralCard(BuildContext context) => LuxCard(
          inner: true,
          padding: const EdgeInsets.all(22),
          child: Column(children: [
            // 2026-12-21 redesign (design image 19-referral): Meenakshi from the character sheet with a gold gift
            SizedBox(
              height: 210,
              child: Stack(alignment: Alignment.bottomCenter, children: [
                Container(width: 230, height: 200, decoration: const BoxDecoration(shape: BoxShape.circle, gradient: RadialGradient(colors: [Color(0xFFFBEBC0), Color(0x00FFFBF2)]))),
                ClipRect(child: SizedBox(width: 170, height: 210, child: FittedBox(fit: BoxFit.fitWidth, alignment: Alignment.topCenter, child: Image.asset('assets/cast/meenakshi.webp', filterQuality: FilterQuality.medium)))),
                Positioned(
                  right: 18,
                  bottom: 14,
                  child: Container(
                    width: 78,
                    height: 78,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      gradient: const LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight, colors: [Color(0xFFF6E2A8), C.gold, Color(0xFFB8893A)]),
                      border: Border.all(color: Colors.white, width: 3),
                      boxShadow: [BoxShadow(color: C.gold.withValues(alpha: .45), blurRadius: 18, offset: const Offset(0, 6))],
                    ),
                    child: const Icon(Icons.card_giftcard_rounded, size: 40, color: C.navy),
                  ),
                ),
              ]),
            ),
            const SizedBox(height: 12),
            FittedBox(fit: BoxFit.scaleDown, child: HeavyText('நண்பரை சேருங்கள்,\nபரிசு பெறுங்கள்', style: serif(28, color: C.navy, weight: FontWeight.w700, height: 1.3))),
            LotusDivider(width: MediaQuery.of(context).size.width * .3, size: 22),
            const SizedBox(height: 4),
            Text('உங்கள் Reference Code-ஐ உங்களுடைய நண்பர்களுக்கு அனுப்புங்கள்.', style: sans(16.5, color: C.ink, weight: FontWeight.w600, height: 1.55), textAlign: TextAlign.center),
            const SizedBox(height: 14),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.fromLTRB(16, 12, 8, 12),
              decoration: BoxDecoration(borderRadius: BorderRadius.circular(20), border: Border.all(color: C.gold, width: 1.6), color: Colors.white),
              child: Column(children: [
                Text('உங்கள் Reference Code', style: serif(18, color: C.ink, weight: FontWeight.w700)),
                Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                  Flexible(child: FittedBox(fit: BoxFit.scaleDown, child: HeavyText(Demo.member.isEmpty ? '—' : Demo.member, weight: .02, style: serif(40, color: C.navy, weight: FontWeight.w700).copyWith(letterSpacing: 2)))),
                  if (Demo.member.isNotEmpty)
                    IconButton(
                      tooltip: 'Copy',
                      onPressed: () {
                        Clipboard.setData(ClipboardData(text: Demo.member));
                        HapticFeedback.selectionClick();
                        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Code copy ஆனது', style: sans(14, color: Colors.white))));
                      },
                      icon: const Icon(Icons.copy_rounded, size: 30, color: C.navy),
                    ),
                ]),
              ]),
            ),
            const SizedBox(height: 16),
            // how it works (wording from the company owner, 10 Nov 2026)
            InfoBox(
              padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                _refStep('1', 'உங்கள் Reference Code-ஐ நண்பருக்கு அனுப்புங்கள்.'),
                _refStep('2', 'அவர்கள் Digigold App-ல் சேரும்போது "Reference code" என்ற box-ல் உங்களுடைய code-ஐ கொடுக்க வேண்டும்.'),
                _refStep('3', 'உங்களுடைய நண்பர் செலுத்தும் முதல் தவணைத் தொகையில் ${Demo.refPct}% உங்களுடைய கணக்கில் பரிசுத் தொகையாக வரவு வைக்கப்படும்.'),
              ]),
            ),
            // live reward numbers from the passbook — shown once a friend has joined
            if (Demo.refCount > 0 || Demo.refEarned > 0) ...[
            const SizedBox(height: 14),
            Container(
              padding: const EdgeInsets.symmetric(vertical: 12),
              decoration: BoxDecoration(color: C.paper, borderRadius: BorderRadius.circular(14), border: Border.all(color: C.cardLine)),
              child: IntrinsicHeight(
                child: Row(children: [
                  _refStat('${Demo.refCount}', 'சேர்ந்த நண்பர்கள்'),
                  const VerticalDivider(width: 1, color: C.line2),
                  _refStat(rupees(Demo.refEarned), 'மொத்த பரிசு'),
                  const VerticalDivider(width: 1, color: C.line2),
                  _refStat(rupees(Demo.refPending), 'பாக்கி'),
                ]),
              ),
            ),
            if (Demo.refGiven > 0) ...[
              const SizedBox(height: 6),
              Text('வரவு வைத்தது: ${rupees(Demo.refGiven)}', style: sans(12.5, color: C.green, weight: FontWeight.w600)),
            ],
            ],
            const SizedBox(height: 14),
            SizedBox(width: double.infinity, child: PrimaryButton('WhatsApp-ல் பகிர்', icon: Icons.chat_rounded, onTap: () => shareWhatsApp(context, 'சுப்புலட்சுமி தங்கமாளிகை தங்கநகை சேமிப்புத் திட்டத்தில் சேருங்கள்! App-ல் சேரும்போது "Reference code" box-ல் என் code ${Demo.member} கொடுங்கள்.\n${appLink()}'))),
          ]),
        );


/// Recent online payments that are not confirmed yet (Step 5, 2026-12-22).
/// "சரிபார்க்கப்படுகிறது" (pending, amber) or "தோல்வி" (failed, red). Paid ones are already in the passbook.
/// The server re-checks open orders with Cashfree first, so a payment that went through is recorded and
/// the passbook refreshes.
class PendingPayments extends StatefulWidget {
  const PendingPayments({super.key});
  @override
  State<PendingPayments> createState() => _PendingPaymentsState();
}

class _PendingPaymentsState extends State<PendingPayments> {
  List<Map<String, dynamic>> orders = [];

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final before = Demo.paidCount;
    final d = await PayApi.call({'action': 'orders', 'mobile': app.mobile, 'pin': app.pin});
    if (!mounted || d['ok'] != true) return;
    final l = (d['orders'] is List ? d['orders'] as List : const []).map((e) => Map<String, dynamic>.from(e)).toList();
    setState(() => orders = l);
    // a pending payment the server just recorded → refresh the passbook once
    await app.refreshPassbook();
    if (mounted && Demo.paidCount > before) showNote(context, 'உங்கள் தவணை பதிவாகிவிட்டது');
  }

  @override
  Widget build(BuildContext context) {
    if (orders.isEmpty) return const SizedBox.shrink();
    return Column(children: [
      for (final o in orders) _card(o),
      const SizedBox(height: 6),
    ]);
  }

  Widget _card(Map<String, dynamic> o) {
    final failed = o['status'] == 'failed';
    final at = DateTime.fromMillisecondsSinceEpoch((o['at'] as num?)?.toInt() ?? 0, isUtc: true).add(const Duration(hours: 5, minutes: 30));
    final when = '${at.day} ${taMonth(at.month)} · ${at.hour % 12 == 0 ? 12 : at.hour % 12}:${at.minute.toString().padLeft(2, '0')} ${at.hour < 12 ? 'AM' : 'PM'}';
    final fg = failed ? C.red : const Color(0xFF9A5B00);
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
      decoration: BoxDecoration(
        color: failed ? const Color(0xFFFDECEC) : const Color(0xFFFFF4DF),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: failed ? const Color(0xFFE7A5A5) : const Color(0xFFE0A33A), width: 1.4),
      ),
      child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Icon(failed ? Icons.cancel_rounded : Icons.hourglass_top_rounded, color: fg, size: 30),
        const SizedBox(width: 12),
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            FittedBox(fit: BoxFit.scaleDown, alignment: Alignment.centerLeft, child: Text(failed ? 'பணம் செலுத்துதல் தோல்வி' : 'பணம் சரிபார்க்கப்படுகிறது', maxLines: 1, style: serif(18, color: fg, weight: FontWeight.w700))),
            const SizedBox(height: 2),
            Row(children: [
              Expanded(child: Text(when, style: sans(13.5, color: C.mute, weight: FontWeight.w600))),
              Text(rupees((o['amount'] as num?) ?? 0), style: serif(19, color: C.ink, weight: FontWeight.w700)),
            ]),
            const SizedBox(height: 4),
            Text(
              failed
                  ? 'தவணை பதிவாகவில்லை. வங்கியில் பணம் எடுக்கப்பட்டிருந்தால் சில நாட்களில் தானாகத் திரும்ப வரும். மீண்டும் செலுத்தலாம்.'
                  : 'வங்கியிடம் இருந்து உறுதி வர காத்திருக்கிறோம். மீண்டும் பணம் கட்ட வேண்டாம்; உறுதியானதும் தானாக Passbook-ல் சேரும்.',
              style: sans(14, color: C.ink, height: 1.5),
            ),
          ]),
        ),
      ]),
    );
  }
}
