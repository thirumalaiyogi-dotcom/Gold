import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_cashfree_pg_sdk/api/cferrorresponse/cferrorresponse.dart';
import 'package:flutter_cashfree_pg_sdk/api/cfpayment/cfwebcheckoutpayment.dart';
import 'package:flutter_cashfree_pg_sdk/api/cfpaymentgateway/cfpaymentgatewayservice.dart';
import 'package:flutter_cashfree_pg_sdk/api/cfsession/cfsession.dart';
import 'package:flutter_cashfree_pg_sdk/utils/cfenums.dart';
import 'package:flutter_cashfree_pg_sdk/utils/cfexceptions.dart';

import 'api.dart';
import 'share_card.dart' show shareImage;
import 'main.dart';
import 'usage.dart';
import 'ui.dart';

/// Error texts — same as the website (PAYERR).
const payErr = {
  'paid_month': 'இந்த மாத தவணை ஏற்கனவே செலுத்தப்பட்டுள்ளது.',
  'done': 'அனைத்து தவணைகளும் செலுத்தப்பட்டுவிட்டன.',
  'auth': 'மீண்டும் உள்நுழைந்து முயற்சிக்கவும்.',
  'fixed': 'இந்தத் திட்டத்தில் தவணைத் தொகையை மாற்ற இயலாது.',
  'no_keys': 'Online payment தற்போது கிடைக்கவில்லை. கடையை அணுகவும்.',
  'net': 'இணைய இணைப்பு இல்லை. மீண்டும் முயற்சிக்கவும்.',
  'sandbox': 'இது சோதனைப் பணம். தவணையாகப் பதிவாகாது.',
  'dup_paid': 'இந்த மாத தவணை ஏற்கனவே பதிவாகியுள்ளதால், இந்தத் தொகை தவணையாகச் சேர்க்கப்படவில்லை. தொகை திருப்பித் தரப்படும்; கடையை அணுகவும்.',
};

/// In-app payment: amount → Cashfree checkout inside the app → verify → Passbook refresh.
class PayPage extends StatefulWidget {
  const PayPage({super.key});
  @override
  State<PayPage> createState() => _PayPageState();
}

enum _St { form, busy, ok, fail }

class _PayPageState extends State<PayPage> {
  final cf = CFPaymentGatewayService();
  final amount = TextEditingController();
  _St st = _St.form;
  String msg = '';
  String env = 'sandbox';
  String orderId = '';
  int paidAmount = 0;
  bool settling = false;

  int get minAmt => Demo.silver ? 100 : 1000;

  @override
  void initState() {
    super.initState();
    if (Demo.fixed && Demo.monthly > 0) amount.text = '${Demo.monthly}';
    cf.setCallback(_onVerify, _onError);
    // TEMP-SHOT (removed before merge): show the success screen for the design screenshot
    if (Uri.base.queryParameters['shot_paid'] == '1') {
      st = _St.ok;
      paidAmount = 1000;
      orderId = 'STM/26/0912';
    }
  }

  @override
  void dispose() {
    amount.dispose();
    super.dispose();
  }

  void _onVerify(String oid) => _settle(oid);
  void _onError(CFErrorResponse e, String oid) => _settle(oid, cancelled: true, why: e.getMessage());

  Future<void> _start() async {
    final a = int.tryParse(amount.text.trim()) ?? 0;
    if (a < minAmt || a > 100000) {
      setState(() => msg = 'தொகை ${rupees(minAmt)} முதல் ₹1,00,000 வரை இருக்க வேண்டும்.');
      return;
    }
    if (!app.loggedIn || app.pin.isEmpty) {
      setState(() => msg = payErr['auth']!);
      return;
    }
    FocusScope.of(context).unfocus();
    setState(() {
      st = _St.busy;
      msg = 'தயார் செய்கிறோம்…';
    });
    Usage.screen('Payment');
    final d = await PayApi.call({'action': 'create', 'mobile': app.mobile, 'pin': app.pin, 'amount': a});
    if (!mounted) return;
    if (d['ok'] != true) {
      final e = '${d['err']}';
      setState(() {
        st = _St.form;
        msg = e == 'amount' ? 'தொகை ${rupees(d['min'] ?? minAmt)} முதல் ₹1,00,000 வரை இருக்க வேண்டும்.' : (payErr[e] ?? 'Payment தொடங்க இயலவில்லை ($e)');
      });
      return;
    }
    orderId = '${d['order_id']}';
    env = '${d['env']}';
    paidAmount = a;
    setState(() => msg = 'Payment பக்கம் திறக்கிறது…');
    try {
      final session = CFSessionBuilder()
          .setEnvironment(env == 'production' ? CFEnvironment.PRODUCTION : CFEnvironment.SANDBOX)
          .setOrderId(orderId)
          .setPaymentSessionId('${d['session']}')
          .build();
      final web = CFWebCheckoutPaymentBuilder().setSession(session).build();
      cf.doPayment(web);
    } on CFException catch (e) {
      setState(() {
        st = _St.form;
        msg = 'Payment திறக்க இயலவில்லை: ${e.message}';
      });
    }
  }

  /// Ask the server (cf-pay verify) — never trust the client callback alone.
  Future<void> _settle(String oid, {bool cancelled = false, String? why}) async {
    if (settling) return;
    settling = true;
    if (mounted) setState(() => msg = 'சரிபார்க்கிறோம்…');
    for (var i = 0; i < 4; i++) {
      final d = await PayApi.call({'action': 'verify', 'order_id': oid.isEmpty ? orderId : oid});
      if (d['ok'] == true && d['paid'] == true) {
        HapticFeedback.heavyImpact();
        await app.refreshPassbook();
        if (mounted) setState(() => st = _St.ok);
        settling = false;
        return;
      }
      if (d['ok'] != true && (d['err'] == 'sandbox' || d['err'] == 'dup_paid')) {
        if (mounted) {
          setState(() {
            st = _St.fail;
            msg = payErr[d['err']]!;
          });
        }
        settling = false;
        return;
      }
      if (d['ok'] == true && d['paid'] != true && d['status'] != 'ACTIVE') break;
      if (cancelled && i == 0) break; // closed without paying
      await Future.delayed(const Duration(milliseconds: 2500));
    }
    if (mounted) {
      setState(() {
        st = cancelled ? _St.form : _St.fail;
        msg = cancelled
            ? 'Payment நிறைவடையவில்லை. மீண்டும் முயற்சிக்கவும்.'
            : 'பணம் இன்னும் உறுதியாகவில்லை. உங்கள் கணக்கிலிருந்து பணம் எடுக்கப்பட்டிருந்தால், சில நிமிடங்களில் தானாகப் பதிவாகும். இல்லையெனில் கடையை அணுகவும்.';
      });
    }
    settling = false;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.transparent,
      appBar: st == _St.ok ? null : stmBar('தவணை செலுத்த'),
      body: SafeArea(child: st == _St.ok ? _done() : (st == _St.fail ? _failed() : _form())),
    );
  }

  // 2026-12-21 redesign (design image 10-pay): velvet card with scheme, name and the amount;
  // amount tiles; soft green "UPI · Card · Net Banking" card; Cashfree line; big maroon pay pill.
  Widget _form() {
    final chips = Demo.silver ? [100, 500, 1000] : [1000, 2000, 5000];
    final busy = st == _St.busy;
    final a = int.tryParse(amount.text) ?? 0;
    final fixed = Demo.fixed && Demo.monthly > 0;
    Widget tile(int v) {
      final on = amount.text == '$v';
      return Expanded(
        child: Semantics(
          button: true,
          selected: on,
          child: GestureDetector(
            onTap: busy || fixed
                ? null
                : () {
                    tapFeel();
                    setState(() {
                      amount.text = '$v';
                      msg = '';
                    });
                  },
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 180),
              height: 92,
              decoration: BoxDecoration(
                color: on ? C.navy : const Color(0xFFFFFBF2),
                borderRadius: BorderRadius.circular(18),
                border: Border.all(color: on ? C.gold : const Color(0xFFE6CF94), width: on ? 2.2 : 1.4),
                boxShadow: on ? const [BoxShadow(color: Color(0x336E1423), blurRadius: 10, offset: Offset(0, 4))] : const [],
              ),
              child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
                if (on) const Icon(Icons.check_circle, size: 24, color: Colors.white),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 6),
                  child: FittedBox(fit: BoxFit.scaleDown, child: Text(rupees(v), maxLines: 1, style: serif(24, color: on ? Colors.white : C.navy, weight: FontWeight.w700))),
                ),
              ]),
            ),
          ),
        ),
      );
    }

    return ListView(padding: const EdgeInsets.fromLTRB(16, 8, 16, 24), children: [
      Container(
        padding: const EdgeInsets.fromLTRB(18, 20, 18, 20),
        decoration: schemeBgDeco(silver: Demo.silver, radius: BorderRadius.circular(22), frame: Border.all(color: const Color(0xB3D6B56D), width: 1.4), shadow: const [BoxShadow(color: Color(0x336E1423), blurRadius: 18, offset: Offset(0, 8))]),
        child: Column(children: [
          FittedBox(fit: BoxFit.scaleDown, child: GoldText('${Demo.scheme} திட்டம்', style: serif(28, weight: FontWeight.w700))),
          const SizedBox(height: 10),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 30, vertical: 6),
            decoration: BoxDecoration(borderRadius: BorderRadius.circular(99), gradient: const LinearGradient(colors: [Color(0xFFFBE6A6), Color(0xFFE2BE68)])),
            child: Text(Demo.name, style: serif(22, color: C.navy2, weight: FontWeight.w700)),
          ),
          Container(height: 1.4, margin: const EdgeInsets.fromLTRB(30, 14, 30, 6), color: const Color(0xB3E2BE68)),
          FittedBox(fit: BoxFit.scaleDown, child: HeavyText(a > 0 ? rupees(a) : '₹ —', weight: .02, style: serif(54, color: Colors.white, weight: FontWeight.w700))),
          if (fixed) Text('மாதத் தவணை (நிலையானது)', style: sans(13.5, color: C.goldSoft, weight: FontWeight.w600)),
        ]),
      ),
      if (!fixed) ...[
        const SizedBox(height: 16),
        Row(children: [
          for (var k = 0; k < chips.length; k++) ...[
            if (k > 0) const SizedBox(width: 12),
            tile(chips[k]),
          ],
        ]),
        const SizedBox(height: 12),
        TextField(
          controller: amount,
          enabled: !busy,
          keyboardType: TextInputType.number,
          inputFormatters: [FilteringTextInputFormatter.digitsOnly, LengthLimitingTextInputFormatter(6)],
          style: serif(20, color: C.navy, weight: FontWeight.w700),
          decoration: formDeco(label: 'அல்லது வேறு தொகை', hint: '${rupees(minAmt)} – ₹1,00,000', icon: Icons.currency_rupee_rounded),
          onChanged: (_) => setState(() => msg = ''),
        ),
      ],
      const SizedBox(height: 16),
      // payment options shown as a soft green card; the gateway page itself picks the method
      Container(
        padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 8),
        decoration: BoxDecoration(color: const Color(0xFFEDF7E3), borderRadius: BorderRadius.circular(20), border: Border.all(color: const Color(0xFFC9E3B4), width: 1.4)),
        child: IntrinsicHeight(
          child: Row(children: [
            for (final (i, o) in const [(0, [Icons.double_arrow_rounded, 'UPI']), (1, [Icons.credit_card, 'Card']), (2, [Icons.account_balance, 'Net Banking'])]) ...[
              if (i > 0) Container(width: 1.4, margin: const EdgeInsets.symmetric(vertical: 6), color: C.gold),
              Expanded(
                child: Column(children: [
                  Icon(o[0] as IconData, color: C.navy, size: 36),
                  const SizedBox(height: 6),
                  FittedBox(fit: BoxFit.scaleDown, child: Text(o[1] as String, maxLines: 1, style: sans(17, color: C.navy, weight: FontWeight.w700))),
                ]),
              ),
            ],
          ]),
        ),
      ),
      const SizedBox(height: 18),
      Row(mainAxisAlignment: MainAxisAlignment.center, children: [
        const Icon(Icons.lock, size: 22, color: C.navy),
        const SizedBox(width: 8),
        Flexible(child: Text('Cashfree மூலம் பாதுகாப்பான payment', textAlign: TextAlign.center, style: sans(15.5, color: C.ink, weight: FontWeight.w600))),
      ]),
      const SizedBox(height: 14),
      if (msg.isNotEmpty)
        Padding(
          padding: const EdgeInsets.only(bottom: 12),
          child: Text(msg, textAlign: TextAlign.center, style: sans(14, color: busy ? C.mute : C.red, height: 1.5)),
        ),
      busy
          ? const Center(child: Padding(padding: EdgeInsets.all(8), child: CircularProgressIndicator(color: C.navy)))
          : SizedBox(
              height: 60,
              child: ElevatedButton(
                onPressed: () {
                  tapFeel();
                  _start();
                },
                style: ElevatedButton.styleFrom(backgroundColor: C.navy, foregroundColor: Colors.white, elevation: 3, shadowColor: const Color(0x556E1423), shape: const StadiumBorder(side: BorderSide(color: C.gold, width: 2))),
                child: FittedBox(fit: BoxFit.scaleDown, child: Text(a > 0 ? '${rupees(a)} செலுத்து' : 'தொடரவும்', style: serif(24, color: Colors.white, weight: FontWeight.w700))),
              ),
            ),
    ]);
  }

  final _rcpt = GlobalKey();

  // 2026-12-21 redesign (design image 11-success): confetti, Meenakshi and Kavya, the coin with a green tick,
  // "பணம் பெறப்பட்டது", a receipt card with the shop coin, then "பகிர" and "முடிந்தது".
  Widget _done() {
    final now = nowIst();
    final date = '${now.day} ${taMonth(now.month)} ${now.year}';
    final rows = [
      ['ரசீது எண்', orderId.isEmpty ? '—' : orderId],
      ['தேதி', date],
      ['முறை', 'Online'],
      ['தொகை', rupees(paidAmount)],
    ];
    Widget person(String c) => ClipRect(
          child: Align(alignment: Alignment.topCenter, heightFactor: .52, child: Image.asset('assets/cast/$c.webp', height: 420, filterQuality: FilterQuality.medium)),
        );
    return Stack(children: [
      ListView(padding: const EdgeInsets.fromLTRB(18, 6, 18, 24), children: [
        Container(
          height: 270,
          decoration: const BoxDecoration(gradient: RadialGradient(center: Alignment(0, -.2), radius: .9, colors: [Color(0xFFFFF1C9), Color(0x00FBF5E8)])),
          child: Stack(alignment: Alignment.bottomCenter, children: [
            Positioned(left: 0, right: 0, top: 0, child: Row(mainAxisAlignment: MainAxisAlignment.spaceAround, children: [person('meenakshi'), person('kavya')])),
            TweenAnimationBuilder<double>(
              tween: Tween(begin: 0, end: 1),
              duration: const Duration(milliseconds: 700),
              curve: Curves.elasticOut,
              builder: (_, v, child) => Transform.scale(scale: v, child: child),
              child: SizedBox(
                width: 150,
                height: 150,
                child: Stack(children: [
                  Container(
                    decoration: BoxDecoration(shape: BoxShape.circle, boxShadow: [BoxShadow(color: C.gold.withValues(alpha: .55), blurRadius: 26)]),
                    child: GoldShine(loop: true, pause: const Duration(milliseconds: 1600), child: ClipOval(child: Image.asset('assets/coin_hd.png', fit: BoxFit.cover))),
                  ),
                  Positioned(
                    right: 0,
                    bottom: 4,
                    child: Container(
                      width: 46,
                      height: 46,
                      decoration: BoxDecoration(shape: BoxShape.circle, color: C.green, border: Border.all(color: Colors.white, width: 3), boxShadow: const [BoxShadow(color: Color(0x33000000), blurRadius: 6)]),
                      child: const Icon(Icons.check_rounded, color: Colors.white, size: 30),
                    ),
                  ),
                ]),
              ),
            ),
          ]),
        ),
        const SizedBox(height: 14),
        Container(
          padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 16),
          decoration: BoxDecoration(color: const Color(0xFFFFFBF2), borderRadius: BorderRadius.circular(99), border: Border.all(color: C.gold, width: 1.4)),
          child: Center(child: FittedBox(fit: BoxFit.scaleDown, child: HeavyText('பணம் பெறப்பட்டது', weight: .02, style: serif(30, color: C.green, weight: FontWeight.w700)))),
        ),
        const SizedBox(height: 6),
        const LotusDivider(width: 90, size: 22),
        const SizedBox(height: 6),
        RepaintBoundary(
          key: _rcpt,
          child: Container(
            padding: const EdgeInsets.fromLTRB(18, 14, 18, 10),
            decoration: BoxDecoration(color: const Color(0xFFFFFBF2), borderRadius: BorderRadius.circular(22), border: Border.all(color: const Color(0xFFE6CF94), width: 1.4), boxShadow: const [BoxShadow(color: Color(0x14000000), blurRadius: 12, offset: Offset(0, 4))]),
            child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              Row(children: [
                Container(
                  width: 58,
                  height: 58,
                  decoration: BoxDecoration(shape: BoxShape.circle, border: Border.all(color: C.gold, width: 1.4)),
                  child: ClipOval(child: Image.asset('assets/coin_hd.png', fit: BoxFit.cover)),
                ),
                Container(width: 1.4, height: 46, margin: const EdgeInsets.symmetric(horizontal: 14), color: C.gold),
                Expanded(child: FittedBox(fit: BoxFit.scaleDown, alignment: Alignment.centerLeft, child: HeavyText('தவணை ரசீது', textAlign: TextAlign.left, weight: .02, style: serif(28, color: C.navy, weight: FontWeight.w700)))),
              ]),
              Container(height: 1.2, margin: const EdgeInsets.symmetric(vertical: 10), color: const Color(0xFFE6CF94)),
              for (final r in rows)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 4),
                  child: Row(children: [
                    SizedBox(width: 110, child: Text(r[0], style: serif(18, color: C.navy, weight: FontWeight.w600))),
                    Text(':  ', style: serif(18, color: C.ink)),
                    Expanded(
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        alignment: Alignment.centerLeft,
                        child: Text(r[1], maxLines: 1, style: r[0] == 'தொகை' ? serif(32, color: C.navy, weight: FontWeight.w700) : serif(19, color: C.ink, weight: FontWeight.w700)),
                      ),
                    ),
                  ]),
                ),
              const SizedBox(height: 4),
              const LotusDivider(width: 90, size: 20),
            ]),
          ),
        ),
        const SizedBox(height: 18),
        Row(children: [
          Expanded(
            child: SizedBox(
              height: 58,
              child: OutlinedButton(
                onPressed: () => shareImage(context, _rcpt, 'சுப்புலட்சுமி தங்க மாளிகை · தவணை ரசீது\n${Demo.name} · ${Demo.scheme}\n$date · தொகை ${rupees(paidAmount)}', 'receipt.png'),
                style: OutlinedButton.styleFrom(backgroundColor: const Color(0xFFFFFBF2), side: const BorderSide(color: C.gold, width: 1.6), shape: const StadiumBorder()),
                child: Text('பகிர', style: serif(22, color: C.navy, weight: FontWeight.w700)),
              ),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: SizedBox(
              height: 58,
              child: ElevatedButton(
                onPressed: () => Navigator.of(context).pop(true),
                style: ElevatedButton.styleFrom(backgroundColor: C.navy, elevation: 3, shape: const StadiumBorder(side: BorderSide(color: C.gold, width: 1.6))),
                child: Text('முடிந்தது', style: serif(22, color: Colors.white, weight: FontWeight.w700)),
              ),
            ),
          ),
        ]),
      ]),
      const Positioned.fill(child: IgnorePointer(child: GoldConfetti())),
    ]);
  }

  Widget _failed() => Padding(
        padding: const EdgeInsets.all(24),
        child: Column(mainAxisAlignment: MainAxisAlignment.center, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          const Center(child: RingIcon(Icons.info_outline, size: 70)),
          const SizedBox(height: 18),
          Text(msg, textAlign: TextAlign.center, style: sans(15, height: 1.6)),
          if (orderId.isNotEmpty) ...[
            const SizedBox(height: 8),
            Text('Order: $orderId', textAlign: TextAlign.center, style: sans(12, color: C.mute)),
          ],
          const SizedBox(height: 24),
          PrimaryButton('சரி', onTap: () => Navigator.of(context).pop(false)),
        ]),
      );
}
