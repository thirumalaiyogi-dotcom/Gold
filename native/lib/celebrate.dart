import 'package:flutter/material.dart';

import 'main.dart';
import 'share_card.dart';
import 'ui.dart';
import 'visit.dart';

/// 2026-12-21 redesign (design image 24-celebration): shown once when a customer finishes every
/// installment — the family on maroon velvet with gold confetti, "வாழ்த்துகள்!", a visit button
/// and the greeting card to share.
class CelebrationPage extends StatelessWidget {
  const CelebrationPage({super.key});
  @override
  Widget build(BuildContext context) {
    final mq = MediaQuery.of(context);
    final w = mq.size.width;
    final imgH = w * 830 / 861;
    return Scaffold(
      backgroundColor: const Color(0xFF4A0300),
      body: Stack(children: [
        Positioned.fill(child: Image.asset('assets/splash-bg.jpg', fit: BoxFit.cover, alignment: Alignment.bottomCenter)),
        // the family, fading into the velvet at the bottom
        Positioned(
          left: 0,
          right: 0,
          top: 0,
          height: imgH,
          child: ShaderMask(
            shaderCallback: (r) => const LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, stops: [0, .8, 1], colors: [Colors.white, Colors.white, Color(0x00FFFFFF)]).createShader(r),
            blendMode: BlendMode.dstIn,
            child: Image.asset('assets/celebrate-family.jpg', fit: BoxFit.cover, alignment: Alignment.topCenter),
          ),
        ),
        const Positioned.fill(child: IgnorePointer(child: GoldConfetti())),
        Positioned(
          top: mq.padding.top + 6,
          right: 8,
          child: IconButton(
            tooltip: 'மூடு',
            onPressed: () => Navigator.of(context).maybePop(),
            style: IconButton.styleFrom(backgroundColor: const Color(0x66000000)),
            icon: const Icon(Icons.close_rounded, color: Colors.white, size: 26),
          ),
        ),
        Positioned(
          left: 0,
          right: 0,
          bottom: 0,
          child: SafeArea(
            top: false,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(22, 0, 22, 18),
              child: Column(mainAxisSize: MainAxisSize.min, children: [
                FittedBox(fit: BoxFit.scaleDown, child: GoldText('வாழ்த்துகள்!', style: serif(52, weight: FontWeight.w700))),
                LotusDivider(width: w * .4, size: 26),
                const SizedBox(height: 4),
                FittedBox(
                  fit: BoxFit.scaleDown,
                  child: GoldText('உங்கள் ${Demo.months} தவணையும்\nநிறைவு', style: serif(30, weight: FontWeight.w700).copyWith(height: 1.35)),
                ),
                Container(height: 1.2, margin: const EdgeInsets.symmetric(vertical: 12, horizontal: 10), color: const Color(0x99E2BE68)),
                Text('இப்போது கடைக்கு வந்து\nநகை வாங்கலாம்', textAlign: TextAlign.center, style: serif(22, color: Colors.white, weight: FontWeight.w600, height: 1.45)),
                const SizedBox(height: 18),
                SizedBox(
                  width: double.infinity,
                  height: 60,
                  child: Material(
                    shape: const StadiumBorder(side: BorderSide(color: Color(0xFFF1DCA4))),
                    clipBehavior: Clip.antiAlias,
                    child: Ink(
                      decoration: const BoxDecoration(gradient: LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [Color(0xFFFBE6A6), Color(0xFFE2BE68)])),
                      child: InkWell(
                        onTap: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => const VisitPage())),
                        child: Center(child: FittedBox(fit: BoxFit.scaleDown, child: Text('வருகை பதிவு செய்ய', style: serif(22, color: C.navy2, weight: FontWeight.w700)))),
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                SizedBox(
                  width: double.infinity,
                  height: 58,
                  child: OutlinedButton(
                    onPressed: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => const ShareCardPage(certificate: true))),
                    style: OutlinedButton.styleFrom(side: const BorderSide(color: C.goldSoft, width: 1.6), shape: const StadiumBorder(), backgroundColor: const Color(0x22000000)),
                    child: FittedBox(fit: BoxFit.scaleDown, child: Text('வாழ்த்து அட்டையைப் பகிர', style: serif(20, color: Colors.white, weight: FontWeight.w700))),
                  ),
                ),
              ]),
            ),
          ),
        ),
      ]),
    );
  }
}
