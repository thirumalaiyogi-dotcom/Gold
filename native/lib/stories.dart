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
import 'usage.dart';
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
      height: 138,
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
                  width: 86,
                  child: Column(children: [
                    Stack(clipBehavior: Clip.none, children: [
                      Container(
                        width: 84,
                        height: 84,
                        padding: const EdgeInsets.all(3.5),
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          gradient: isSeen ? null : const LinearGradient(colors: [Color(0xFFF3D68A), C.gold, Color(0xFF9E7A2E)], begin: Alignment.topLeft, end: Alignment.bottomRight),
                          color: isSeen ? const Color(0xFFD9D0C4) : null,
                        ),
                        child: Container(
                          padding: const EdgeInsets.all(2),
                          decoration: const BoxDecoration(shape: BoxShape.circle, color: C.navy2),
                          child: ClipOval(child: SizedBox(width: 73, height: 73, child: NetImage('${s['image_url']}', radius: 37, thumb: true))),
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
  // 2026-12-21 redesign: no box or ribbon — an ornate centred title, then the round photos.
  Widget build(BuildContext context) => Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        const SectionTitle('புதியவை', center: true),
        StoryRow(go: go),
      ]);

}

Future<void> openStories(BuildContext context, int start, ValueChanged<int> go) {
  Usage.screen('புதியவை');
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

  // 2026-12-23 (owner): a plain row of full-colour cards you swipe with a finger — every category is
  // visible, no faded grey side cards, and no arrow buttons sitting under the chat button.
  @override
  Widget build(BuildContext context) {
    final list = app.cats;
    if (list.isEmpty) return const SizedBox.shrink();
    // two cards and a bit of the third, so it is obvious the row slides
    return LayoutBuilder(builder: (context, box) {
      final cw = ((box.maxWidth - 32 - 24) / 2.3).clamp(130.0, 190.0);
      return SizedBox(
      height: cw * 1.45 + 16,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.fromLTRB(16, 4, 16, 12),
        itemCount: list.length,
        separatorBuilder: (_, __) => const SizedBox(width: 12),
        itemBuilder: (context, i) {
          final c = list[i];
          final name = '${c['name']}';
          return Semantics(
            button: true,
            label: '$name — டிசைன்கள் பார்க்க',
            child: GestureDetector(
              onTap: () => _open(c),
              child: Container(
                width: cw,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(22),
                  border: Border.all(color: C.goldLine, width: 1.3),
                  boxShadow: const [BoxShadow(color: Color(0x2E3C0A14), blurRadius: 14, offset: Offset(0, 7))],
                ),
                clipBehavior: Clip.antiAlias,
                child: Stack(fit: StackFit.expand, children: [
                  NetImage('${c['image_url']}', radius: 21, thumb: true),
                  // dark wash at the bottom so the name always reads
                  const DecoratedBox(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        stops: [.45, 1],
                        colors: [Color(0x00000000), Color(0xE62A0710)],
                      ),
                    ),
                  ),
                  // thin inner gold frame, like a jewellery box
                  Positioned.fill(
                    child: IgnorePointer(
                      child: Container(
                        margin: const EdgeInsets.all(6),
                        decoration: BoxDecoration(borderRadius: BorderRadius.circular(17), border: Border.all(color: const Color(0x8CE8CD96), width: .9)),
                      ),
                    ),
                  ),
                  Positioned(
                    left: 14,
                    right: 12,
                    bottom: 14,
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [
                      Text(name, maxLines: 2, overflow: TextOverflow.ellipsis, style: serif(18, color: Colors.white, weight: FontWeight.w700, height: 1.25)),
                      const SizedBox(height: 4),
                      Row(children: [
                        Text('டிசைன்கள்', style: sans(12.5, color: C.goldSoft, weight: FontWeight.w700)),
                        const SizedBox(width: 3),
                        const Icon(Icons.arrow_forward_rounded, size: 14, color: C.goldSoft),
                      ]),
                    ]),
                  ),
                ]),
              ),
            ),
          );
        },
      ),
    );
    });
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
                  NetImage('${s['image_url']}'),
                  const DecoratedBox(decoration: BoxDecoration(gradient: LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, stops: [.5, 1], colors: [Color(0x00000000), Color(0xCC2A0610)]))),
                  Positioned(left: 14, right: 14, bottom: 12, child: Text('✨ ${s['title']}  ›', style: sans(15.5, color: Colors.white, weight: FontWeight.w700))),
                ]),
              ),
            ),
          )
        else
          Container(
            padding: const EdgeInsets.all(16),
            decoration: schemeBgDeco(radius: BorderRadius.circular(18)),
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
