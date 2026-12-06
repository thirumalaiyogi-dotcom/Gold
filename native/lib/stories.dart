import 'dart:async';
import 'dart:ui' show ImageFilter;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'links.dart';
import 'chat.dart';
import 'gallery.dart';
import 'likes.dart';
import 'main.dart';
import 'rates.dart';
import 'ui.dart';

/// Stories the customer has already opened (gold ring → grey ring).
final ValueNotifier<Set<String>> storySeen = ValueNotifier(<String>{});
bool _seenLoaded = false;
Future<void> _loadSeen() async {
  if (_seenLoaded) return;
  _seenLoaded = true;
  try {
    final sp = await SharedPreferences.getInstance();
    storySeen.value = (sp.getStringList('story_seen') ?? const []).toSet();
  } catch (_) {}
}

String _key(Map<String, dynamic> s) => '${s['title'] ?? ''}'.trim().toLowerCase();

/// [start, end) of each collection (same name) in app.stories.
List<List<int>> storyGroups() {
  final l = app.stories, g = <List<int>>[];
  for (var i = 0; i < l.length; i++) {
    if (g.isEmpty || _key(l[i]) != _key(l[g.last[0]])) {
      g.add([i, i + 1]);
    } else {
      g.last[1] = i + 1;
    }
  }
  return g;
}

Future<void> _markSeen(String id) async {
  if (storySeen.value.contains(id)) return;
  storySeen.value = {...storySeen.value, id};
  try {
    final sp = await SharedPreferences.getInstance();
    await sp.setStringList('story_seen', storySeen.value.take(60).toList());
  } catch (_) {}
}

/// "✨ புதுசு என்ன" — round story bubbles (staff panel adds them).
class StoryRow extends StatefulWidget {
  const StoryRow({super.key, required this.go});
  final ValueChanged<int> go;
  @override
  State<StoryRow> createState() => _StoryRowState();
}

class _StoryRowState extends State<StoryRow> {
  @override
  void initState() {
    super.initState();
    _loadSeen();
  }

  @override
  Widget build(BuildContext context) {
    final list = app.stories;
    final groups = storyGroups();
    return SizedBox(
      height: 126,
      child: ValueListenableBuilder<Set<String>>(
        valueListenable: storySeen,
        builder: (context, seen, _) => ListView.separated(
          scrollDirection: Axis.horizontal,
          padding: const EdgeInsets.symmetric(horizontal: 2),
          itemCount: groups.length,
          separatorBuilder: (_, __) => const SizedBox(width: 14),
          itemBuilder: (context, gi) {
            final g = groups[gi];
            final s = list[g[0]];
            final n = g[1] - g[0];
            final isSeen = [for (var k = g[0]; k < g[1]; k++) '${list[k]['id']}'].every(seen.contains);
            // start at the first unseen photo of the collection
            var start = g[0];
            while (start < g[1] - 1 && seen.contains('${list[start]['id']}')) {
              start++;
            }
            if (isSeen) start = g[0];
            return Semantics(
              button: true,
              label: n > 1 ? '${s['title']}, $n படங்கள்' : '${s['title']}',
              child: InkWell(
                borderRadius: BorderRadius.circular(16),
                onTap: () => openStories(context, start, widget.go),
                child: SizedBox(
                  width: 76,
                  child: Column(children: [
                    Stack(clipBehavior: Clip.none, children: [
                      Container(
                        width: 72,
                        height: 72,
                        padding: const EdgeInsets.all(3),
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          gradient: isSeen ? null : const LinearGradient(colors: [Color(0xFFF3D68A), C.gold, Color(0xFF9E7A2E)], begin: Alignment.topLeft, end: Alignment.bottomRight),
                          color: isSeen ? const Color(0xFFD9D0C4) : null,
                        ),
                        child: Container(
                          padding: const EdgeInsets.all(2),
                          decoration: const BoxDecoration(shape: BoxShape.circle, color: Colors.white),
                          child: ClipOval(child: Image.network('${s['image_url']}', fit: BoxFit.cover, width: 62, height: 62, errorBuilder: (_, __, ___) => Container(color: C.ivory2))),
                        ),
                      ),
                      if (n > 1)
                        Positioned(
                          right: -2,
                          bottom: -2,
                          child: Container(
                            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                            decoration: BoxDecoration(color: C.navy, borderRadius: BorderRadius.circular(99), border: Border.all(color: Colors.white, width: 1.5)),
                            child: Row(mainAxisSize: MainAxisSize.min, children: [
                              const Icon(Icons.photo_library_outlined, size: 11, color: Colors.white),
                              const SizedBox(width: 3),
                              Text('$n', style: sans(11, color: Colors.white, weight: FontWeight.w700, height: 1.2)),
                            ]),
                          ),
                        ),
                    ]),
                    const SizedBox(height: 6),
                    Text('${s['title']}', maxLines: 2, overflow: TextOverflow.ellipsis, textAlign: TextAlign.center, style: sans(12, color: isSeen ? C.mute : C.ink, weight: FontWeight.w600, height: 1.3)),
                  ]),
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}

/// "புதியவை" — the story circles inside one white box with a gold ribbon label on top (like the "what's new" box in big apps).
class StoryBox extends StatelessWidget {
  const StoryBox({super.key, required this.go});
  final ValueChanged<int> go;
  @override
  Widget build(BuildContext context) => Stack(clipBehavior: Clip.none, children: [
        Container(
          margin: const EdgeInsets.only(top: 15),
          padding: const EdgeInsets.fromLTRB(12, 30, 12, 8),
          decoration: BoxDecoration(
            color: C.paper,
            borderRadius: BorderRadius.circular(22),
            border: Border.all(color: C.cardLine),
            boxShadow: const [BoxShadow(color: Color(0x0A4A0D18), blurRadius: 3, offset: Offset(0, 1)), BoxShadow(color: Color(0x0F4A0D18), blurRadius: 24, offset: Offset(0, 8))],
          ),
          child: StoryRow(go: go),
        ),
        Positioned(top: 0, left: 0, right: 0, child: Center(child: _ribbon('புதியவை'))),
      ]);

  static Widget _ribbon(String t) => Row(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
        Padding(padding: const EdgeInsets.only(top: 6), child: CustomPaint(size: const Size(9, 9), painter: _Fold(left: true))),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 26, vertical: 7),
          decoration: const BoxDecoration(
            gradient: LinearGradient(colors: [Color(0xFFF3D68A), C.gold, Color(0xFFE6C77E)]),
            borderRadius: BorderRadius.vertical(bottom: Radius.circular(10)),
            boxShadow: [BoxShadow(color: Color(0x22000000), blurRadius: 6, offset: Offset(0, 2))],
          ),
          child: Text(t, style: sans(15, color: C.navy, weight: FontWeight.w700)),
        ),
        Padding(padding: const EdgeInsets.only(top: 6), child: CustomPaint(size: const Size(9, 9), painter: _Fold(left: false))),
      ]);
}

class _Fold extends CustomPainter {
  _Fold({required this.left});
  final bool left;
  @override
  void paint(Canvas canvas, Size s) {
    final p = Path();
    if (left) {
      p..moveTo(s.width, 0)..lineTo(0, s.height)..lineTo(s.width, s.height)..close();
    } else {
      p..moveTo(0, 0)..lineTo(0, s.height)..lineTo(s.width, s.height)..close();
    }
    canvas.drawPath(p, Paint()..color = const Color(0xFF9E7A2E));
  }

  @override
  bool shouldRepaint(_Fold o) => o.left != left;
}

Future<void> openStories(BuildContext context, int start, ValueChanged<int> go) {
  tapFeel();
  return Navigator.of(context).push(PageRouteBuilder(
    opaque: true,
    transitionDuration: const Duration(milliseconds: 220),
    pageBuilder: (_, __, ___) => StoryViewer(start: start, go: go),
    transitionsBuilder: (_, a, __, child) => FadeTransition(opacity: a, child: ScaleTransition(scale: Tween(begin: .96, end: 1.0).animate(a), child: child)),
  ));
}

/// Full-screen story viewer: progress bars, 6 s per story, tap left/right, swipe down to close.
class StoryViewer extends StatefulWidget {
  const StoryViewer({super.key, required this.start, required this.go});
  final int start;
  final ValueChanged<int> go;
  @override
  State<StoryViewer> createState() => _StoryViewerState();
}

class _StoryViewerState extends State<StoryViewer> with SingleTickerProviderStateMixin {
  late int i = widget.start;
  late final AnimationController _t = AnimationController(vsync: this, duration: const Duration(seconds: 6))
    ..addStatusListener((s) {
      if (s == AnimationStatus.completed) _next();
    });
  double _drag = 0;

  List<Map<String, dynamic>> get list => app.stories;
  List<int> get _grp => storyGroups().firstWhere((g) => i >= g[0] && i < g[1], orElse: () => [i, i + 1]);

  @override
  void initState() {
    super.initState();
    Likes.load();
    _show();
  }

  @override
  void dispose() {
    _t.dispose();
    super.dispose();
  }

  void _show() {
    if (i >= list.length) return;
    _markSeen('${list[i]['id']}');
    _t.forward(from: 0);
  }

  void _next() {
    if (i < list.length - 1) {
      setState(() => i++);
      _show();
    } else {
      Navigator.of(context).maybePop();
    }
  }

  void _prev() {
    if (i > 0) {
      setState(() => i--);
    }
    _show();
  }

  void _action(Map<String, dynamic> s) {
    final l = '${s['btn_link'] ?? ''}';
    _t.stop();
    if (l == 'wa') {
      final img = '${s['image_url'] ?? ''}';
      askShop(context, message: 'வணக்கம், App-ல் பார்த்த "${s['title']}" பற்றி விபரம் வேண்டும்.', imageUrl: img.contains('/storage/v1/object/public/slides/') ? img : null);
    } else if (l == 'schemes') {
      Navigator.of(context).pop();
      widget.go(1);
    } else if (l == 'rate') {
      Navigator.of(context).pushReplacement(MaterialPageRoute(builder: (_) => const RatePage()));
    } else if (l.startsWith('https://')) {
      openLink(context, l);
    }
  }

  @override
  Widget build(BuildContext context) {
    if (list.isEmpty || i >= list.length) return const Scaffold(backgroundColor: Colors.black);
    final s = list[i];
    final pad = MediaQuery.of(context).padding;
    final hasBtn = '${s['btn_link'] ?? ''}'.isNotEmpty && '${s['btn_link']}' != 'null';
    final body = '${s['body'] ?? ''}';
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light,
      child: Scaffold(
        backgroundColor: const Color(0xFF1A0509),
        body: GestureDetector(
          onLongPressStart: (_) => _t.stop(),
          onLongPressEnd: (_) => _t.forward(),
          onVerticalDragUpdate: (d) => setState(() => _drag = (_drag + d.delta.dy).clamp(0, 400)),
          onVerticalDragEnd: (d) {
            if (_drag > 120 || (d.primaryVelocity ?? 0) > 700) {
              Navigator.of(context).maybePop();
            } else {
              setState(() => _drag = 0);
            }
          },
          onTapUp: (d) {
            final w = MediaQuery.of(context).size.width;
            d.globalPosition.dx < w * .3 ? _prev() : _next();
          },
          child: Transform.translate(
            offset: Offset(0, _drag),
            child: Stack(fit: StackFit.expand, children: [
              // same picture, blurred, fills the bands around a non-tall photo (design audit)
              ImageFiltered(
                imageFilter: ImageFilter.blur(sigmaX: 28, sigmaY: 28),
                child: Image.network('${s['image_url']}', fit: BoxFit.cover, errorBuilder: (_, __, ___) => const SizedBox()),
              ),
              const ColoredBox(color: Color(0x66000000)),
              Image.network('${s['image_url']}', key: ValueKey(s['id']), fit: BoxFit.contain,
                  loadingBuilder: (c, w, p) => p == null ? w : const Center(child: CircularProgressIndicator(color: C.gold)),
                  errorBuilder: (_, __, ___) => Center(child: Text('படம் திறக்க முடியல', style: sans(14, color: Colors.white70)))),
              // top: progress + title + close
              Positioned(
                left: 0,
                right: 0,
                top: 0,
                child: Container(
                  padding: EdgeInsets.fromLTRB(12, pad.top + 8, 6, 18),
                  decoration: const BoxDecoration(gradient: LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [Color(0xAA000000), Color(0x00000000)])),
                  child: Column(children: [
                    Row(children: [
                      for (var k = _grp[0]; k < _grp[1]; k++)
                        Expanded(
                          child: Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 2),
                            child: ClipRRect(
                              borderRadius: BorderRadius.circular(2),
                              child: AnimatedBuilder(
                                animation: _t,
                                builder: (_, __) => LinearProgressIndicator(
                                  minHeight: 3,
                                  value: k < i ? 1 : k > i ? 0 : _t.value,
                                  backgroundColor: Colors.white24,
                                  valueColor: const AlwaysStoppedAnimation(Colors.white),
                                ),
                              ),
                            ),
                          ),
                        ),
                    ]),
                    const SizedBox(height: 10),
                    Row(children: [
                      ClipOval(child: Image.asset('assets/coin.png', width: 32, height: 32, errorBuilder: (_, __, ___) => const SizedBox(width: 32))),
                      const SizedBox(width: 10),
                      Expanded(child: Text('${s['title']}', maxLines: 1, overflow: TextOverflow.ellipsis, style: sans(15.5, color: Colors.white, weight: FontWeight.w700))),
                      if (_grp[1] - _grp[0] > 1)
                        Text('${i - _grp[0] + 1} / ${_grp[1] - _grp[0]}', style: sans(13, color: Colors.white70, weight: FontWeight.w600)),
                      IconButton(
                        tooltip: 'மூடு',
                        onPressed: () => Navigator.of(context).maybePop(),
                        icon: const Icon(Icons.close, color: Colors.white, size: 28),
                      ),
                    ]),
                  ]),
                ),
              ),
              // bottom: text + button + ♡ / share
                Positioned(
                  left: 0,
                  right: 0,
                  bottom: 0,
                  child: Container(
                    padding: EdgeInsets.fromLTRB(18, 40, 18, pad.bottom + 18),
                    decoration: const BoxDecoration(gradient: LinearGradient(begin: Alignment.bottomCenter, end: Alignment.topCenter, colors: [Color(0xDD000000), Color(0x00000000)])),
                    child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                      if (body.isNotEmpty) Text(body, style: sans(15, color: Colors.white, height: 1.55)),
                      const SizedBox(height: 10),
                      Row(children: [
                        if (hasBtn)
                          Expanded(child: PrimaryButton('${s['btn_link']}' == 'wa' ? 'எங்களிடம் கேளுங்கள்' : '${s['btn_label'] ?? 'மேலும் பார்க்க'}', gold: true, onTap: () => _action(s)))
                        else
                          const Spacer(),
                        const SizedBox(width: 6),
                        LikeButton(type: 'story', id: s['id']),
                        IconButton(
                          tooltip: 'பகிர',
                          onPressed: () async {
                            _t.stop();
                            await shareJewel(context, imageUrl: '${s['image_url']}', title: '${s['title'] ?? ''}');
                            if (mounted) _t.forward();
                          },
                          icon: const Icon(Icons.share_outlined, color: Colors.white, size: 26),
                        ),
                      ]),
                    ]),
                  ),
                ),
            ]),
          ),
        ),
      ),
    );
  }
}

/// "💍 நகை வகைகள்" — coverflow: the middle card is big, the side cards peek smaller and dimmer.
/// Slides by itself every few seconds (loops), stops while the customer touches it; ‹ › buttons on the sides.
class CategoryStrip extends StatefulWidget {
  const CategoryStrip({super.key});
  @override
  State<CategoryStrip> createState() => _CategoryStripState();
}

class _CategoryStripState extends State<CategoryStrip> {
  static const _loop = 1000;
  late final PageController _pc;
  double _page = 0;
  Timer? _t;
  DateTime _pausedUntil = DateTime.fromMillisecondsSinceEpoch(0);

  int get _len => app.cats.length;

  @override
  void initState() {
    super.initState();
    final start = _len > 1 ? _len * (_loop ~/ 2) : 0;
    _page = start.toDouble();
    _pc = PageController(viewportFraction: .64, initialPage: start)
      ..addListener(() {
        if (mounted) setState(() => _page = _pc.page ?? _page);
      });
    _t = Timer.periodic(const Duration(milliseconds: 3600), (_) => _auto());
  }

  void _auto() {
    if (!mounted || !_pc.hasClients || _len < 2 || DateTime.now().isBefore(_pausedUntil)) return;
    _pc.nextPage(duration: const Duration(milliseconds: 700), curve: Curves.easeOutCubic);
  }

  void _pause() => _pausedUntil = DateTime.now().add(const Duration(seconds: 8));

  void _step(int d) {
    if (!_pc.hasClients) return;
    _pause();
    HapticFeedback.selectionClick();
    d > 0
        ? _pc.nextPage(duration: const Duration(milliseconds: 450), curve: Curves.easeOutCubic)
        : _pc.previousPage(duration: const Duration(milliseconds: 450), curve: Curves.easeOutCubic);
  }

  void _open(Map<String, dynamic> c) {
    HapticFeedback.selectionClick();
    Navigator.of(context).push(MaterialPageRoute(builder: (_) => CategoryGallery(cat: c)));
  }

  @override
  void dispose() {
    _t?.cancel();
    _pc.dispose();
    super.dispose();
  }

  Widget _arrow(IconData icon, int d, String label) => Semantics(
        button: true,
        label: label,
        child: GestureDetector(
          onTap: () => _step(d),
          child: Container(
            width: 38,
            height: 38,
            decoration: BoxDecoration(
              color: const Color(0xF2FFFFFF),
              shape: BoxShape.circle,
              border: Border.all(color: C.line2),
              boxShadow: const [BoxShadow(color: Color(0x22000000), blurRadius: 10, offset: Offset(0, 3))],
            ),
            child: Icon(icon, size: 22, color: C.navy),
          ),
        ),
      );

  @override
  Widget build(BuildContext context) {
    final list = app.cats;
    if (list.isEmpty) return const SizedBox.shrink();
    final n = list.length;
    final cur = list[((_page.round() % n) + n) % n];
    return Listener(
      onPointerDown: (_) => _pause(),
      child: Column(children: [
        SizedBox(
          height: 276,
          child: Stack(alignment: Alignment.center, children: [
            PageView.builder(
              controller: _pc,
              itemCount: n > 1 ? n * _loop : 1,
              itemBuilder: (context, i) {
                final c = list[i % n];
                final sd = (i - _page).clamp(-1.0, 1.0); // signed: −1 left · 0 centre · +1 right
                final d = sd.abs();
                final name = '${c['name']}';
                return Semantics(
                  button: true,
                  label: '$name — டிசைன்கள் பார்க்க',
                  child: GestureDetector(
                    onTap: () => d < .5 ? _open(c) : _pc.animateToPage(i, duration: const Duration(milliseconds: 450), curve: Curves.easeOutCubic),
                    // 3D coverflow: side cards turn away a little and step back
                    child: Transform(
                      alignment: Alignment.center,
                      transform: Matrix4.identity()
                        ..setEntry(3, 2, .0011)
                        ..rotateY(-sd * .32)
                        ..scale(1 - .15 * d, 1 - .15 * d),
                      child: Opacity(
                        opacity: 1 - .45 * d,
                        child: Container(
                          margin: const EdgeInsets.symmetric(horizontal: 4, vertical: 6),
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(24),
                            border: Border.all(color: d < .5 ? C.goldLine : C.line2, width: d < .5 ? 1.4 : 1),
                            boxShadow: [
                              BoxShadow(color: Color.fromRGBO(60, 10, 20, .24 * (1 - d)), blurRadius: 22, offset: const Offset(0, 12)),
                              BoxShadow(color: Color.fromRGBO(212, 177, 106, .28 * (1 - d)), blurRadius: 26, spreadRadius: -6),
                            ],
                          ),
                          clipBehavior: Clip.antiAlias,
                          child: Stack(fit: StackFit.expand, children: [
                            // gentle parallax while swiping
                            Image.network('${c['image_url']}', fit: BoxFit.cover, alignment: Alignment(sd * .6, 0), errorBuilder: (_, __, ___) => Container(color: C.ivory2)),
                            // soft fade only at the very bottom, so the photo stays bright
                            const DecoratedBox(
                              decoration: BoxDecoration(gradient: LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, stops: [.55, 1], colors: [Color(0x00000000), Color(0x991A0409)])),
                            ),
                            // thin inner gold frame, like a jewellery box
                            Positioned.fill(
                              child: IgnorePointer(
                                child: Container(
                                  margin: const EdgeInsets.all(7),
                                  decoration: BoxDecoration(
                                    borderRadius: BorderRadius.circular(18),
                                    border: Border.all(color: Color.fromRGBO(232, 205, 150, .55 * (1 - d)), width: .9),
                                  ),
                                ),
                              ),
                            ),
                            // ivory name plate (only on the centre card; side cards show just the photo)
                            Positioned(
                              left: 16,
                              right: 16,
                              bottom: 16,
                              child: Opacity(
                                opacity: (1 - d * 1.6).clamp(0.0, 1.0),
                                child: Container(
                                padding: const EdgeInsets.fromLTRB(12, 8, 12, 8),
                                decoration: BoxDecoration(
                                  color: const Color(0xF2FFFBF3),
                                  borderRadius: BorderRadius.circular(14),
                                  border: Border.all(color: C.goldLine),
                                  boxShadow: const [BoxShadow(color: Color(0x33000000), blurRadius: 10, offset: Offset(0, 3))],
                                ),
                                child: Column(mainAxisSize: MainAxisSize.min, children: [
                                  FittedBox(
                                    fit: BoxFit.scaleDown,
                                    child: Text(name, maxLines: 1, style: serif(16.5, color: C.head, height: 1.25)),
                                  ),
                                  if (d < .5) ...[
                                    const SizedBox(height: 2),
                                    Row(mainAxisSize: MainAxisSize.min, children: [
                                      Text('டிசைன்கள்', style: sans(11.5, color: const Color(0xFF8A6A2C), weight: FontWeight.w700)),
                                      const Icon(Icons.chevron_right_rounded, size: 15, color: Color(0xFF8A6A2C)),
                                    ]),
                                  ],
                                ]),
                              ),
                              ),
                            ),
                          ]),
                        ),
                      ),
                    ),
                  ),
                );
              },
            ),
          ]),
        ),
        const SizedBox(height: 10),
        Row(mainAxisAlignment: MainAxisAlignment.center, children: [
          if (n > 1) _arrow(Icons.chevron_left_rounded, -1, 'முந்தைய வகை'),
          if (n > 1) const SizedBox(width: 12),
          Flexible(
            child: GestureDetector(
              onTap: () => _open(cur),
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
                decoration: BoxDecoration(
                  color: C.navy,
                  borderRadius: BorderRadius.circular(999),
                  boxShadow: const [BoxShadow(color: Color(0x336E1423), blurRadius: 10, offset: Offset(0, 4))],
                ),
                child: Row(mainAxisSize: MainAxisSize.min, children: [
                  Flexible(child: Text('டிசைன்களைப் பார்க்க', maxLines: 1, overflow: TextOverflow.ellipsis, style: sans(13.5, color: Colors.white, weight: FontWeight.w700))),
                  const SizedBox(width: 6),
                  const Icon(Icons.arrow_forward_rounded, size: 16, color: Colors.white),
                ]),
              ),
            ),
          ),
          if (n > 1) const SizedBox(width: 12),
          if (n > 1) _arrow(Icons.chevron_right_rounded, 1, 'அடுத்த வகை'),
        ]),
        if (n > 1) ...[
          const SizedBox(height: 10),
          Text('${((_page.round() % n) + n) % n + 1} / $n', style: sans(12, color: C.mute, weight: FontWeight.w600)),
        ],
      ]),
    );
  }
}

/// Back on the home tab → "போறீங்களா?" sheet. true = really exit.
Future<bool> askExit(BuildContext context, ValueChanged<int> go) async {
  HapticFeedback.selectionClick();
  final s = app.stories.isNotEmpty ? app.stories.first : null;
  final r = await showModalBottomSheet<String>(
    context: context,
    backgroundColor: Colors.transparent,
    isScrollControlled: true,
    builder: (ctx) => Container(
      decoration: const BoxDecoration(color: C.formBg, borderRadius: BorderRadius.vertical(top: Radius.circular(26))),
      padding: EdgeInsets.fromLTRB(20, 10, 20, MediaQuery.of(ctx).padding.bottom + 18),
      child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Center(child: Container(width: 42, height: 4, decoration: BoxDecoration(color: C.line2, borderRadius: BorderRadius.circular(2)))),
        const SizedBox(height: 16),
        if (s != null)
          GestureDetector(
            onTap: () => Navigator.of(ctx).pop('story'),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(18),
              child: AspectRatio(
                aspectRatio: 16 / 10,
                child: Stack(fit: StackFit.expand, children: [
                  Image.network('${s['image_url']}', fit: BoxFit.cover, errorBuilder: (_, __, ___) => Container(color: C.ivory2)),
                  const DecoratedBox(decoration: BoxDecoration(gradient: LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, stops: [.5, 1], colors: [Color(0x00000000), Color(0xCC2A0610)]))),
                  Positioned(left: 14, right: 14, bottom: 12, child: Text('✨ ${s['title']}  ›', style: sans(15.5, color: Colors.white, weight: FontWeight.w700))),
                ]),
              ),
            ),
          )
        else
          Container(
            padding: const EdgeInsets.all(16),
            decoration: velvetDeco(radius: BorderRadius.circular(18)),
            child: Row(children: [
              Image.asset('assets/coin.png', width: 54, height: 54, errorBuilder: (_, __, ___) => const SizedBox(width: 54)),
              const SizedBox(width: 14),
              Expanded(child: Text('மாதம் சிறிது சேமித்து\nதங்க நகை வாங்குங்கள்', style: sans(15.5, color: Colors.white, weight: FontWeight.w700, height: 1.45))),
            ]),
          ),
        const SizedBox(height: 18),
        Text('வெளியேற விரும்புகிறீர்களா?', textAlign: TextAlign.center, style: serif(21)),
        const SizedBox(height: 6),
        Text(
          Demo.gold22 > 0 ? 'இன்றைய 22K விலை ${rupees(Demo.gold22)} / கிராம்' : 'சலுகைகள், விலை விவரங்கள் அனைத்தும் App-ல் உடனுக்குடன்',
          textAlign: TextAlign.center,
          style: sans(14.5, color: C.mute),
        ),
        const SizedBox(height: 18),
        PrimaryButton(s != null ? 'புதியவற்றைப் பார்க்க' : 'சேமிப்புத் திட்டங்கள் பார்க்க', onTap: () => Navigator.of(ctx).pop(s != null ? 'story' : 'schemes')),
        const SizedBox(height: 10),
        OutlineBtn('வெளியேறு', onTap: () => Navigator.of(ctx).pop('exit')),
      ]),
    ),
  );
  if (!context.mounted) return false;
  if (r == 'story') {
    openStories(context, 0, go);
  } else if (r == 'schemes') {
    go(1);
  }
  return r == 'exit';
}
