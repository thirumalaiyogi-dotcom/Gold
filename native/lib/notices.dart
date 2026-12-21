import 'package:flutter/material.dart';

import 'main.dart';
import 'notify.dart';
import 'ui.dart';

/// அறிவிப்பு tab — live notices from the shop (gold_notices).
class NoticesTab extends StatelessWidget {
  const NoticesTab({super.key});
  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: Listenable.merge([app, Notify.readBefore]),
      builder: (context, _) => SafeArea(
        child: RefreshIndicator(
          color: C.navy,
          onRefresh: app.loadPublic,
          child: ListView(padding: const EdgeInsets.fromLTRB(16, 18, 16, 24), children: [
            // 2026-12-21 redesign (design image 14-notifications): centred title + lotus
            Center(child: FittedBox(fit: BoxFit.scaleDown, child: HeavyText('அறிவிப்புகள்', style: serif(34, color: C.navy, weight: FontWeight.w700)))),
            LotusDivider(width: MediaQuery.of(context).size.width * .34, size: 24),
            const SizedBox(height: 14),
            if (!app.noticesLoaded)
              const SkeletonList(count: 3)
            else if (app.notices.isEmpty)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 48, horizontal: 24),
                child: Column(children: [
                  Container(
                    width: 72,
                    height: 72,
                    decoration: BoxDecoration(color: const Color(0xFFF6EAD0), shape: BoxShape.circle, border: Border.all(color: C.goldLine)),
                    child: const Icon(Icons.notifications_none_rounded, size: 34, color: C.navy),
                  ),
                  const SizedBox(height: 14),
                  Text('இப்போதைக்கு புது அறிவிப்பு எதுவும் இல்லை.', textAlign: TextAlign.center, style: sans(14, color: C.mute)),
                ]),
              )
            else
              for (var k = 0; k < app.notices.length; k++)
                Builder(builder: (context) {
                  final n = app.notices[k];
                  final rb = Notify.readBefore.value;
                  final isNew = rb.isNotEmpty && '${n['created_at'] ?? ''}'.compareTo(rb) > 0;
                  final title = (n['title'] ?? '').toString();
                  final body = (n['body'] ?? '').toString().trim();
                  return FadeSlideIn(
                    index: k,
                    child: Container(
                      margin: const EdgeInsets.only(bottom: 14),
                      decoration: BoxDecoration(
                        color: const Color(0xFFFFFBF2),
                        borderRadius: BorderRadius.circular(22),
                        border: Border.all(color: const Color(0xFFE6CF94), width: 1.4),
                        boxShadow: const [BoxShadow(color: Color(0x124A0D18), blurRadius: 14, offset: Offset(0, 5))],
                      ),
                      child: Stack(children: [
                        Padding(
                          padding: const EdgeInsets.fromLTRB(14, 16, 14, 14),
                          child: IntrinsicHeight(
                            child: Row(children: [
                              Container(
                                width: 66,
                                height: 66,
                                decoration: BoxDecoration(color: const Color(0xFFFFFBF2), shape: BoxShape.circle, border: Border.all(color: C.gold, width: 1.6)),
                                child: Icon(_icon('$title $body'), size: 32, color: C.navy),
                              ),
                              Container(width: 1.4, margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 4), color: C.gold),
                              Expanded(
                                child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisAlignment: MainAxisAlignment.center, children: [
                                  Padding(
                                    padding: EdgeInsets.only(right: isNew ? 66 : 0),
                                    child: HeavyText(title, textAlign: TextAlign.left, weight: .018, style: serif(19, color: C.navy, weight: FontWeight.w700, height: 1.35)),
                                  ),
                                  if (body.isNotEmpty) ...[
                                    const SizedBox(height: 4),
                                    Text(body, style: sans(15.5, color: C.ink, height: 1.55)),
                                  ],
                                  const SizedBox(height: 8),
                                  Row(children: [
                                    const Icon(Icons.calendar_month, size: 18, color: C.goldText),
                                    const SizedBox(width: 6),
                                    Text(taDate((n['created_at'] ?? '').toString()), style: serif(15, color: C.goldText, weight: FontWeight.w700)),
                                  ]),
                                ]),
                              ),
                            ]),
                          ),
                        ),
                        if (isNew)
                          Positioned(
                            top: 10,
                            right: 10,
                            child: Row(children: [
                              Container(width: 10, height: 10, decoration: const BoxDecoration(color: C.red, shape: BoxShape.circle)),
                              const SizedBox(width: 6),
                              Container(
                                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
                                decoration: BoxDecoration(color: C.navy, borderRadius: BorderRadius.circular(99)),
                                child: Text('புதிது', style: sans(12.5, color: Colors.white, weight: FontWeight.w700)),
                              ),
                            ]),
                          ),
                      ]),
                    ),
                  );
                }),
          ]),
        ),
      ),
    );
  }
}

/// A gentle icon from the notice's own words (offer / price / scheme / greeting); the text itself is unchanged.
IconData _icon(String t) {
  final s = t.toLowerCase();
  if (RegExp(r'தவணை|நினைவூட்டல்|due|reminder').hasMatch(s)) return Icons.calendar_month;
  if (RegExp(r'விலை|rate|price').hasMatch(s)) return Icons.trending_up_rounded;
  if (RegExp(r'சலுகை|தள்ளுபடி|offer|discount|%').hasMatch(s)) return Icons.local_offer_outlined;
  if (RegExp(r'திட்ட|scheme|சேமிப்பு').hasMatch(s)) return Icons.diamond_outlined;
  if (RegExp(r'வாழ்த்து|பண்டிகை|தீபாவளி|பொங்கல்|festival|wishes|பிறந்த').hasMatch(s)) return Icons.card_giftcard;
  if (RegExp(r'நகை|டிசைன்|collection|design').hasMatch(s)) return Icons.auto_awesome_outlined;
  return Icons.campaign_outlined;
}
