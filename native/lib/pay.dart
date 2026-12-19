import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_cashfree_pg_sdk/api/cferrorresponse/cferrorresponse.dart';
import 'package:flutter_cashfree_pg_sdk/api/cfpayment/cfwebcheckoutpayment.dart';
import 'package:flutter_cashfree_pg_sdk/api/cfpaymentgateway/cfpaymentgatewayservice.dart';
import 'package:flutter_cashfree_pg_sdk/api/cfsession/cfsession.dart';
import 'package:flutter_cashfree_pg_sdk/utils/cfenums.dart';
import 'package:flutter_cashfree_pg_sdk/utils/cfexceptions.dart';

import 'api.dart';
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
      appBar: stmBar('தவணை செலுத்த'),
      body: SafeArea(child: st == _St.ok ? _done() : (st == _St.fail ? _failed() : _form())),
    );
  }

  Widget _form() {
    final chips = Demo.silver ? [100, 200, 500, 1000] : [1000, 2000, 5000, 10000];
    final busy = st == _St.busy;
    return ListView(padding: const EdgeInsets.fromLTRB(16, 18, 16, 24), children: [
      LuxCard(
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Center(child: Text('${Demo.scheme} திட்டம்', textAlign: TextAlign.center, style: sans(13, color: C.goldText, weight: FontWeight.w700))),
          const SizedBox(height: 4),
          Center(child: Text(Demo.name, textAlign: TextAlign.center, style: serif(21, color: C.navy, weight: FontWeight.w700))),
          const SizedBox(height: 6),
          const LotusDivider(),
          const SizedBox(height: 6),
          Text(Demo.fixed ? 'மாதத் தவணை (நிலையானது)' : 'தொகை', style: sans(13, color: C.mute, weight: FontWeight.w600)),
          const SizedBox(height: 8),
          TextField(
            controller: amount,
            enabled: !busy && !(Demo.fixed && Demo.monthly > 0),
            keyboardType: TextInputType.number,
            inputFormatters: [FilteringTextInputFormatter.digitsOnly, LengthLimitingTextInputFormatter(6)],
            style: serif(28, color: C.navy, weight: FontWeight.w700),
            decoration: formDeco(prefix: '₹ ', prefixStyle: serif(28, color: C.navy, weight: FontWeight.w700), hint: '${minAmt}'),
            onChanged: (_) => setState(() => msg = ''),
          ),
          if (!Demo.fixed) ...[
            const SizedBox(height: 10),
            // amount tiles (mockup): selected = maroon
            Row(children: [
              for (var k = 0; k < chips.length; k++) ...[
                if (k > 0) const SizedBox(width: 8),
                Expanded(
                  child: Semantics(
                    button: true,
                    selected: amount.text == '${chips[k]}',
                    child: GestureDetector(
                      onTap: busy ? null : () => setState(() => amount.text = '${chips[k]}'),
                      child: AnimatedContainer(
                        duration: const Duration(milliseconds: 180),
                        padding: const EdgeInsets.symmetric(vertical: 11),
                        decoration: BoxDecoration(
                          color: amount.text == '${chips[k]}' ? C.navy : Colors.white,
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(color: amount.text == '${chips[k]}' ? C.navy : C.goldLine),
                        ),
                        child: Center(child: FittedBox(fit: BoxFit.scaleDown, child: Text(rupees(chips[k]), maxLines: 1, style: serif(15.5, color: amount.text == '${chips[k]}' ? Colors.white : C.navy, weight: FontWeight.w700)))),
                      ),
                    ),
                  ),
                ),
              ],
            ]),
            const SizedBox(height: 8),
            Text('${rupees(minAmt)} முதல் ₹1,00,000 வரை', style: sans(12.5, color: C.mute)),
          ],
        ]),
      ),
      const SizedBox(height: 14),
      if (msg.isNotEmpty)
        Padding(
          padding: const EdgeInsets.only(bottom: 12),
          child: Text(msg, textAlign: TextAlign.center, style: sans(14, color: busy ? C.mute : C.red, height: 1.5)),
        ),
      busy
          ? const Center(child: Padding(padding: EdgeInsets.all(8), child: CircularProgressIndicator(color: C.navy)))
          : PrimaryButton(amount.text.isEmpty ? 'தொடரவும்' : '${rupees(int.tryParse(amount.text) ?? 0)} செலுத்த', icon: Icons.lock_outline, onTap: _start),
      const SizedBox(height: 14),
      Row(mainAxisAlignment: MainAxisAlignment.center, children: [
        const Icon(Icons.verified_user_outlined, size: 16, color: C.mute),
        const SizedBox(width: 6),
        Flexible(child: Text('UPI / Card / Net banking · Cashfree மூலம் பாதுகாப்பான payment', textAlign: TextAlign.center, style: sans(12.5, color: C.mute))),
      ]),
      const SizedBox(height: 12),
      // payment options shown as a soft card (mockup); the gateway page itself picks the method
      Container(
        padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 10),
        decoration: BoxDecoration(color: const Color(0xFFEFF7F2), borderRadius: BorderRadius.circular(16), border: Border.all(color: const Color(0xFFBFE0CD))),
        child: Row(mainAxisAlignment: MainAxisAlignment.spaceEvenly, children: [
          for (final o in const [[Icons.qr_code_2, 'UPI'], [Icons.credit_card, 'Card'], [Icons.account_balance_outlined, 'Net Banking']])
            Column(children: [
              Icon(o[0] as IconData, color: C.green, size: 24),
              const SizedBox(height: 3),
              Text(o[1] as String, style: sans(12, color: C.ink, weight: FontWeight.w600)),
            ]),
        ]),
      ),
    ]);
  }

  Widget _done() => Stack(children: [
        Padding(
        padding: const EdgeInsets.all(24),
        child: Column(mainAxisAlignment: MainAxisAlignment.center, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          TweenAnimationBuilder<double>(
            tween: Tween(begin: 0, end: 1),
            duration: const Duration(milliseconds: 700),
            curve: Curves.elasticOut,
            builder: (_, v, child) => Transform.scale(scale: v, child: child),
            child: Center(
              child: Container(
                width: 110,
                height: 110,
                padding: const EdgeInsets.all(4),
                decoration: BoxDecoration(shape: BoxShape.circle, color: C.goldSoft, boxShadow: [BoxShadow(color: C.gold.withValues(alpha: .5), blurRadius: 30)]),
                child: GoldShine(loop: true, pause: const Duration(milliseconds: 1600), child: ClipOval(child: Image.asset('assets/coin.png', fit: BoxFit.cover))),
              ),
            ),
          ),
          const SizedBox(height: 20),
          Text('பணம் பெறப்பட்டது', textAlign: TextAlign.center, style: serif(26, color: C.green, weight: FontWeight.w700)),
          const SizedBox(height: 6),
          const LotusDivider(),
          const SizedBox(height: 4),
          Text('${rupees(paidAmount)} தவணை உங்கள் Passbook-ல் பதிவு செய்யப்பட்டது. நன்றி.', textAlign: TextAlign.center, style: sans(15, color: C.mute, height: 1.6)),
          const SizedBox(height: 28),
          PrimaryButton('Passbook பார்க்க', onTap: () => Navigator.of(context).pop(true)),
        ]),
        ),
        const Positioned.fill(child: GoldConfetti()),
      ]);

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
