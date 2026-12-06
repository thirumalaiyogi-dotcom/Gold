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
            Text('அறிவிப்புகள்', style: serif(22, color: C.head, weight: FontWeight.w700)),
            const SizedBox(height: 4),
            Text('சலுகைகள், விலை மற்றும் நிறுவனச் செய்திகள்', style: sans(13, color: C.mute)),
            const SizedBox(height: 16),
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
                      margin: const EdgeInsets.only(bottom: 12),
                      decoration: BoxDecoration(
                        color: isNew ? const Color(0xFFFFFDF8) : C.paper,
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(color: isNew ? C.goldLine : C.cardLine, width: isNew ? 1.3 : 1),
                        boxShadow: const [
                          BoxShadow(color: Color(0x0F4A0D18), blurRadius: 18, offset: Offset(0, 6)),
                          BoxShadow(color: Color(0x084A0D18), blurRadius: 3, offset: Offset(0, 1)),
                        ],
                      ),
                      clipBehavior: Clip.antiAlias,
                      child: IntrinsicHeight(
                        child: Row(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                          // gold accent strip on unread notices
                          AnimatedContainer(duration: const Duration(milliseconds: 300), width: isNew ? 4 : 0, color: C.gold),
                          Expanded(
                            child: Padding(
                              padding: const EdgeInsets.fromLTRB(14, 14, 16, 14),
                              child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                                Container(
                                  width: 42,
                                  height: 42,
                                  decoration: BoxDecoration(
                                    gradient: const LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight, colors: [Color(0xFFFBF1DC), Color(0xFFF1DFB6)]),
                                    shape: BoxShape.circle,
                                    border: Border.all(color: C.goldLine.withValues(alpha: .7)),
                                  ),
                                  child: Icon(_icon('$title $body'), size: 21, color: C.navy),
                                ),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                                    Row(crossAxisAlignment: CrossAxisAlignment.center, children: [
                                      if (isNew) ...[
                                        Container(width: 8, height: 8, decoration: const BoxDecoration(color: C.red, shape: BoxShape.circle)),
                                        const SizedBox(width: 6),
                                        Text('புதிது', style: sans(11.5, color: C.red, weight: FontWeight.w700)),
                                        const Spacer(),
                                      ] else
                                        const Spacer(),
                                      Text(taDate((n['created_at'] ?? '').toString()), style: sans(11.5, color: C.mute, weight: FontWeight.w600)),
                                    ]),
                                    const SizedBox(height: 4),
                                    Text(title, style: sans(15.5, color: C.head, weight: FontWeight.w700, height: 1.4)),
                                    if (body.isNotEmpty) ...[
                                      const SizedBox(height: 6),
                                      Text(body, style: sans(14, color: C.ink, height: 1.6)),
                                    ],
                                  ]),
                                ),
                              ]),
                            ),
                          ),
                        ]),
                      ),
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
  if (RegExp(r'விலை|rate|price').hasMatch(s)) return Icons.trending_up_rounded;
  if (RegExp(r'சலுகை|தள்ளுபடி|offer|discount|%').hasMatch(s)) return Icons.local_offer_outlined;
  if (RegExp(r'திட்ட|scheme|சேமிப்பு').hasMatch(s)) return Icons.diamond_outlined;
  if (RegExp(r'வாழ்த்து|பண்டிகை|தீபாவளி|பொங்கல்|festival|wishes').hasMatch(s)) return Icons.celebration_outlined;
  if (RegExp(r'நகை|டிசைன்|collection|design').hasMatch(s)) return Icons.auto_awesome_outlined;
  return Icons.campaign_outlined;
}
