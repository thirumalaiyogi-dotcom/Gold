import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'api.dart';
import 'chat.dart';
import 'likes.dart';
import 'links.dart';
import 'usage.dart';
import 'ui.dart';
import 'visit.dart';

String _sv(dynamic v) {
  final t = '${v ?? ''}'.trim();
  return t == 'null' ? '' : t;
}

/// "22K 916 · 24.5 கி" from a design row (empty parts skipped).
String designSpec(Map<String, dynamic> p) {
  final w = num.tryParse(_sv(p['weight_g']));
  final ws = w == null ? '' : '${w == w.roundToDouble() ? w.toInt() : double.parse(w.toStringAsFixed(3))} கி';
  return [_sv(p['purity']), ws].where((e) => e.isNotEmpty).join(' · ');
}

List<String> designImages(Map<String, dynamic> p) => [
      '${p['image_url']}',
      ...((p['more_images'] as List?) ?? const []).map((e) => '$e').where((e) => e.startsWith('http')),
    ];

Widget designBadge(String b) {
  if (b != 'new' && b != 'best') return const SizedBox.shrink();
  final best = b == 'best';
  return Container(
    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
    decoration: BoxDecoration(
      color: best ? null : C.navy,
      gradient: best ? const LinearGradient(colors: [Color(0xFFF3D68A), C.gold]) : null,
      borderRadius: BorderRadius.circular(999),
    ),
    child: Text(best ? 'அதிகம் விற்பனை' : 'புதுசு', style: sans(11, color: best ? const Color(0xFF4C0F1A) : Colors.white, weight: FontWeight.w700)),
  );
}

/// நகை வகை → designs added by staff (gold_category_photos): cover header, filter chips, sort, 2-column cards.
/// Tap a card → DesignPage (photos, details, similar designs, enquire / visit).
class CategoryGallery extends StatefulWidget {
  const CategoryGallery({super.key, required this.cat});
  final Map<String, dynamic> cat;
  @override
  State<CategoryGallery> createState() => _CategoryGalleryState();
}

class _CategoryGalleryState extends State<CategoryGallery> {
  List<Map<String, dynamic>> photos = [];
  bool loading = true, failed = false;
  String chip = '';
  int sort = 0; // 0 புதியவை முதலில் · 1 எடை ↑ · 2 எடை ↓

  String get name => '${widget.cat['name']}';

  @override
  void initState() {
    super.initState();
    Usage.cat(name);
    _load();
    Likes.load();
  }

  Future<void> _load() async {
    setState(() {
      loading = true;
      failed = false;
    });
    try {
      final p = await Api.categoryPhotos(widget.cat['id']);
      if (mounted) setState(() => photos = p);
    } catch (_) {
      if (mounted) setState(() => failed = true);
    }
    if (mounted) setState(() => loading = false);
  }

  void _askWa() {
    final wa = '${widget.cat['wa_text'] ?? ''}';
    askShop(context, message: wa.isNotEmpty && wa != 'null' ? wa : 'வணக்கம், $name டிசைன்களின் படங்களை அனுப்ப முடியுமா?');
  }

  bool _isNew(Map<String, dynamic> p) {
    if (_sv(p['badge']) == 'new') return true;
    final t = DateTime.tryParse(_sv(p['created_at']));
    return t != null && DateTime.now().difference(t).inDays <= 30;
  }

  List<String> get _tags {
    final s = <String>[];
    for (final p in photos) {
      final t = _sv(p['tag']);
      if (t.isNotEmpty && !s.contains(t)) s.add(t);
    }
    return s;
  }

  bool get _hasWeights => photos.any((p) => num.tryParse(_sv(p['weight_g'])) != null);

  List<Map<String, dynamic>> get _shown {
    var l = photos.where((p) => chip.isEmpty || (chip == '__new' ? _isNew(p) : _sv(p['tag']) == chip)).toList();
    if (sort == 0) {
      l = l.reversed.toList();
    } else {
      double w(Map<String, dynamic> p) => (num.tryParse(_sv(p['weight_g'])) ?? (sort == 1 ? 1e9 : -1)).toDouble();
      l.sort((a, b) => sort == 1 ? w(a).compareTo(w(b)) : w(b).compareTo(w(a)));
    }
    return l;
  }

  void _open(List<Map<String, dynamic>> list, int i) {
    HapticFeedback.selectionClick();
    Navigator.of(context).push(MaterialPageRoute(builder: (_) => DesignPage(design: list[i], all: photos, category: name)));
  }

  Widget _chip(String label, String key) {
    final on = chip == key;
    return Padding(
      padding: const EdgeInsets.only(right: 8),
      child: GestureDetector(
        onTap: () {
          HapticFeedback.selectionClick();
          setState(() => chip = key);
        },
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 10),
          decoration: BoxDecoration(
            color: on ? C.navy : const Color(0xFFFFFBF2),
            borderRadius: BorderRadius.circular(999),
            border: Border.all(color: on ? C.gold : const Color(0xFFE6CF94), width: 1.6),
            boxShadow: on ? const [BoxShadow(color: Color(0x336E1423), blurRadius: 8, offset: Offset(0, 3))] : const [],
          ),
          child: Text(label, style: serif(17, color: on ? Colors.white : C.ink, weight: FontWeight.w700)),
        ),
      ),
    );
  }

  Widget _header(double top) {
    final cover = _sv(widget.cat['image_url']);
    final anyHuid = photos.any((p) => p['hallmark'] == true);
    return ClipRRect(
      borderRadius: const BorderRadius.vertical(bottom: Radius.circular(28)),
      child: SizedBox(
        height: 236 + top,
        child: Stack(fit: StackFit.expand, children: [
          if (cover.startsWith('http'))
            NetImage(cover)
          else
            Container(color: C.navy),
          const DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(begin: Alignment.centerLeft, end: Alignment.centerRight, stops: [0, .45, 1], colors: [Color(0x332A0610), Color(0x262A0610), Color(0xD92A0610)]),
            ),
          ),
          Positioned(
            top: top + 8,
            left: 12,
            child: _roundBtn(Icons.arrow_back_rounded, 'பின் செல்', () => Navigator.of(context).maybePop()),
          ),
          // 2026-12-21 redesign (design image 12-designs): name, lotus and count on the right
          Positioned(
            right: 18,
            bottom: 26,
            child: Column(crossAxisAlignment: CrossAxisAlignment.center, children: [
              HeavyText(name, weight: .02, style: serif(40, color: Colors.white, height: 1.2).copyWith(shadows: const [Shadow(color: Color(0x99000000), blurRadius: 10)])),
              const LotusDivider(width: 50, size: 20),
              Text(loading ? ' ' : '${photos.length} டிசைன்கள்', style: serif(22, color: C.goldSoft, weight: FontWeight.w700).copyWith(shadows: const [Shadow(color: Color(0x99000000), blurRadius: 8)])),
              if (anyHuid) ...[
                const SizedBox(height: 8),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(gradient: const LinearGradient(colors: [Color(0xFFF3D68A), C.gold]), borderRadius: BorderRadius.circular(999)),
                  child: Text('BIS HUID முத்திரையுடன்', style: sans(12, color: const Color(0xFF4C0F1A), weight: FontWeight.w700)),
                ),
              ],
            ]),
          ),
        ]),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final pad = MediaQuery.of(context).padding;
    final shown = _shown;
    final tags = _tags;
    final slivers = <Widget>[SliverToBoxAdapter(child: _header(pad.top))];
    if (loading) {
      slivers.add(SliverPadding(
        padding: const EdgeInsets.all(16),
        sliver: SliverGrid.count(crossAxisCount: 2, mainAxisSpacing: 12, crossAxisSpacing: 12, childAspectRatio: .66, children: List.generate(4, (_) => const Skeleton(height: 240, radius: 18))),
      ));
    } else if (photos.isEmpty) {
      slivers.add(SliverToBoxAdapter(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(24, 40, 24, 24),
          child: Column(children: [
            const Icon(Icons.photo_library_outlined, size: 54, color: C.goldText),
            const SizedBox(height: 14),
            Text(failed ? 'படங்களை ஏற்ற முடியல' : '$name டிசைன்கள் விரைவில்', textAlign: TextAlign.center, style: serif(20)),
            const SizedBox(height: 8),
            Text(failed ? 'இணைய இணைப்பைச் சரிபார்த்து மீண்டும் முயற்சிக்கவும்.' : 'புதிய டிசைன்கள் பற்றி எங்களிடம் கேளுங்கள்.', textAlign: TextAlign.center, style: sans(15, color: C.mute, height: 1.5)),
            const SizedBox(height: 22),
            if (failed) OutlineBtn('மீண்டும் முயற்சி', icon: Icons.refresh, onTap: _load) else PrimaryButton('எங்களிடம் கேளுங்கள்', icon: Icons.chat_outlined, onTap: _askWa),
          ]),
        ),
      ));
    } else {
      final hasNew = photos.any(_isNew);
      slivers.add(SliverToBoxAdapter(
        child: SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          padding: const EdgeInsets.fromLTRB(16, 16, 8, 4),
          child: Row(children: [
            _chip('அனைத்தும்', ''),
            if (hasNew) _chip('புதியவை', '__new'),
            for (final t in tags) _chip(t, t),
          ]),
        ),
      ));
      slivers.add(SliverToBoxAdapter(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(18, 6, 8, 2),
          child: Row(children: [
            Text.rich(TextSpan(children: [
              TextSpan(text: '${shown.length}', style: sans(13.5, color: C.ink, weight: FontWeight.w700)),
              TextSpan(text: ' டிசைன்கள்', style: sans(13.5, color: C.mute)),
            ])),
            const Spacer(),
            if (_hasWeights)
              PopupMenuButton<int>(
                initialValue: sort,
                onSelected: (v) => setState(() => sort = v),
                itemBuilder: (_) => [
                  PopupMenuItem(value: 0, child: Text('புதியவை முதலில்', style: sans(14))),
                  PopupMenuItem(value: 1, child: Text('எடை: குறைவு → அதிகம்', style: sans(14))),
                  PopupMenuItem(value: 2, child: Text('எடை: அதிகம் → குறைவு', style: sans(14))),
                ],
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                  child: Row(mainAxisSize: MainAxisSize.min, children: [
                    Text(['புதியவை முதலில்', 'எடை ↑', 'எடை ↓'][sort], style: sans(13.5, color: C.mute)),
                    const Icon(Icons.arrow_drop_down, color: C.mute),
                  ]),
                ),
              ),
          ]),
        ),
      ));
      slivers.add(SliverPadding(
        padding: EdgeInsets.fromLTRB(16, 8, 16, pad.bottom + 96),
        sliver: SliverGrid(
          gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(crossAxisCount: 2, mainAxisSpacing: 14, crossAxisSpacing: 12, childAspectRatio: .62),
          delegate: SliverChildBuilderDelegate((context, i) => _card(shown, i), childCount: shown.length),
        ),
      ));
    }
    return Scaffold(
      backgroundColor: C.ivory,
      body: RefreshIndicator(color: C.navy, onRefresh: _load, child: CustomScrollView(slivers: slivers)),
      floatingActionButton: photos.isEmpty
          ? null
          : FloatingActionButton.extended(
              backgroundColor: C.navy,
              foregroundColor: Colors.white,
              onPressed: _askWa,
              icon: const Icon(Icons.chat_outlined),
              label: Text('எங்களிடம் கேளுங்கள்', style: sans(15, color: Colors.white, weight: FontWeight.w700)),
            ),
    );
  }

  Widget _card(List<Map<String, dynamic>> list, int i) {
    final p = list[i];
    final t = _sv(p['title']);
    final spec = designSpec(p);
    final extra = designImages(p).length - 1;
    return Semantics(
      button: true,
      label: t.isNotEmpty ? t : '$name டிசைன் ${i + 1}',
      child: GestureDetector(
        onTap: () => _open(list, i),
        child: Container(
          // 2026-12-19 mockup style: warm cream card, champagne edge, photo in a rounded inner frame
          decoration: BoxDecoration(
            color: const Color(0xFFFFFBF2),
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: const Color(0xFFE6CF94), width: 1.4),
            boxShadow: const [BoxShadow(color: Color(0x143C0A14), blurRadius: 14, offset: Offset(0, 5))],
          ),
          clipBehavior: Clip.antiAlias,
          child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            Expanded(
              child: Stack(fit: StackFit.expand, children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(8, 8, 8, 0),
                  child: Container(
                    decoration: BoxDecoration(borderRadius: BorderRadius.circular(16), border: Border.all(color: C.gold, width: 1.4)),
                    child: ClipRRect(
                    borderRadius: BorderRadius.circular(15),
                    child: Hero(
                      tag: 'catp${p['id']}',
                      child: NetImage('${p['image_url']}', thumb: true),
                    ),
                  ),
                  ),
                ),
                Positioned(left: 8, top: 12, right: 46, child: Align(alignment: Alignment.centerLeft, child: FittedBox(fit: BoxFit.scaleDown, child: designBadge(_sv(p['badge']))))),
                Positioned(
                  right: 8,
                  top: 8,
                  child: SizedBox(width: 40, height: 40, child: Center(child: LikeButton(type: 'photo', id: p['id'], onDark: true, size: 26))),
                ),
                if (extra > 0)
                  Positioned(
                    right: 8,
                    bottom: 8,
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
                      decoration: BoxDecoration(color: const Color(0x99000000), borderRadius: BorderRadius.circular(999)),
                      child: Row(mainAxisSize: MainAxisSize.min, children: [
                        const Icon(Icons.photo_library_outlined, size: 12, color: Colors.white),
                        const SizedBox(width: 3),
                        Text('${extra + 1}', style: sans(11, color: Colors.white, weight: FontWeight.w700)),
                      ]),
                    ),
                  ),
              ]),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(8, 10, 8, 12),
              child: Column(children: [
                FittedBox(fit: BoxFit.scaleDown, child: HeavyText(t.isNotEmpty ? t : '$name டிசைன்', weight: .02, style: serif(19, color: C.navy, weight: FontWeight.w700, height: 1.3))),
                if (spec.isNotEmpty) Padding(padding: const EdgeInsets.only(top: 3), child: FittedBox(fit: BoxFit.scaleDown, child: Text(spec, maxLines: 1, style: serif(16, color: C.ink, weight: FontWeight.w600)))),
              ]),
            ),
          ]),
        ),
      ),
    );
  }
}

Widget _roundBtn(IconData icon, String tip, VoidCallback onTap) => Semantics(
      button: true,
      label: tip,
      child: GestureDetector(
        onTap: onTap,
        child: Container(
          width: 48,
          height: 48,
          // 2026-12-21 redesign: dark round button with a white icon, over the photo
          decoration: const BoxDecoration(color: Color(0x8C2A0610), shape: BoxShape.circle, boxShadow: [BoxShadow(color: Color(0x33000000), blurRadius: 10, offset: Offset(0, 3))]),
          child: Icon(icon, color: Colors.white, size: 26),
        ),
      ),
    );

/// One design: swipe photos (tap → full screen zoom), code, name, weight / purity / size, HUID, similar designs,
/// and two actions: book a shop visit · enquire about this design (photo goes with the message).
class DesignPage extends StatefulWidget {
  const DesignPage({super.key, required this.design, required this.all, required this.category});
  final Map<String, dynamic> design;
  final List<Map<String, dynamic>> all;
  final String category;
  @override
  State<DesignPage> createState() => _DesignPageState();
}

class _DesignPageState extends State<DesignPage> {
  @override
  void initState() {
    super.initState();
    Usage.screen('டிசைன்');
  }

  late Map<String, dynamic> d = widget.design;
  int img = 0;
  final _pc = PageController();
  final _sc = ScrollController();

  @override
  void dispose() {
    _pc.dispose();
    _sc.dispose();
    super.dispose();
  }

  void _show(Map<String, dynamic> x) {
    HapticFeedback.selectionClick();
    setState(() {
      d = x;
      img = 0;
    });
    if (_pc.hasClients) _pc.jumpToPage(0);
    _sc.animateTo(0, duration: const Duration(milliseconds: 400), curve: Curves.easeOutCubic);
  }

  void _zoom(List<String> imgs, int start) {
    final list = <Map<String, dynamic>>[for (var k = 0; k < imgs.length; k++) {'id': k == 0 ? d['id'] : '${d['id']}_$k', 'image_url': imgs[k], 'title': d['title'], 'note': '', '_type': 'photo'}];
    Navigator.of(context).push(PageRouteBuilder(
      opaque: false,
      barrierColor: Colors.black,
      pageBuilder: (_, __, ___) => PhotoViewer(photos: list, start: start, category: widget.category),
      transitionsBuilder: (_, a, __, child) => FadeTransition(opacity: a, child: child),
    ));
  }

  Widget _spec(String label, String v, IconData icon) => Expanded(
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 6),
          decoration: BoxDecoration(
            color: const Color(0xFFFFFBF2),
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: C.line2),
            boxShadow: const [BoxShadow(color: Color(0x0F3C0A14), blurRadius: 8, offset: Offset(0, 3))],
          ),
          child: Column(children: [
            Icon(icon, size: 20, color: C.goldText),
            const SizedBox(height: 3),
            Text(label, style: sans(12, color: C.mute)),
            const SizedBox(height: 1),
            FittedBox(fit: BoxFit.scaleDown, child: Text(v, maxLines: 1, style: serif(15.5, color: C.navy, weight: FontWeight.w700))),
          ]),
        ),
      );

  @override
  Widget build(BuildContext context) {
    final pad = MediaQuery.of(context).padding;
    final imgs = designImages(d);
    final title = _sv(d['title']).isNotEmpty ? _sv(d['title']) : '${widget.category} டிசைன்';
    final code = _sv(d['code']), note = _sv(d['note']), purity = _sv(d['purity']), size = _sv(d['size']);
    final w = num.tryParse(_sv(d['weight_g']));
    final weight = w == null ? '' : '${w == w.roundToDouble() ? w.toInt() : double.parse(w.toStringAsFixed(3))} கி';
    final specs = <List<Object>>[
      if (weight.isNotEmpty) ['எடை', weight, Icons.scale_outlined],
      if (purity.isNotEmpty) ['தூய்மை', purity, Icons.diamond_outlined],
      if (size.isNotEmpty) ['அளவு', size, Icons.straighten],
      if (code.isNotEmpty) ['டிசைன் எண்', code, Icons.sell_outlined],
    ].take(3).toList();
    final codeInChips = specs.any((x) => x[0] == 'டிசைன் எண்');
    final similar = widget.all.where((x) => x['id'] != d['id']).toList();
    final tag = _sv(d['tag']);
    if (tag.isNotEmpty) similar.sort((a, b) => (_sv(b['tag']) == tag ? 1 : 0) - (_sv(a['tag']) == tag ? 1 : 0));
    final imgH = MediaQuery.of(context).size.width * 1.1;
    return Scaffold(
      backgroundColor: C.ivory,
      body: Stack(children: [
        ListView(controller: _sc, padding: EdgeInsets.only(bottom: pad.bottom + 110), children: [
          SizedBox(
            height: imgH,
            child: Stack(fit: StackFit.expand, children: [
              Container(color: const Color(0xFF2A0610)),
              PageView.builder(
                controller: _pc,
                itemCount: imgs.length,
                onPageChanged: (n) => setState(() => img = n),
                itemBuilder: (_, n) => GestureDetector(
                  onTap: () => _zoom(imgs, n),
                  child: n == 0
                      ? Hero(tag: 'catp${d['id']}', child: Image.network(imgs[n], fit: BoxFit.cover, errorBuilder: (_, __, ___) => Container(color: C.ivory2)))
                      : NetImage(imgs[n]),
                ),
              ),
              if (imgs.length > 1)
                Positioned(
                  bottom: 40,
                  left: 0,
                  right: 0,
                  child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                    for (var k = 0; k < imgs.length; k++)
                      AnimatedContainer(
                        duration: const Duration(milliseconds: 200),
                        margin: const EdgeInsets.symmetric(horizontal: 3),
                        width: k == img ? 20 : 7,
                        height: 7,
                        decoration: BoxDecoration(color: k == img ? Colors.white : Colors.white54, borderRadius: BorderRadius.circular(4)),
                      ),
                  ]),
                ),
              Positioned(
                right: 14,
                top: pad.top + 16,
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(color: const Color(0x73000000), borderRadius: BorderRadius.circular(999)),
                  child: Row(mainAxisSize: MainAxisSize.min, children: [
                    const Icon(Icons.zoom_in, size: 14, color: Colors.white),
                    const SizedBox(width: 4),
                    Text('தொட்டு பெரிதாக்க', style: sans(11.5, color: Colors.white)),
                  ]),
                ),
              ),
            ]),
          ),
          Transform.translate(
            offset: const Offset(0, -24),
            child: Container(
              decoration: const BoxDecoration(color: C.ivory, borderRadius: BorderRadius.vertical(top: Radius.circular(26))),
              padding: const EdgeInsets.fromLTRB(18, 22, 18, 0),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                if ((code.isNotEmpty && !codeInChips) || _sv(d['badge']).isNotEmpty)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 4),
                    child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                      if (code.isNotEmpty && !codeInChips) Text(code, style: sans(12.5, color: C.goldText, weight: FontWeight.w700)),
                      if (code.isNotEmpty && !codeInChips) const SizedBox(width: 8),
                      designBadge(_sv(d['badge'])),
                    ]),
                  ),
                SizedBox(width: double.infinity, child: Text(title, textAlign: TextAlign.center, style: serif(25, color: C.navy, height: 1.3))),
                const SizedBox(height: 6),
                // lotus divider under the name (mockup)
                Row(children: [
                  const Spacer(),
                  Container(width: 56, height: 1.2, decoration: const BoxDecoration(gradient: LinearGradient(colors: [Color(0x00D6B56D), C.gold]))),
                  const Padding(padding: EdgeInsets.symmetric(horizontal: 8), child: Icon(Icons.spa, size: 18, color: C.gold)),
                  Container(width: 56, height: 1.2, decoration: const BoxDecoration(gradient: LinearGradient(colors: [C.gold, Color(0x00D6B56D)]))),
                  const Spacer(),
                ]),
                if (note.isNotEmpty) Padding(padding: const EdgeInsets.only(top: 8), child: Text(note, textAlign: TextAlign.center, style: sans(14.5, color: C.mute, height: 1.6))),
                if (specs.isNotEmpty) ...[
                  const SizedBox(height: 16),
                  Row(children: [
                    for (var k = 0; k < specs.length; k++) ...[
                      if (k > 0) const SizedBox(width: 8),
                      _spec(specs[k][0] as String, specs[k][1] as String, specs[k][2] as IconData),
                    ],
                  ]),
                ],
                if (d['hallmark'] == true) ...[
                  const SizedBox(height: 14),
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(color: C.paper, borderRadius: BorderRadius.circular(14), border: Border.all(color: C.goldLine)),
                    child: Row(children: [
                      Container(
                        width: 38,
                        height: 38,
                        decoration: const BoxDecoration(shape: BoxShape.circle, gradient: LinearGradient(colors: [Color(0xFFF3D68A), Color(0xFF9E7A2E)])),
                        alignment: Alignment.center,
                        child: Text('BIS', style: sans(12, color: Colors.white, weight: FontWeight.w700)),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                          Text('HUID முத்திரை உள்ளது', style: sans(14.5, weight: FontWeight.w700)),
                          Text('BIS CARE app-ல் சரிபார்க்கலாம்', style: sans(12.5, color: C.mute)),
                        ]),
                      ),
                    ]),
                  ),
                ],
                const SizedBox(height: 14),
                Row(children: [
                  const Icon(Icons.info_outline, size: 17, color: C.goldText),
                  const SizedBox(width: 6),
                  Expanded(child: Text('விலை, கிடைக்கும் அளவுகள் பற்றி எங்களிடம் கேளுங்கள்.', style: sans(13.5, color: C.mute, height: 1.5))),
                ]),
                const SizedBox(height: 10),
                Row(children: [
                  Container(
                    padding: const EdgeInsets.only(right: 14),
                    decoration: BoxDecoration(color: const Color(0xFFFFFBF2), borderRadius: BorderRadius.circular(999), border: Border.all(color: C.goldLine)),
                    child: Row(mainAxisSize: MainAxisSize.min, children: [
                      LikeButton(type: 'photo', id: d['id'], onDark: false, size: 22),
                      Text('விருப்பம்', style: sans(13.5, color: C.navy, weight: FontWeight.w600)),
                    ]),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: OutlinedButton.icon(
                      style: OutlinedButton.styleFrom(
                        minimumSize: const Size(0, 48),
                        side: const BorderSide(color: C.goldLine, width: 1.3),
                        shape: const StadiumBorder(),
                        backgroundColor: const Color(0xFFFFFBF2),
                      ),
                      onPressed: () => shareJewel(context, imageUrl: imgs.first, title: _sv(d['title']), category: widget.category),
                      icon: const Icon(Icons.share_outlined, size: 19, color: C.navy),
                      label: FittedBox(fit: BoxFit.scaleDown, child: Text('படமாக பகிர', maxLines: 1, style: sans(14, color: C.navy, weight: FontWeight.w700))),
                    ),
                  ),
                ]),
                if (similar.isNotEmpty) ...[
                  const SizedBox(height: 22),
                  const SectionTitle('இதே மாதிரி டிசைன்கள்', center: true),
                  SizedBox(
                    height: 186,
                    child: ListView.separated(
                      scrollDirection: Axis.horizontal,
                      itemCount: similar.length > 12 ? 12 : similar.length,
                      separatorBuilder: (_, __) => const SizedBox(width: 10),
                      itemBuilder: (_, k) {
                        final x = similar[k];
                        return GestureDetector(
                          onTap: () => _show(x),
                          child: SizedBox(
                            width: 120,
                            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                              Container(
                                padding: const EdgeInsets.all(4),
                                decoration: BoxDecoration(color: const Color(0xFFFFFBF2), borderRadius: BorderRadius.circular(16), border: Border.all(color: C.line2)),
                                child: ClipRRect(
                                  borderRadius: BorderRadius.circular(12),
                                  child: SizedBox(width: 112, height: 132, child: NetImage('${x['image_url']}', thumb: true)),
                                ),
                              ),
                              const SizedBox(height: 5),
                              Text(_sv(x['title']).isNotEmpty ? _sv(x['title']) : designSpec(x), maxLines: 1, overflow: TextOverflow.ellipsis, style: sans(12.5, weight: FontWeight.w600)),
                            ]),
                          ),
                        );
                      },
                    ),
                  ),
                ],
              ]),
            ),
          ),
        ]),
        Positioned(top: pad.top + 8, left: 12, child: _roundBtn(Icons.arrow_back_rounded, 'பின் செல்', () => Navigator.of(context).maybePop())),
        Positioned(
          left: 0,
          right: 0,
          bottom: 0,
          child: Container(
            padding: EdgeInsets.fromLTRB(14, 14, 14, pad.bottom + 14),
            decoration: const BoxDecoration(
              gradient: LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [Color(0xFF7E1F2E), C.navy2]),
              borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
              boxShadow: [BoxShadow(color: Color(0x334A0D18), blurRadius: 16, offset: Offset(0, -4))],
            ),
            child: Row(children: [
              Expanded(
                child: OutlinedButton.icon(
                  style: OutlinedButton.styleFrom(
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    side: const BorderSide(color: C.gold, width: 1.5),
                    shape: const StadiumBorder(),
                    foregroundColor: C.goldSoft,
                    backgroundColor: const Color(0x14FFFFFF),
                  ),
                  onPressed: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => const VisitPage())),
                  icon: const Icon(Icons.event_available, size: 19, color: C.goldSoft),
                  label: FittedBox(fit: BoxFit.scaleDown, child: Text('நேரில் பார்க்க', maxLines: 1, style: sans(14.5, color: Colors.white, weight: FontWeight.w700))),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: FilledButton.icon(
                  style: FilledButton.styleFrom(
                    backgroundColor: C.gold,
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    shape: const StadiumBorder(),
                  ),
                  onPressed: () {
                    final label = _sv(d['title']).isNotEmpty ? '"${_sv(d['title'])}"' : 'இந்த டிசைன்';
                    final c = code.isNotEmpty ? ' ($code)' : '';
                    askShop(context, message: 'வணக்கம், ${widget.category} — $label$c பற்றி விவரம் வேண்டும்.', imageUrl: imgs.first);
                  },
                  icon: const Icon(Icons.chat_outlined, size: 19, color: C.navy2),
                  label: FittedBox(fit: BoxFit.scaleDown, child: Text('கடையிடம் கேள்', maxLines: 1, style: sans(14.5, color: C.navy2, weight: FontWeight.w700))),
                ),
              ),
            ]),
          ),
        ),
      ]),
    );
  }
}

/// Full-screen swipe + pinch zoom, with "இந்த நகை பற்றி கேள்" (WhatsApp, includes the photo link).
class PhotoViewer extends StatefulWidget {
  const PhotoViewer({super.key, required this.photos, required this.start, required this.category});
  final List<Map<String, dynamic>> photos;
  final int start;
  final String category;
  @override
  State<PhotoViewer> createState() => _PhotoViewerState();
}

class _PhotoViewerState extends State<PhotoViewer> {
  late int i = widget.start;
  late final PageController _pc = PageController(initialPage: widget.start);
  final _burst = ValueNotifier(0);

  @override
  void dispose() {
    _pc.dispose();
    _burst.dispose();
    super.dispose();
  }

  String _type(Map<String, dynamic> p) => '${p['_type'] ?? 'photo'}';

  void _doubleTapLike(Map<String, dynamic> p) {
    _burst.value++;
    if (!Likes.has(_type(p), p['id'])) Likes.toggle(context, _type(p), p['id']);
  }

  String _s(dynamic v) {
    final t = '${v ?? ''}';
    return t == 'null' ? '' : t;
  }

  @override
  Widget build(BuildContext context) {
    final p = widget.photos[i];
    final title = _s(p['title']), note = _s(p['note']);
    final pad = MediaQuery.of(context).padding;
    return Scaffold(
      backgroundColor: Colors.black,
      body: Stack(children: [
        PageView.builder(
          controller: _pc,
          itemCount: widget.photos.length,
          onPageChanged: (n) => setState(() => i = n),
          itemBuilder: (_, n) {
            final x = widget.photos[n];
            return GestureDetector(
              onDoubleTap: () => _doubleTapLike(x),
              child: InteractiveViewer(
              minScale: 1,
              maxScale: 5,
              child: Center(
                child: Hero(
                  tag: 'catp${x['id']}',
                  child: Image.network('${x['image_url']}', fit: BoxFit.contain,
                      loadingBuilder: (c, w, e) => e == null ? w : const Center(child: CircularProgressIndicator(color: C.gold)),
                      errorBuilder: (_, __, ___) => const Icon(Icons.image_not_supported_outlined, color: Colors.white54, size: 48)),
                ),
              ),
            ));
          },
        ),
        HeartBurst(trigger: _burst),
        Positioned(
          top: pad.top + 6,
          left: 6,
          right: 12,
          child: Row(children: [
            IconButton(
              tooltip: 'மூடு',
              onPressed: () => Navigator.of(context).pop(),
              icon: const Icon(Icons.close, color: Colors.white, size: 28),
            ),
            const Spacer(),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
              decoration: BoxDecoration(color: const Color(0x66000000), borderRadius: BorderRadius.circular(20)),
              child: Text('${i + 1} / ${widget.photos.length}', style: sans(14, color: Colors.white, weight: FontWeight.w600)),
            ),
          ]),
        ),
        Positioned(
          left: 0,
          right: 0,
          bottom: 0,
          child: Container(
            padding: EdgeInsets.fromLTRB(18, 40, 18, pad.bottom + 16),
            decoration: const BoxDecoration(
              gradient: LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [Color(0x00000000), Color(0xDD000000)]),
            ),
            child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              Row(crossAxisAlignment: CrossAxisAlignment.center, children: [
                Expanded(
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    if (title.isNotEmpty) Text(title, style: serif(21, color: Colors.white)),
                    if (note.isNotEmpty) Padding(padding: const EdgeInsets.only(top: 4), child: Text(note, style: sans(15, color: Colors.white70, height: 1.4))),
                  ]),
                ),
                LikeButton(type: _type(p), id: p['id']),
                IconButton(
                  tooltip: 'பகிர',
                  onPressed: () => shareJewel(context, imageUrl: '${p['image_url']}', title: title, category: widget.category),
                  icon: const Icon(Icons.share_outlined, color: Colors.white, size: 26),
                ),
              ]),
              const SizedBox(height: 12),
              PrimaryButton('இந்த நகை பற்றி விசாரிக்க', gold: true, icon: Icons.chat_outlined, onTap: () {
                final label = title.isNotEmpty ? '"$title"' : 'இந்த டிசைன்';
                final cat = widget.category.isNotEmpty ? '${widget.category} — ' : '';
                askShop(context, message: 'வணக்கம், $cat$label பற்றி விவரம் வேண்டும் (எடை / விலை).', imageUrl: '${p['image_url']}');
              }),
            ]),
          ),
        ),
      ]),
    );
  }
}
