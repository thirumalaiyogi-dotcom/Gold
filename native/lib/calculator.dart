import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'data.dart';
import 'main.dart';
import 'schemes.dart';
import 'ui.dart';

/// Savings calculator (Step 5, 2026-12-22): pick a monthly amount, see the 11-month total and,
/// at today's 22K rate, about how many grams that is. An estimate only — the rate changes.
class CalculatorPage extends StatefulWidget {
  const CalculatorPage({super.key});
  @override
  State<CalculatorPage> createState() => _CalculatorPageState();
}

class _CalculatorPageState extends State<CalculatorPage> {
  static const chips = [1000, 2000, 5000, 10000];
  int amount = 1000;
  final ctl = TextEditingController(text: '1000');

  Scheme get scheme => app.schemes.firstWhere((s) => !s.silver, orElse: () => app.schemes.first);

  void _set(int v) {
    tapFeel();
    setState(() {
      amount = v;
      ctl.text = '$v';
    });
  }

  @override
  void dispose() {
    ctl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final months = scheme.months;
    final total = amount * months;
    final rate = Demo.gold22;
    final grams = rate > 0 ? total / rate : 0.0;
    final ok = amount >= 1000 && amount <= 100000;
    Widget tile(int v) {
      final on = amount == v;
      return Expanded(
        child: GestureDetector(
          onTap: () => _set(v),
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 180),
            height: 64,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: on ? C.navy : const Color(0xFFFFFBF2),
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: on ? C.gold : const Color(0xFFE6CF94), width: on ? 2.2 : 1.4),
            ),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 4),
              child: FittedBox(fit: BoxFit.scaleDown, child: Text(rupees(v), style: serif(18, color: on ? Colors.white : C.navy, weight: FontWeight.w700))),
            ),
          ),
        ),
      );
    }

    return Scaffold(
      backgroundColor: C.ivory,
      appBar: stmBar('சேமிப்பு கணக்கிடு'),
      body: ListView(padding: const EdgeInsets.fromLTRB(16, 8, 16, 28), children: [
        Text('மாதம் எவ்வளவு சேமிக்கலாம்?', textAlign: TextAlign.center, style: serif(20, color: C.ink, weight: FontWeight.w700)),
        const SizedBox(height: 12),
        Row(children: [for (var i = 0; i < chips.length; i++) ...[if (i > 0) const SizedBox(width: 8), tile(chips[i])]]),
        const SizedBox(height: 12),
        TextField(
          controller: ctl,
          keyboardType: TextInputType.number,
          inputFormatters: [FilteringTextInputFormatter.digitsOnly, LengthLimitingTextInputFormatter(6)],
          style: serif(20, color: C.navy, weight: FontWeight.w700),
          decoration: formDeco(label: 'அல்லது வேறு தொகை', hint: '₹1,000 – ₹1,00,000', icon: Icons.currency_rupee_rounded),
          onChanged: (t) => setState(() => amount = int.tryParse(t) ?? 0),
        ),
        const SizedBox(height: 18),
        // result on velvet
        Container(
          padding: const EdgeInsets.fromLTRB(18, 20, 18, 20),
          decoration: schemeBgDeco(radius: BorderRadius.circular(22), frame: Border.all(color: const Color(0xB3D6B56D), width: 1.4), shadow: const [BoxShadow(color: Color(0x336E1423), blurRadius: 18, offset: Offset(0, 8))]),
          child: !ok
              ? Text('₹1,000 முதல் ₹1,00,000 வரை தொகை போடுங்கள்', textAlign: TextAlign.center, style: serif(18, color: C.goldSoft, weight: FontWeight.w700))
              : Column(children: [
                  Text('${rupees(amount)} × $months மாதம்', style: serif(19, color: Colors.white, weight: FontWeight.w600)),
                  const SizedBox(height: 4),
                  Text('மொத்த சேமிப்பு', style: serif(17, color: C.goldSoft, weight: FontWeight.w700)),
                  FittedBox(fit: BoxFit.scaleDown, child: HeavyText(rupees(total), weight: .02, style: serif(48, color: Colors.white, weight: FontWeight.w700))),
                  if (grams > 0) ...[
                    Container(height: 1.2, margin: const EdgeInsets.symmetric(vertical: 10, horizontal: 30), color: const Color(0x99E2BE68)),
                    Text('இன்றைய 22K விலையில் (${rupees(rate)}/கி) சுமார்', textAlign: TextAlign.center, style: sans(14.5, color: C.goldSoft, weight: FontWeight.w600)),
                    FittedBox(fit: BoxFit.scaleDown, child: GoldText('${grams.toStringAsFixed(2)} கிராம் தங்கம்', style: serif(30, weight: FontWeight.w700))),
                  ],
                ]),
        ),
        const SizedBox(height: 12),
        Text('தங்க விலை தினமும் மாறும். இது ஒரு மதிப்பீடு மட்டும்; நகை வாங்கும் நாளின் விலையும் திட்ட விதிமுறைகளும் பொருந்தும்.',
            textAlign: TextAlign.center, style: sans(13.5, color: C.mute, height: 1.55)),
        const SizedBox(height: 18),
        PrimaryButton('${scheme.name.replaceAll(' திட்டம்', '')} திட்டத்தில் சேர', onTap: ok ? () => openEnrol(context, scheme) : null),
      ]),
    );
  }
}
