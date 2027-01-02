import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart' show ScrollDirection;
import 'voice.dart';
import 'slides.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'data.dart';
import 'links.dart';
import 'login.dart';
import 'notices.dart';
import 'rates.dart';
import 'schemes.dart';
import 'main.dart';
import 'passbook.dart';
import 'visit.dart';
import 'usage.dart';
import 'ui.dart';
import 'notify.dart';
import 'api.dart';
import 'bio.dart';
import 'info.dart';
import 'likes.dart';
import 'pay.dart';
import 'stories.dart';
import 'chat.dart';

class MainShell extends StatefulWidget {
  const MainShell({super.key});
  @override
  State<MainShell> createState() => _MainShellState();
}

class _MainShellState extends State<MainShell> {
  int tab = 0;
  bool _fab = true; // chat button visible
  final _key = GlobalKey<ScaffoldState>();

  late final AppLifecycleListener _life;

  @override
  void initState() {
    super.initState();
    Future.delayed(const Duration(milliseconds: 900), _poster);
    Notify.refresh();
    refreshChatUnread();
    Notify.chatPing.addListener(refreshChatUnread);
    Notify.openChat.addListener(_openChatFromPush);
    if (Notify.openChat.value > 0) Future.delayed(const Duration(milliseconds: 600), _openChatFromPush);
    // back from the background: pick up notifications that arrived while the app was closed
    _life = AppLifecycleListener(onResume: () {
      Notify.refresh();
      app.loadPublic();
      refreshChatUnread();
    });
  }

  int _chatSeen = 0;
  void _openChatFromPush() {
    if (!mounted || Notify.openChat.value == _chatSeen) return;
    _chatSeen = Notify.openChat.value;
    openChat(context);
  }

  @override
  void dispose() {
    _life.dispose();
    Notify.chatPing.removeListener(refreshChatUnread);
    Notify.openChat.removeListener(_openChatFromPush);
    super.dispose();
  }

  /// Website-style opening poster: once a day per poster, within its start / end dates.
  Future<void> _poster() async {
    try {
      final today = DateTime.now().toUtc().add(const Duration(hours: 5, minutes: 30)).toIso8601String().substring(0, 10);
      final rows = await Api.popups();
      Map<String, dynamic>? r;
      for (final x in rows) {
        final s = '${x['starts_on'] ?? ''}', e = '${x['ends_on'] ?? ''}';
        if ((s.isEmpty || s == 'null' || s.compareTo(today) <= 0) && (e.isEmpty || e == 'null' || e.compareTo(today) >= 0)) {
          r = x;
          break;
        }
      }
      if (r == null || '${r['image_url'] ?? ''}'.isEmpty || !mounted) return;
      final sp = await SharedPreferences.getInstance();
      final key = 'pop_${r['id']}';
      if (sp.getString(key) == today) return;
      final img = NetworkImage('${r['image_url']}');
      await precacheImage(img, context);
      if (!mounted) return;
      await sp.setString(key, today);
      final link = '${r['link'] ?? '/'}';
      final go2 = await showGeneralDialog<bool>(
        context: context,
        barrierDismissible: true,
        barrierLabel: 'poster',
        barrierColor: Colors.black54,
        transitionDuration: const Duration(milliseconds: 320),
        transitionBuilder: (_, a, __, child) => ScaleTransition(scale: CurvedAnimation(parent: a, curve: Curves.easeOutBack), child: FadeTransition(opacity: a, child: child)),
        pageBuilder: (ctx, _, __) => Center(
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: Stack(clipBehavior: Clip.none, children: [
              GestureDetector(
                onTap: () => Navigator.of(ctx).pop(true),
                child: ClipRRect(borderRadius: BorderRadius.circular(20), child: Image(image: img, fit: BoxFit.contain)),
              ),
              Positioned(
                right: -10,
                top: -14,
                child: Material(
                  color: C.navy,
                  shape: const CircleBorder(side: BorderSide(color: Colors.white, width: 2)),
                  child: IconButton(onPressed: () => Navigator.of(ctx).pop(false), tooltip: 'மூட', icon: const Icon(Icons.close, color: Colors.white)),
                ),
              ),
            ]),
          ),
        ),
      );
      if (go2 == true && mounted) {
        if (link.contains('#p')) {
          go(2);
        } else if (link.contains('#scx')) {
          go(1);
        } else if (link.contains('#n')) {
          go(3);
        }
      }
    } catch (_) {}
  }

  void go(int i) {
    HapticFeedback.selectionClick();
    Usage.screen(const ['முகப்பு', 'திட்டங்கள்', 'Passbook', 'அறிவிப்பு', 'கணக்கு'][i]);
    if (i == 3) Notify.markRead();
    setState(() {
      tab = i;
      _fab = true;
    });
  }

  @override
  Widget build(BuildContext context) {
    final pages = [
      AnimatedBuilder(animation: app, builder: (_, __) => app.offline && !app.loggedIn ? OfflineView(onRetry: app.loadPublic) : HomeTab(onOpenMenu: () => _key.currentState?.openEndDrawer(), go: go)),
      const SchemesTab(),
      AnimatedBuilder(animation: app, builder: (_, __) => app.loggedIn ? PassbookTab(onBack: () => go(0)) : _GuestPassbook(go: go)),
      const NoticesTab(),
      ProfileTab(go: go),
    ];
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) async {
        if (didPop) return;
        if (tab != 0) return setState(() => tab = 0);
        if (await askExit(context, go)) SystemNavigator.pop();
      },
      child: Scaffold(
        key: _key,
        endDrawer: SideMenu(go: go),
        body: NotificationListener<UserScrollNotification>(
          // chat button steps aside while the customer scrolls down to read, and comes back on scroll up
          onNotification: (n) {
            if (n.depth != 0) return false;
            final show = n.direction != ScrollDirection.reverse;
            if (n.direction != ScrollDirection.idle && show != _fab) setState(() => _fab = show);
            return false;
          },
          child: AnimatedSwitcher(
            duration: const Duration(milliseconds: 220),
            child: KeyedSubtree(key: ValueKey(tab), child: pages[tab]),
          ),
        ),
        bottomNavigationBar: _BottomNav(index: tab, onTap: go),
        // "எங்களிடம் கேளுங்கள்" — a round chat button that stays on the home screen (like a WhatsApp button)
        floatingActionButton: tab == 0
            ? IgnorePointer(
                ignoring: !_fab,
                child: AnimatedSlide(
                  offset: _fab ? Offset.zero : const Offset(0, 1.6),
                  duration: const Duration(milliseconds: 260),
                  curve: Curves.easeOutCubic,
                  child: AnimatedOpacity(opacity: _fab ? 1 : 0, duration: const Duration(milliseconds: 200), child: const ChatFab()),
                ),
              )
            : null,
      ),
    );
  }
}

class _BottomNav extends StatelessWidget {
  const _BottomNav({required this.index, required this.onTap});
  final int index;
  final ValueChanged<int> onTap;
  @override
  Widget build(BuildContext context) {
    const items = [
      [Icons.home_outlined, 'முகப்பு', Icons.home_rounded],
      [Icons.diamond_outlined, 'திட்டங்கள்', Icons.diamond],
      [Icons.menu_book_outlined, 'Passbook', Icons.menu_book_rounded],
      [Icons.notifications_none, 'அறிவிப்பு', Icons.notifications],
      [Icons.person_outline, 'கணக்கு', Icons.person],
    ];
    // 2026-12-19 mockup style: full-width maroon bar with rounded top; selected tab = gold icon, gold label, gold underline.
    return Container(
      decoration: const BoxDecoration(
        gradient: LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [Color(0xFF7E1F2E), C.navy2]),
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
        boxShadow: [BoxShadow(color: Color(0x334A0D18), blurRadius: 18, offset: Offset(0, -4))],
      ),
      child: SafeArea(
        top: false,
        child: SizedBox(
          height: 68,
          child: Row(
            children: List.generate(items.length, (i) {
              final on = i == index;
              final icon = Icon((on ? items[i][2] : items[i][0]) as IconData, color: on ? C.gold : const Color(0xFFEAD9B8), size: 24);
              return Expanded(
                child: Semantics(
                  selected: on,
                  button: true,
                  label: items[i][1] as String,
                  child: InkResponse(
                    onTap: () => onTap(i),
                    radius: 34,
                    highlightColor: const Color(0x14FFFFFF),
                    splashColor: const Color(0x22D6B56D),
                    child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
                      TweenAnimationBuilder<double>(
                        key: ValueKey('nav$i$on'),
                        tween: Tween<double>(begin: on ? 0.78 : 1.0, end: 1.0),
                        duration: const Duration(milliseconds: 460),
                        curve: Curves.elasticOut,
                        builder: (_, v, child) => Transform.scale(scale: v, child: child),
                        child: i == 3
                            ? ValueListenableBuilder<int>(
                                valueListenable: Notify.unread,
                                builder: (_, n, child) => Badge(isLabelVisible: n > 0, label: Text('$n'), backgroundColor: C.red, child: child),
                                child: icon,
                              )
                            : icon,
                      ),
                      const SizedBox(height: 3),
                      AnimatedDefaultTextStyle(
                        duration: const Duration(milliseconds: 220),
                        style: sans(11, color: on ? C.gold : const Color(0xFFEAD9B8), weight: on ? FontWeight.w700 : FontWeight.w500),
                        child: FittedBox(fit: BoxFit.scaleDown, child: Text(items[i][1] as String, maxLines: 1)),
                      ),
                      const SizedBox(height: 3),
                      AnimatedContainer(
                        duration: const Duration(milliseconds: 260),
                        curve: Curves.easeOutCubic,
                        width: on ? 20 : 0,
                        height: 2.5,
                        decoration: BoxDecoration(color: C.gold, borderRadius: BorderRadius.circular(2)),
                      ),
                    ]),
                  ),
                ),
              );
            }),
          ),
        ),
      ),
    );
  }
}

class HomeTab extends StatelessWidget {
  const HomeTab({super.key, required this.onOpenMenu, required this.go});
  final VoidCallback onOpenMenu;
  final ValueChanged<int> go;

  String _greet() {
    final h = DateTime.now().hour;
    return h < 12 ? 'காலை வணக்கம்' : h < 16 ? 'மதிய வணக்கம்' : h < 19 ? 'மாலை வணக்கம்' : 'இனிய இரவு';
  }

  @override
  Widget build(BuildContext context) {
    final top = MediaQuery.of(context).padding.top;
    return AnimatedBuilder(animation: app, builder: (context, _) => RefreshIndicator(
      color: C.navy,
      onRefresh: () async {
        await app.loadPublic();
        await app.refreshPassbook();
      },
      child: ListView(padding: EdgeInsets.zero, children: [
      // ---------- Header (2026-12-21 redesign, design image 05-home): small coin, shop name, bell; greeting; rate; savings ----------
      Padding(
        padding: EdgeInsets.fromLTRB(16, top + 10, 12, 6),
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Row(children: [
            // the shop's own logo (2026-12-22, owner's request) with the town under it
            Column(crossAxisAlignment: CrossAxisAlignment.center, children: [
              Hero(tag: 'logo', child: Image.asset('assets/logo.png', height: 58, filterQuality: FilterQuality.high)),
              const SizedBox(height: 2),
              Row(mainAxisSize: MainAxisSize.min, children: [
                Container(width: 18, height: 1.2, color: C.gold),
                Padding(padding: const EdgeInsets.symmetric(horizontal: 6), child: Text('புளியங்குடி', style: sans(12.5, color: C.ink, weight: FontWeight.w600))),
                Container(width: 18, height: 1.2, color: C.gold),
              ]),
            ]),
            const Spacer(),
            ValueListenableBuilder<int>(
              valueListenable: Notify.unread,
              builder: (_, n, __) => IconButton(
                tooltip: 'அறிவிப்புகள்',
                onPressed: () {
                  tapFeel();
                  go(3);
                },
                icon: Badge(isLabelVisible: n > 0, smallSize: 10, backgroundColor: C.red, child: const Icon(Icons.notifications_none_rounded, size: 34, color: C.navy)),
              ),
            ),
          ]),
          const SizedBox(height: 16),
          // greeting: small grey line + the customer's name in big maroon serif
          app.loggedIn
              ? Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text('${_greet()},', style: sans(19, color: C.mute, weight: FontWeight.w600)),
                  FittedBox(fit: BoxFit.scaleDown, alignment: Alignment.centerLeft, child: HeavyText(Demo.firstName, textAlign: TextAlign.left, style: serif(38, color: C.navy, weight: FontWeight.w700).copyWith(height: 1.3))),
                ])
              : HeavyText(_greet(), textAlign: TextAlign.left, style: serif(30, color: C.navy, weight: FontWeight.w700).copyWith(height: 1.3)),
          const FestRibbon(),
          const SizedBox(height: 14),
          const _RateBoard(),
          if (Demo.gold22 == 0 && app.rateError) ...[
            const SizedBox(height: 8),
            Text(Demo.rateStamp, textAlign: TextAlign.center, style: sans(12.5, color: C.mute)),
          ],
          if (app.loggedIn && app.pb != null) ...[
            const SizedBox(height: 14),
            _SavingsHero(go: go),
          ],
        ]),
      ),
      Padding(
        padding: const EdgeInsets.fromLTRB(16, 22, 16, 96), // room under the last card for the floating chat button
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          // Order (design audit): saver → due card first; guest → scheme hero. Quick-action row and contact chips removed (same as bottom tabs / shop card).
          // ---------- புதியவை (stories) ----------
          if (app.stories.isNotEmpty) ...[
            StoryBox(go: go),
            const SizedBox(height: 28),
          ],
          // ---------- banners from the staff panel (hidden when none) ----------
          const HomeBanners(),
          if (!(app.loggedIn && app.pb != null)) ...[
            _SchemeHero(go: go),
            const SizedBox(height: 4),
          ],
          // ---------- நகை வகைகள் (shop photos, swipe) ----------
          if (app.cats.isNotEmpty) ...[
            const SizedBox(height: 28),
            const SectionTitle('நகை வகைகள்', center: true, lotus: true),
            const CategoryStrip(),
          ],
          if (app.loggedIn && Demo.payments.isNotEmpty) ...[
            const SizedBox(height: 28),
            SectionTitle(Demo.silver ? 'சமீபத்திய சேமிப்புகள்' : 'சமீபத்திய தவணைகள்', action: 'அனைத்தும் ›', onAction: () => go(2)),
            LuxCard(padding: const EdgeInsets.symmetric(horizontal: 16), child: Builder(builder: (_) {
              final ps = Demo.payments.take(3).toList();
              return Column(children: [for (var i = 0; i < ps.length; i++) PaymentRow(ps[i], last: i == ps.length - 1)]);
            })),
          ],
          if (app.notices.isNotEmpty) ...[
            const SizedBox(height: 28),
            SectionTitle('அறிவிப்புகள்', action: 'அனைத்தும் ›', onAction: () => go(3)),
            _NoticePreview(app.notices.first, onTap: () => go(3)),
          ],
          // ---------- எங்கள் கடை (2026-12-21 redesign, design image 16-our-shop) ----------
          const SizedBox(height: 30),
          const SectionTitle('எங்கள் கடை', center: true),
          const ShopPhotos(),
          const SizedBox(height: 4),
          Center(child: FittedBox(fit: BoxFit.scaleDown, child: HeavyText('சுப்புலட்சுமி தங்க மாளிகை', weight: .022, style: serif(27, color: C.navy, weight: FontWeight.w700)))),
          LotusDivider(width: MediaQuery.of(context).size.width * .32, size: 24),
          const SizedBox(height: 8),
          Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
            const Padding(padding: EdgeInsets.only(top: 2), child: Icon(Icons.location_on, size: 30, color: C.navy)),
            const SizedBox(width: 10),
            Expanded(child: Text('51B, கங்கை அம்மன் கோவில் தெரு, காந்தி பஜார், புளியங்குடி – 627855', style: sans(16.5, color: C.ink, weight: FontWeight.w600, height: 1.55))),
          ]),
          Container(height: 1.2, margin: const EdgeInsets.symmetric(vertical: 12), color: const Color(0xFFE6CF94)),
          Row(children: [
            const Icon(Icons.schedule, size: 30, color: C.navy),
            const SizedBox(width: 10),
            Expanded(child: Text('திங்கள் – சனி 9:00 – 9:00 · ஞாயிறு 9:00 – 8:00', style: sans(16, color: C.mute, weight: FontWeight.w600, height: 1.5))),
          ]),
          const SizedBox(height: 16),
          // three contact tiles: Call · WhatsApp · Directions
          Row(children: [
            for (final t in [
              [Icons.call, 'அழை', () => callShop(context)],
              [Icons.chat, 'WhatsApp', () => whatsApp(context)],
              [Icons.map_outlined, 'வழி காட்டு', () => openMaps(context)],
            ]) ...[
              if (t[1] != 'அழை') const SizedBox(width: 10),
              Expanded(
                child: Material(
                  color: const Color(0xFFFFFBF2),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20), side: const BorderSide(color: Color(0xFFE6CF94), width: 1.4)),
                  elevation: 1.5,
                  shadowColor: const Color(0x334A0D18),
                  child: InkWell(
                    borderRadius: BorderRadius.circular(20),
                    onTap: () {
                      tapFeel();
                      (t[2] as VoidCallback)();
                    },
                    child: Padding(
                      padding: const EdgeInsets.symmetric(vertical: 18, horizontal: 6),
                      child: Column(children: [
                        Icon(t[0] as IconData, color: C.navy, size: 40),
                        const SizedBox(height: 8),
                        FittedBox(fit: BoxFit.scaleDown, child: Text(t[1] as String, maxLines: 1, style: serif(19, color: C.navy, weight: FontWeight.w700))),
                      ]),
                    ),
                  ),
                ),
              ),
            ],
          ]),
        ]),
      ),
    ])));
  }

}

class _RateBoard extends StatelessWidget {
  const _RateBoard();
  static int _dec(double v) => (v * 100).round() % 100 == 0 ? 0 : 2;
  @override
  Widget build(BuildContext context) {
    void open() => Navigator.of(context).push(MaterialPageRoute(builder: (_) => const RatePage()));
    Widget tile(String label, String value, num change, int dec, String img) => Expanded(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(10, 12, 10, 12),
            child: Column(children: [
              FittedBox(fit: BoxFit.scaleDown, child: Text(label, maxLines: 1, style: sans(16, color: C.ink, weight: FontWeight.w600))),
              const SizedBox(height: 2),
              FittedBox(
                fit: BoxFit.scaleDown,
                child: Text.rich(TextSpan(children: [
                  TextSpan(text: value, style: serif(30, color: C.navy, weight: FontWeight.w700, height: 1.2)),
                  TextSpan(text: '/g', style: serif(22, color: C.navy, weight: FontWeight.w600)),
                ])),
              ),
              // ▲▼ glyphs are missing from the web Tamil font (showed as boxes) → Material arrow icons
              FittedBox(
                fit: BoxFit.scaleDown,
                child: Row(mainAxisSize: MainAxisSize.min, children: [
                  if (change != 0) Icon(change > 0 ? Icons.arrow_drop_up : Icons.arrow_drop_down, size: 22, color: change > 0 ? C.green : C.red),
                  Text(change == 0 ? 'மாற்றமில்லை' : rupees(change.abs(), decimals: dec),
                      maxLines: 1, style: sans(12.5, color: change == 0 ? C.mute : (change > 0 ? C.green : C.red), weight: FontWeight.w700)),
                ]),
              ),
            ]),
          ),
        );
    if (Demo.gold22 == 0 && !app.rateError && app.rate == null) {
      Widget sk() => Expanded(
            child: Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(color: C.paper, borderRadius: BorderRadius.circular(20), border: Border.all(color: C.cardLine)),
              child: const Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Skeleton(width: 60, height: 12), SizedBox(height: 10), Skeleton(width: 90, height: 22), SizedBox(height: 8), Skeleton(width: 50, height: 10)]),
            ),
          );
      return Row(children: [sk(), const SizedBox(width: 12), sk()]);
    }
    // header: "இன்றைய விலை" + date chip (amber when it is an older day's rate) — the whole block opens the rate page
    final today = Demo.rateIsToday;
    final u = Demo.rateDay;
    return Semantics(
      button: true,
      label: today ? 'இன்றைய விலை, விலை நிலவரம் பார்க்க' : '$u விலை, இன்றைய விலை இன்னும் பதிவாகவில்லை',
      child: Material(
        color: const Color(0xFFFFFBF2),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20), side: const BorderSide(color: Color(0xFFE8D6A8), width: 1.2)),
        clipBehavior: Clip.antiAlias,
        elevation: 3,
        shadowColor: const Color(0x404A0D18),
        child: InkWell(
          onTap: open,
          child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            // maroon header strip
            Container(
              padding: const EdgeInsets.fromLTRB(18, 10, 12, 10),
              decoration: schemeBgDeco(),
              child: Row(children: [
                Expanded(child: FittedBox(fit: BoxFit.scaleDown, alignment: Alignment.centerLeft, child: GoldText('இன்றைய தங்க விலை', shine: true, textAlign: TextAlign.left, style: serif(21, weight: FontWeight.w700)))),
                const SizedBox(width: 10),
                if (u.isNotEmpty && !today)
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 5),
                    decoration: BoxDecoration(
                      gradient: today ? const LinearGradient(colors: [Color(0xFFFBE6A6), Color(0xFFE2BE68)]) : null,
                      color: today ? null : const Color(0xFFFFEBC7),
                      borderRadius: BorderRadius.circular(99),
                      border: Border.all(color: today ? const Color(0xFFF1DCA4) : const Color(0xFFE0A33A)),
                    ),
                    child: Text(today ? 'இன்று' : u, style: serif(15, color: today ? C.navy2 : const Color(0xFF8A5300), weight: FontWeight.w700)),
                  ),
                const Icon(Icons.chevron_right, size: 22, color: C.goldSoft),
              ]),
            ),
            IntrinsicHeight(
              child: Row(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                tile('தங்கம் 22K', Demo.gold22 > 0 ? rupees(Demo.gold22) : '—', Demo.goldChange, 0, 'assets/gold.png'),
                const VerticalDivider(width: 1, thickness: 1.4, indent: 18, endIndent: 18, color: C.gold),
                tile('வெள்ளி', Demo.silverRate > 0 ? rupees(Demo.silverRate, decimals: _dec(Demo.silverRate)) : '—', Demo.silverChange, _dec(Demo.silverChange.toDouble()), 'assets/silver.png'),
              ]),
            ),
          ]),
        ),
      ),
    );
  }
}

class _SchemeHero extends StatelessWidget {
  const _SchemeHero({required this.go});
  final ValueChanged<int> go;
  @override
  Widget build(BuildContext context) {
    return Stack(children: [
      Container(
        padding: const EdgeInsets.fromLTRB(22, 22, 22, 20),
        decoration: schemeBgDeco(radius: BorderRadius.circular(18), alignment: Alignment.center, shadow: const [BoxShadow(color: Color(0x336E1423), blurRadius: 18, offset: Offset(0, 8))]),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text('சுப்புலட்சுமி தங்க மாளிகை', style: sans(12, color: C.gold, weight: FontWeight.w600).copyWith(letterSpacing: 1.2)),
          const SizedBox(height: 8),
          Text('தங்க சேமிப்புத் திட்டம்', style: serif(24, color: Colors.white, height: 1.3)),
          const SizedBox(height: 8),
          Text('ஒவ்வொரு மாதமும் சிறிது சிறிதாக சேமித்து 12 வது மாதம் உங்கள் கனவு தங்க நகையை சேதாரம், செய்கூலி இல்லாமல் வாங்கிச் செல்லுங்கள்.', style: sans(14.5, color: const Color(0xFFEAD9B8), height: 1.7)),
          const SizedBox(height: 16),
          Row(children: [
            Expanded(child: PrimaryButton('திட்டங்கள் பார்க்க', gold: true, oneLine: true, onTap: () => go(1))),
            const SizedBox(width: 10),
            Expanded(child: OutlineBtn('என் சேமிப்பு', light: true, onTap: () => go(2))),
          ]),
          const SizedBox(height: 6),
          InkWell(
            onTap: () => showWhyGold(context),
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 10),
              child: Row(children: [
                Expanded(child: Text('மேலும் அறிய: ஏன் தங்கத்தில் சேமிக்க வேண்டும்?', style: sans(13.5, color: C.goldSoft, weight: FontWeight.w600))),
                const Icon(Icons.info_outline, size: 18, color: C.goldSoft),
              ]),
            ),
          ),
        ]),
      ),
      Positioned.fill(
        child: IgnorePointer(
          child: Container(
            margin: const EdgeInsets.all(7),
            decoration: BoxDecoration(borderRadius: BorderRadius.circular(13), border: Border.all(color: const Color(0x99C9A24A))),
          ),
        ),
      ),
    ]);
  }
}

class SideMenu extends StatelessWidget {
  const SideMenu({super.key, required this.go});
  final ValueChanged<int> go;
  @override
  Widget build(BuildContext context) {
    final m = app.mobile;
    void close() => Navigator.of(context).pop();
    Widget item(IconData i, String t, VoidCallback f, {Color color = C.ink, Widget? trailing}) => InkWell(
          onTap: f,
          child: Container(
            constraints: const BoxConstraints(minHeight: 54),
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 6),
            decoration: const BoxDecoration(border: Border(bottom: BorderSide(color: C.line))),
            child: Row(children: [
              RingIcon(i, size: 38, color: color == C.ink ? C.navy : color, ring: color == C.ink ? C.goldLine : const Color(0xFFE8B4AF)),
              const SizedBox(width: 14),
              Expanded(child: Text(t, style: sans(15, color: color, weight: FontWeight.w500))),
              if (trailing != null) trailing,
            ]),
          ),
        );
    return Drawer(
      backgroundColor: C.ivory,
      width: 320,
      shape: const RoundedRectangleBorder(),
      child: StatefulBuilder(builder: (context, setLocal) {
        return ListView(padding: EdgeInsets.zero, children: [
          AnnotatedRegion<SystemUiOverlayStyle>(
            value: SystemUiOverlayStyle.light.copyWith(statusBarColor: Colors.transparent),
            child: Container(
            padding: EdgeInsets.fromLTRB(20, MediaQuery.of(context).padding.top + 22, 20, 20),
            decoration: schemeBgDeco(border: const Border(bottom: BorderSide(color: C.gold, width: 2))),
            child: Column(children: [
              Container(
                width: 64,
                height: 64,
                alignment: Alignment.center,
                decoration: BoxDecoration(shape: BoxShape.circle, border: Border.all(color: C.gold, width: 1.5)),
                child: app.loggedIn ? Text(Demo.name.characters.first, style: serif(28, color: C.goldSoft)) : const Icon(Icons.person_outline, color: C.goldSoft, size: 30),
              ),
              const SizedBox(height: 10),
              Text(app.loggedIn ? 'வணக்கம், ${Demo.name}' : 'வணக்கம்!', style: serif(18, color: Colors.white)),
              if (app.loggedIn && m.length == 10) ...[
                const SizedBox(height: 2),
                Text('+91 ${m.substring(0, 5)} ${m.substring(5)}', style: sans(13, color: C.navyMute)),
                Text('உறுப்பினர் எண் : ${Demo.member}', style: sans(13, color: C.navyMute)),
              ],
              if (!app.loggedIn) ...[
                const SizedBox(height: 12),
                PrimaryButton('Passbook-ல் உள்நுழை', gold: true, onTap: () {
                  close();
                  openPassbookLogin(context);
                }),
              ],
            ]),
          )),
          item(Icons.person_outline, 'என் விவரம்', () {
            close();
            Navigator.of(context).push(MaterialPageRoute(builder: (_) => const MyDetailsPage()));
          }),
          item(Icons.menu_book_outlined, 'என் Passbook', () {
            close();
            go(2);
          }),
          item(Icons.key_outlined, 'mPIN மாற்ற / மறந்துவிட்டேன்', () => whatsApp(context, 'வணக்கம், என் mPIN மாற்ற / புது Activation code வேண்டும்.\nமொபைல்: ${app.mobile}')),
          item(Icons.notifications_none, 'அறிவிப்புகள்', () {
            close();
            go(3);
          }),
          item(Icons.card_giftcard, 'நண்பரை சேர்க்க (Referral)', () {
            close();
            Navigator.of(context).push(MaterialPageRoute(builder: (_) => const ReferralPage()));
          }),
          item(Icons.event_available, 'நகை வாங்க வருகை பதிவு', () {
            close();
            Navigator.of(context).push(MaterialPageRoute(builder: (_) => const VisitPage()));
          }),
          item(Icons.favorite_border, 'விருப்பப் பட்டியல்', () {
            close();
            openFavorites(context);
          }),
          item(Icons.diamond_outlined, 'சேமிப்புத் திட்டங்கள்', () {
            close();
            go(1);
          }),
          item(Icons.call_outlined, 'கடையைத் தொடர்பு கொள்ள', () {
            close();
            go(4);
          }),
          item(Icons.vibration, 'அதிர்வு', () => setLocal(() => app.haptics = !app.haptics),
              trailing: Switch(value: app.haptics, onChanged: (v) => setLocal(() => app.haptics = v))),
          item(Icons.shield_outlined, 'தனியுரிமைக் கொள்கை', () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => const PrivacyPage()))),
          item(Icons.delete_outline, 'கணக்கை நீக்க கோரிக்கை', () {
            close();
            requestAccountDeletion(context);
          }),
          if (app.loggedIn)
            item(Icons.logout, 'வெளியேறு', () {
              app.logout();
              Navigator.of(context).pushAndRemoveUntil(MaterialPageRoute(builder: (_) => const WelcomeScreen()), (_) => false);
            }, color: C.red),
          Padding(
            padding: const EdgeInsets.all(20),
            child: Text('சுப்புலட்சுமி தங்க மாளிகை · புளியங்குடி\nApp v0.9.67$kBuildAt', textAlign: TextAlign.center, style: sans(12, color: C.mute, height: 1.6)),
          ),
        ]);
      }),
    );
  }
}


/// கணக்கு (Profile) tab — same items as the website's Profile page.
// when this copy of the app was built (IST), so a phone that still runs an old copy is easy to spot
final String kBuildAt = const String.fromEnvironment('BUILD_AT') == '' ? '' : ' · ${const String.fromEnvironment('BUILD_AT').replaceAll('_', ' ')}';

class ProfileTab extends StatelessWidget {
  const ProfileTab({super.key, required this.go});
  final ValueChanged<int> go;

  // 2026-12-21 redesign (design image 17-account): soft-gold round icons with a gold rim, big serif labels,
  // maroon chevrons; group titles sit in a gold pill on the card's top edge.
  Widget _row(IconData icon, String label, VoidCallback onTap, {Widget? trailing, Color color = C.ink, bool first = false}) => InkWell(
        onTap: () {
          tapFeel();
          onTap();
        },
        child: Container(
          constraints: const BoxConstraints(minHeight: 68),
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
          decoration: BoxDecoration(border: first ? null : const Border(top: BorderSide(color: Color(0xFFEBDDB8)))),
          child: Row(children: [
            Container(
              width: 50,
              height: 50,
              alignment: Alignment.center,
              decoration: BoxDecoration(color: color == C.red ? const Color(0xFFFBEAEA) : const Color(0xFFFBEFCF), shape: BoxShape.circle, border: Border.all(color: color == C.red ? const Color(0xFFE7A5A5) : C.gold, width: 1.4)),
              child: Icon(icon, size: 26, color: color == C.red ? C.red : C.navy),
            ),
            const SizedBox(width: 14),
            Expanded(child: FittedBox(fit: BoxFit.scaleDown, alignment: Alignment.centerLeft, child: Text(label, maxLines: 1, style: serif(18, color: color, weight: FontWeight.w600, height: 1.3)))),
            trailing ?? const Icon(Icons.chevron_right_rounded, size: 30, color: C.navy),
          ]),
        ),
      );

  Widget _group(List<Widget> rows, {String? title}) {
    final card = Container(
      margin: EdgeInsets.only(top: title == null ? 16 : 34),
      padding: EdgeInsets.only(top: title == null ? 0 : 16),
      decoration: BoxDecoration(
        color: const Color(0xFFFFFBF2),
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: const Color(0xFFE6CF94), width: 1.4),
        boxShadow: const [BoxShadow(color: Color(0x0F4A0D18), blurRadius: 16, offset: Offset(0, 6))],
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: rows),
    );
    if (title == null) return card;
    return Stack(clipBehavior: Clip.none, children: [
      card,
      Positioned(
        top: 14,
        left: 0,
        right: 0,
        child: Center(
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 26, vertical: 6),
            decoration: BoxDecoration(borderRadius: BorderRadius.circular(99), gradient: const LinearGradient(colors: [Color(0xFFFBEBC0), Color(0xFFF1D898)]), border: Border.all(color: C.gold, width: 1.4)),
            child: Text(title, style: serif(19, color: C.navy, weight: FontWeight.w700)),
          ),
        ),
      ),
    ]);
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: app,
      builder: (context, _) {
        final m = app.mobile;
        final head = Container(
          padding: const EdgeInsets.fromLTRB(16, 18, 16, 18),
          // always the maroon velvet here: the silver one has a bright streak right behind the name
          decoration: schemeBgDeco(silver: false, radius: BorderRadius.circular(22), frame: Border.all(color: C.gold, width: 1.6), shadow: const [BoxShadow(color: Color(0x336E1423), blurRadius: 18, offset: Offset(0, 8))]),
          child: IntrinsicHeight(
            child: Row(children: [
              Container(
                width: 84,
                height: 84,
                alignment: Alignment.center,
                decoration: BoxDecoration(shape: BoxShape.circle, color: const Color(0xFFFFFBF2), border: Border.all(color: C.gold, width: 2.4)),
                child: app.loggedIn ? HeavyText(String.fromCharCode(Demo.name.runes.first), style: serif(40, color: C.navy, weight: FontWeight.w700)) : const Icon(Icons.person, size: 44, color: C.navy),
              ),
              Container(width: 1.4, margin: const EdgeInsets.symmetric(horizontal: 14, vertical: 4), color: C.gold),
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisAlignment: MainAxisAlignment.center, children: [
                  FittedBox(fit: BoxFit.scaleDown, alignment: Alignment.centerLeft, child: HeavyText(app.loggedIn ? Demo.name : 'உங்க கணக்கு', textAlign: TextAlign.left, weight: .02, style: serif(28, color: Colors.white, weight: FontWeight.w700))),
                  if (app.loggedIn && m.length == 10) FittedBox(fit: BoxFit.scaleDown, alignment: Alignment.centerLeft, child: Text('+91 ${m.substring(0, 5)} ${m.substring(5)}', style: serif(20, color: Colors.white, weight: FontWeight.w700))),
                  Container(height: 1.4, margin: const EdgeInsets.symmetric(vertical: 8), color: const Color(0xB3E2BE68)),
                  app.loggedIn
                      ? Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                          Text('${Demo.scheme.contains('திட்டம்') ? Demo.scheme : '${Demo.scheme} திட்டம்'}', maxLines: 2, style: serif(14.5, color: C.goldSoft, weight: FontWeight.w700, height: 1.3)),
                          const SizedBox(height: 2),
                          Text('கணக்கு எண்  ${Demo.member}', maxLines: 1, style: sans(13.5, color: Colors.white, weight: FontWeight.w700)),
                        ])
                      : Text('Passbook, தவணை, Referral எல்லாம் பார்க்க mPIN போட்டு நுழையுங்கள்.', style: sans(13.5, color: C.goldSoft, height: 1.45)),
                ]),
              ),
            ]),
          ),
        );
        return SafeArea(
          child: ListView(padding: const EdgeInsets.fromLTRB(16, 18, 16, 24), children: [
            Center(child: FittedBox(fit: BoxFit.scaleDown, child: HeavyText('என் கணக்கு', style: serif(34, color: C.navy, weight: FontWeight.w700)))),
            LotusDivider(width: MediaQuery.of(context).size.width * .34, size: 24),
            const SizedBox(height: 12),
            head,
            if (!app.loggedIn) ...[
              const SizedBox(height: 12),
              PrimaryButton('mPIN போட்டு நுழைய', onTap: () => openPassbookLogin(context)),
            ],
            if (app.loggedIn)
              _group([
                _row(Icons.person_outline_rounded, 'என் விவரம்', () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => const MyDetailsPage())), first: true),
                _row(Icons.menu_book_outlined, 'என் Passbook', () => go(2)),
                _row(Icons.lock_outline_rounded, 'mPIN மாற்ற / மறந்துவிட்டேன்', () => whatsApp(context, 'வணக்கம், என் mPIN மாற்ற / புது Activation code வேண்டும்.\nமொபைல்: ${app.mobile}')),
                _row(Icons.groups_rounded, 'நண்பரை சேர்க்க (Referral)', () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => const ReferralPage()))),
                _row(Icons.diamond_outlined, 'நகை வாங்க வருகை பதிவு', () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => const VisitPage()))),
              ]),
            _group([
              _row(Icons.favorite_border, 'விருப்பப் பட்டியல்', () => openFavorites(context), first: true),
            ]),
            StatefulBuilder(builder: (context, setLocal) {
              return _group([
                _row(Icons.notifications_none_rounded, 'அதிர்வு', () => setLocal(() => app.haptics = !app.haptics),
                    first: true, trailing: Switch(value: app.haptics, onChanged: (v) => setLocal(() => app.haptics = v))),
                if (app.loggedIn) const _BioRow(),
                _row(Icons.record_voice_over_outlined, 'வரவேற்புக் குரல்', () => WelcomeVoice.play(), trailing: const Icon(Icons.play_circle_outline, color: C.navy)),
                _row(Icons.settings_outlined, 'Notification அமைப்பு', () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => const NotifySettingsPage()))),
                _row(Icons.support_agent_outlined, 'உதவி & தொடர்பு', () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => const HelpPage()))),
                _row(Icons.info_outline, 'எங்களைப் பற்றி', () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => const AboutPage()))),
                _row(Icons.shield_outlined, 'தனியுரிமைக் கொள்கை', () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => const PrivacyPage()))),
                if (app.loggedIn) _row(Icons.delete_outline, 'கணக்கை நீக்க கோரிக்கை', () => requestAccountDeletion(context)),
              ], title: 'அமைப்புகள்');
            }),
            _group([
              _row(Icons.forum_outlined, 'எங்களிடம் கேளுங்கள்', () => openChat(context), first: true,
                  trailing: ValueListenableBuilder<int>(
                      valueListenable: chatUnread,
                      builder: (_, n, __) => n > 0 ? Badge(label: Text('$n'), backgroundColor: C.red) : const Icon(Icons.chevron_right, color: C.mute))),
              _row(Icons.call_outlined, 'கடைக்கு அழை · 97919 18344', () => callShop(context)),
              _row(Icons.chat_outlined, 'WhatsApp-ல் பேச', () => whatsApp(context)),
              _row(Icons.location_on_outlined, 'வழி காட்டு', () => openMaps(context)),
            ], title: 'உதவி & தொடர்பு'),
            if (app.loggedIn) ...[
              const SizedBox(height: 18),
              SizedBox(
                height: 60,
                child: OutlinedButton(
                  onPressed: () {
                    tapFeel();
                    app.logout();
                    Navigator.of(context).pushAndRemoveUntil(MaterialPageRoute(builder: (_) => const WelcomeScreen()), (_) => false);
                  },
                  style: OutlinedButton.styleFrom(backgroundColor: const Color(0xFFFCE4E4), side: const BorderSide(color: Color(0xFFD9534F), width: 1.6), shape: const StadiumBorder()),
                  child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                    const Icon(Icons.logout_rounded, size: 28, color: C.red),
                    const SizedBox(width: 14),
                    Text('வெளியேறு', style: serif(22, color: C.red, weight: FontWeight.w700)),
                  ]),
                ),
              ),
            ],
            const SizedBox(height: 18),
            // hidden for customers: long-press the version line to open the sample passbook
            GestureDetector(
              onLongPress: () {
                HapticFeedback.mediumImpact();
                Navigator.of(context).push(MaterialPageRoute(builder: (_) => const DemoPassbookPage()));
              },
              child: Center(child: Text('சுப்புலட்சுமி தங்க மாளிகை · புளியங்குடி\nApp v0.9.67$kBuildAt', textAlign: TextAlign.center, style: sans(12, color: C.mute, height: 1.6))),
            ),
          ]),
        );
      },
    );
  }
}


/// "ஏன் தங்கத்தில் சேமிக்க வேண்டும்?" — same four points as the website.
void showWhyGold(BuildContext context) {
  const pts = [
    'உலகளவில் தங்கம் ஒரு பாதுகாப்பான சேமிப்பு பொருள் ஆகும்.',
    'நீங்கள் சேமிக்க நினைக்கும் மிகக் குறைந்த அளவிலான பணத்தையும் சேமிப்புத் திட்டங்களின் மூலம் தங்கமாக மாற்றி சேமிக்க முடியும்.',
    'இந்த சேமிப்பின் மூலம் தங்கநகை வாங்கும்போது சேதாரம் மற்றும் செய்கூலிக்கு நீங்கள் கொடுக்க வேண்டிய பணத்தை மிச்சப்படுத்தலாம்.',
    'சேமிப்பு கணக்கிற்கான Passbook எப்போதும் உங்கள் உள்ளங்கையிலேயே இருக்கும்.',
  ];
  showModalBottomSheet(
    context: context,
    backgroundColor: C.ivory,
    isScrollControlled: true,
    shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
    builder: (ctx) => SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(22, 20, 22, 20),
        child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Text('ஏன் தங்கத்தில் சேமிக்க வேண்டும்?', style: serif(20, color: C.ink, weight: FontWeight.w700)),
          const SizedBox(height: 14),
          for (final p in pts)
            Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                const Padding(padding: EdgeInsets.only(top: 3), child: Icon(Icons.check_circle, size: 18, color: C.gold)),
                const SizedBox(width: 10),
                Expanded(child: Text(p, style: sans(14.5, height: 1.6))),
              ]),
            ),
          const SizedBox(height: 4),
          PrimaryButton('சரி', onTap: () => Navigator.of(ctx).pop()),
        ]),
      ),
    ),
  );
}


/// Home savings card (2026-12-21 redesign, design image 05-home): maroon velvet, the family on the left,
/// scheme name, months paid, gold progress bar and a gold "தவணை செலுத்த" pill on the right.
class _SavingsHero extends StatelessWidget {
  const _SavingsHero({required this.go});
  final ValueChanged<int> go;
  static String _schemeTitle() {
    var n = Demo.scheme.trim();
    // the shop name is all around this card already: "சுப்புலட்சுமி சூப்பர் சில்வர்" → "சூப்பர் சில்வர்"
    if (n.startsWith('சுப்புலட்சுமி ') && n.split(' ').length > 2) n = n.substring('சுப்புலட்சுமி '.length);
    final t = n.contains('திட்டம்') ? n : '$n திட்டம்';
    final i = t.lastIndexOf(' ');
    return i > 0 ? '${t.substring(0, i)}\n${t.substring(i + 1)}' : t;
  }
  @override
  Widget build(BuildContext context) {
    final paid = Demo.paidCount, months = Demo.months;
    final pay = Demo.canPay;
    final label = pay ? (Demo.silver && Demo.paidThisMonth ? 'மேலும் சேமிக்க' : 'தவணை செலுத்த') : 'Passbook பார்க்க';
    Future<void> onPill() async {
      tapFeel();
      if (!pay) return go(2);
      final ok = await Navigator.of(context).push<bool>(MaterialPageRoute(builder: (_) => const PayPage()));
      if (ok == true) app.refreshPassbook();
    }

    return Material(
      color: Colors.transparent,
      child: InkWell(
        borderRadius: BorderRadius.circular(22),
        onTap: () {
          tapFeel();
          go(2);
        },
        child: Ink(
          height: 176,
          decoration: schemeBgDeco(
            silver: Demo.silver,
            radius: BorderRadius.circular(22),
            frame: Border.all(color: const Color(0xA6D6B56D)),
            shadow: const [BoxShadow(color: Color(0x406E1423), blurRadius: 22, offset: Offset(0, 10))],
          ),
          child: Row(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            Expanded(
              flex: 54,
              child: ClipRRect(
                borderRadius: const BorderRadius.only(bottomLeft: Radius.circular(22)),
                child: Padding(
                  padding: const EdgeInsets.only(left: 4, top: 14),
                  child: Image.asset('assets/cast/family.webp', fit: BoxFit.cover, alignment: Alignment.topCenter, filterQuality: FilterQuality.medium),
                ),
              ),
            ),
            Container(width: 1.4, margin: const EdgeInsets.symmetric(vertical: 18), color: C.gold),
            Expanded(
              flex: 46,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(10, 12, 10, 12),
                child: Column(mainAxisAlignment: MainAxisAlignment.center, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                  FittedBox(fit: BoxFit.scaleDown, child: GoldText(_schemeTitle(), shine: true, style: serif(20, weight: FontWeight.w700).copyWith(height: 1.2))),
                  const SizedBox(height: 6),
                  FittedBox(fit: BoxFit.scaleDown, child: Text('$paid / $months மாதம்', style: sans(17, color: Colors.white, weight: FontWeight.w700))),
                  const SizedBox(height: 8),
                  SizedBox(
                    height: 12,
                    child: DecoratedBox(
                      decoration: BoxDecoration(color: const Color(0x66000000), borderRadius: BorderRadius.circular(99), border: Border.all(color: const Color(0x80D6B56D))),
                      child: Align(
                        alignment: Alignment.centerLeft,
                        child: FractionallySizedBox(
                          widthFactor: months == 0 ? 0 : (paid / months).clamp(0.0, 1.0),
                          heightFactor: 1,
                          child: DecoratedBox(decoration: BoxDecoration(borderRadius: BorderRadius.circular(99), gradient: const LinearGradient(colors: [Color(0xFFE2BE68), Color(0xFFFBE6A6)]))),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 10),
                  ShineSweep(child: SizedBox(
                    width: double.infinity,
                    height: 40,
                    child: Material(
                      shape: const StadiumBorder(side: BorderSide(color: Color(0xFFF1DCA4))),
                      clipBehavior: Clip.antiAlias,
                      child: Ink(
                        decoration: const BoxDecoration(gradient: LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [Color(0xFFFBE6A6), Color(0xFFE2BE68)])),
                        child: InkWell(
                          onTap: onPill,
                          child: Padding(padding: const EdgeInsets.symmetric(horizontal: 8), child: Center(child: FittedBox(fit: BoxFit.scaleDown, child: Text(label, maxLines: 1, softWrap: false, style: serif(15, color: C.navy2, weight: FontWeight.w700))))),
                        ),
                      ),
                    ),
                  )),
                ]),
              ),
            ),
          ]),
        ),
      ),
    );
  }
}

/// Sample passbook (owner preview): pick a scheme and how many installments are paid.
/// Data lives only in memory; nothing is written to the shop database and no payment runs.
class DemoPassbookPage extends StatefulWidget {
  const DemoPassbookPage({super.key});
  @override
  State<DemoPassbookPage> createState() => _DemoPassbookPageState();
}

class _DemoPassbookPageState extends State<DemoPassbookPage> {
  late Scheme sc = app.schemes.first;
  int paid = 11;

  @override
  void initState() {
    super.initState();
    paid = sc.months;
    WidgetsBinding.instance.addPostFrameCallback((_) => _apply());
  }

  @override
  void dispose() {
    app.demoPb = null; // back to the real passbook
    WidgetsBinding.instance.addPostFrameCallback((_) => app.setDemo(null));
    super.dispose();
  }

  void _apply() {
    final now = nowIst();
    final int p = paid > sc.months ? sc.months : (paid < 0 ? 0 : paid);
    final start = DateTime(now.year, now.month - (p > 0 ? p - 1 : 0), 5);
    final amt = sc.silver ? 500 : (sc.fixed ? 2000 : 1000);
    final rate = sc.silver ? 210 : 13160;
    String d(DateTime x) => '${x.year}-${x.month.toString().padLeft(2, '0')}-${x.day.toString().padLeft(2, '0')}';
    app.setDemo({
      'name': 'மாதிரி வாடிக்கையாளர்',
      'scheme': sc.key,
      'start': d(start),
      'monthly_amount': amt,
      'refer': {'code': 'DEMO01'},
      'payments': [
        for (var i = 0; i < p; i++)
          {'on': d(DateTime(start.year, start.month + i, 5)), 'amount': amt, 'grams': sc.grams ? double.parse((amt / rate).toStringAsFixed(3)) : 0},
      ],
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.transparent,
      body: Column(children: [
        Expanded(child: PassbookTab(onBack: () => Navigator.of(context).pop())),
        Container(
          padding: EdgeInsets.fromLTRB(16, 10, 16, 10 + MediaQuery.of(context).padding.bottom),
          decoration: const BoxDecoration(color: Color(0xFFFFF4D6), border: Border(top: BorderSide(color: C.goldLine))),
          child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, mainAxisSize: MainAxisSize.min, children: [
            Text('மாதிரி Passbook · database-ல எதுவும் சேமிக்காது', style: sans(12.5, color: const Color(0xFF5A4410), weight: FontWeight.w700)),
            const SizedBox(height: 6),
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(children: [
                for (final s in app.schemes)
                  Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: ChoiceChip(
                      label: Text(s.name, style: sans(13, weight: FontWeight.w600)),
                      selected: s.key == sc.key,
                      selectedColor: C.goldSoft,
                      onSelected: (_) {
                        setState(() {
                          sc = s;
                          paid = paid > s.months ? s.months : paid;
                        });
                        _apply();
                      },
                    ),
                  ),
              ]),
            ),
            Row(children: [
              Text('கட்டியது: $paid / ${sc.months}', style: sans(13.5, weight: FontWeight.w700)),
              Expanded(
                child: Slider(
                  value: paid.toDouble(),
                  min: 0,
                  max: sc.months.toDouble(),
                  divisions: sc.months,
                  activeColor: C.navy,
                  onChanged: (v) => setState(() => paid = v.round()),
                  onChangeEnd: (_) => _apply(),
                ),
              ),
            ]),
          ]),
        ),
      ]),
    );
  }
}



/// Latest notice on home (important updates).
class _NoticePreview extends StatelessWidget {
  const _NoticePreview(this.n, {required this.onTap});
  final Map<String, dynamic> n;
  final VoidCallback onTap;
  @override
  Widget build(BuildContext context) {
    final body = (n['body'] ?? '').toString().trim();
    return Material(
      color: Colors.transparent,
      child: InkWell(
        borderRadius: BorderRadius.circular(18),
        onTap: () {
          tapFeel();
          onTap();
        },
        child: LuxCard(
          child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
            const RingIcon(Icons.campaign_outlined, size: 44),
            const SizedBox(width: 14),
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text((n['title'] ?? '').toString(), maxLines: 2, overflow: TextOverflow.ellipsis, style: sans(15, weight: FontWeight.w700, height: 1.4)),
                if (body.isNotEmpty) ...[
                  const SizedBox(height: 4),
                  Text(body, maxLines: 2, overflow: TextOverflow.ellipsis, style: sans(13.5, color: C.mute, height: 1.5)),
                ],
                const SizedBox(height: 6),
                Text(taDate((n['created_at'] ?? '').toString()), style: sans(12, color: C.goldText, weight: FontWeight.w600)),
              ]),
            ),
          ]),
        ),
      ),
    );
  }
}


/// கணக்கு → அமைப்புகள்: fingerprint login on / off (shown only on phones with a fingerprint).
class _BioRow extends StatefulWidget {
  const _BioRow();
  @override
  State<_BioRow> createState() => _BioRowState();
}

class _BioRowState extends State<_BioRow> {
  bool? can, on;
  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final c = await Bio.available();
    final o = await Bio.enabledFor(app.mobile);
    if (mounted) {
      setState(() {
        can = c;
        on = o;
      });
    }
  }

  Future<void> _set(bool v) async {
    if (v) {
      final ok = await Bio.enable(app.mobile, app.pin);
      if (!ok && mounted) showNote(context, 'சரிபார்ப்பு தோல்வியடைந்தது. மீண்டும் முயற்சிக்கவும்.');
    } else {
      await Bio.disable();
      await Bio.setWanted(app.mobile, false);
    }
    await _load();
  }

  @override
  Widget build(BuildContext context) {
    if (can != true) return const SizedBox.shrink();
    return InkWell(
      onTap: () => _set(!(on ?? false)),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        decoration: const BoxDecoration(border: Border(top: BorderSide(color: Color(0xFFF1E9D8)))),
        child: Row(children: [
          Container(
            width: 40,
            height: 40,
            alignment: Alignment.center,
            decoration: BoxDecoration(color: C.ivory2, borderRadius: BorderRadius.circular(12)),
            child: const Icon(Icons.fingerprint, color: C.navy, size: 22),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text('கைரேகை / Phone lock உள்நுழைவு', style: sans(15.5, color: C.ink)),
              Text('ஒவ்வொரு முறையும் mPIN தேவையில்லை', style: sans(12.5, color: C.mute)),
            ]),
          ),
          Switch(value: on ?? false, onChanged: _set),
        ]),
      ),
    );
  }
}


/// Passbook tab before login (2026-12-21 redesign, design 20): Ramasamy and Meenakshi with an empty
/// passbook, a calm line, "திட்டங்களைப் பார்க்க" and "ஏற்கனவே சேர்ந்தவரா? Login".
class _GuestPassbook extends StatelessWidget {
  const _GuestPassbook({required this.go});
  final ValueChanged<int> go;
  @override
  Widget build(BuildContext context) {
    final w = MediaQuery.of(context).size.width;
    Widget person(String c) => ClipRect(child: SizedBox(width: w * .36, height: 230, child: FittedBox(fit: BoxFit.fitWidth, alignment: Alignment.topCenter, child: Image.asset('assets/cast/$c.webp', filterQuality: FilterQuality.medium))));
    return SafeArea(
      child: ListView(padding: const EdgeInsets.fromLTRB(22, 8, 22, 24), children: [
        Center(child: HeavyText('Passbook', style: serif(30, color: C.navy, weight: FontWeight.w700))),
        const LotusDivider(width: 110, size: 22),
        const SizedBox(height: 10),
        SizedBox(
          height: 240,
          child: Stack(alignment: Alignment.bottomCenter, children: [
            Container(width: 260, height: 230, decoration: const BoxDecoration(shape: BoxShape.circle, gradient: RadialGradient(colors: [Color(0xFFFBEBC0), Color(0x00FBF5E8)]))),
            Row(mainAxisAlignment: MainAxisAlignment.center, crossAxisAlignment: CrossAxisAlignment.end, children: [person('ramasamy'), person('meenakshi')]),
            // the empty gold-trimmed passbook they hold
            Positioned(
              bottom: 26,
              child: Container(
                width: 92,
                height: 64,
                decoration: BoxDecoration(
                  color: C.navy,
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: C.gold, width: 2.4),
                  boxShadow: const [BoxShadow(color: Color(0x55000000), blurRadius: 10, offset: Offset(0, 4))],
                ),
                child: const Icon(Icons.menu_book_rounded, color: C.goldSoft, size: 34),
              ),
            ),
          ]),
        ),
        const SizedBox(height: 14),
        Center(child: FittedBox(fit: BoxFit.scaleDown, child: HeavyText('இன்னும் திட்டத்தில் சேரவில்லை', style: serif(25, color: C.navy, weight: FontWeight.w700)))),
        LotusDivider(width: w * .3, size: 22),
        const SizedBox(height: 4),
        Text('மாதம் ₹1,000 முதல் தங்கம் சேமிக்கலாம்', textAlign: TextAlign.center, style: sans(17, color: C.ink, weight: FontWeight.w600, height: 1.5)),
        const SizedBox(height: 22),
        PrimaryButton('திட்டங்களைப் பார்க்க', onTap: () => go(1)),
        const SizedBox(height: 12),
        OutlineBtn('ஏற்கனவே சேர்ந்தவரா? Login', icon: Icons.lock_open_rounded, onTap: () => openPassbookLogin(context)),
      ]),
    );
  }
}
