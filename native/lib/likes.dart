import 'dart:math';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import 'package:share_plus/share_plus.dart';

import 'api.dart';
import 'gallery.dart';
import 'main.dart';
import 'share_card.dart' show shareBytes;
import 'ui.dart';

/// பிடித்தவை (likes) — stories + category photos. Kept per device (gold_likes via RPC);
/// when the customer is logged in the like also carries their name for the shop.
class Likes {
  static final ValueNotifier<Set<String>> keys = ValueNotifier(<String>{});
  static String _dev = '';
  static bool _loaded = false;

  static String key(String type, dynamic id) => '$type:$id';
  static bool has(String type, dynamic id) => keys.value.contains(key(type, id));

  static Future<String> device() async {
    if (_dev.isNotEmpty) return _dev;
    try {
      final sp = await SharedPreferences.getInstance();
      var d = sp.getString('device_id') ?? '';
      if (!RegExp(r'^[A-Za-z0-9-]{16,64}$').hasMatch(d)) {
        final r = Random.secure();
        d = List.generate(32, (_) => '0123456789abcdef'[r.nextInt(16)]).join();
        await sp.setString('device_id', d);
      }
      _dev = d;
    } catch (_) {}
    return _dev;
  }

  /// Liked items with picture + title (for "என் பிடித்தவை"). Also refreshes [keys].
  static Future<List<Map<String, dynamic>>> mine() async {
    final d = await Api.rpc('gold_likes_mine', {'p_device': await device()});
    final list = (d is List ? d : const []).map((e) => Map<String, dynamic>.from(e)).toList();
    keys.value = {for (final m in list) key('${m['type']}', m['id'])};
    _loaded = true;
    return list;
  }

  static Future<void> load() async {
    if (_loaded) return;
    try {
      await mine();
    } catch (_) {}
  }

  /// Optimistic toggle; rolls back if the server refuses.
  static Future<void> toggle(BuildContext context, String type, dynamic id) async {
    final k = key(type, id);
    final was = keys.value.contains(k);
    HapticFeedback.lightImpact();
    keys.value = was ? ({...keys.value}..remove(k)) : {...keys.value, k};
    try {
      final d = await Api.rpc('gold_like_toggle', {
        'p_type': type,
        'p_id': id is int ? id : int.tryParse('$id') ?? 0,
        'p_device': await device(),
        'p_mobile': app.loggedIn ? app.mobile : null,
        'p_pin': app.loggedIn ? app.pin : null,
      });
      if (d is! Map || d['ok'] != true) throw 'x';
      final liked = d['liked'] == true;
      keys.value = liked ? {...keys.value, k} : ({...keys.value}..remove(k));
      if (liked && context.mounted) showNote(context, 'விருப்பப் பட்டியலில் சேர்க்கப்பட்டது', light: true, icon: Icons.favorite);
    } catch (_) {
      keys.value = was ? {...keys.value, k} : ({...keys.value}..remove(k));
      if (context.mounted) {
        showNote(context, 'இணைப்பு இல்லை, மீண்டும் முயற்சிக்கவும்', ok: false);
      }
    }
  }
}

/// Heart button that follows [Likes.keys].
class LikeButton extends StatelessWidget {
  const LikeButton({super.key, required this.type, required this.id, this.onDark = true, this.size = 28});
  final String type;
  final dynamic id;
  final bool onDark;
  final double size;
  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<Set<String>>(
      valueListenable: Likes.keys,
      builder: (context, _, __) {
        final on = Likes.has(type, id);
        return IconButton(
          tooltip: on ? 'விருப்பப் பட்டியலிலிருந்து நீக்க' : 'விருப்பப் பட்டியலில் சேர்க்க',
          onPressed: () => Likes.toggle(context, type, id),
          icon: AnimatedSwitcher(
            duration: const Duration(milliseconds: 220),
            transitionBuilder: (c, a) => ScaleTransition(scale: a, child: c),
            child: Icon(
              on ? Icons.favorite : Icons.favorite_border,
              key: ValueKey(on),
              size: size,
              color: on ? const Color(0xFFE0245E) : (onDark ? Colors.white : C.navy),
            ),
          ),
        );
      },
    );
  }
}

/// Big heart that pops in the middle on double-tap.
class HeartBurst extends StatefulWidget {
  const HeartBurst({super.key, required this.trigger});
  final ValueNotifier<int> trigger;
  @override
  State<HeartBurst> createState() => _HeartBurstState();
}

class _HeartBurstState extends State<HeartBurst> with SingleTickerProviderStateMixin {
  late final AnimationController _a = AnimationController(vsync: this, duration: const Duration(milliseconds: 750));
  @override
  void initState() {
    super.initState();
    widget.trigger.addListener(_go);
  }

  void _go() => _a.forward(from: 0);

  @override
  void dispose() {
    widget.trigger.removeListener(_go);
    _a.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return IgnorePointer(
      child: AnimatedBuilder(
        animation: _a,
        builder: (_, __) {
          if (_a.value == 0 || _a.value == 1) return const SizedBox.shrink();
          final t = _a.value;
          final scale = t < .3 ? Curves.easeOutBack.transform(t / .3) : 1.0;
          final op = t < .7 ? 1.0 : 1 - (t - .7) / .3;
          return Center(
            child: Opacity(
              opacity: op.clamp(0, 1),
              child: Transform.scale(
                scale: scale,
                child: const Icon(Icons.favorite, size: 110, color: Color(0xEEFFFFFF), shadows: [Shadow(color: Color(0x66000000), blurRadius: 24)]),
              ),
            ),
          );
        },
      ),
    );
  }
}

/// One link for every share: today it opens the website (install as app);
/// once the app is on Play Store, the same link sends Android phones there. Carries the referral code.
String appLink() {
  final code = app.loggedIn ? Demo.member.trim() : '';
  return '${Api.site}/app${code.isNotEmpty ? '?ref=${Uri.encodeQueryComponent(code)}' : ''}';
}

ui.Image? _logo;
Future<ui.Image?> _loadLogo() async {
  if (_logo != null) return _logo;
  try {
    final b = await rootBundle.load('assets/logo.png');
    final c = await ui.instantiateImageCodec(b.buffer.asUint8List(), targetWidth: 360);
    _logo = (await c.getNextFrame()).image;
  } catch (_) {}
  return _logo;
}

/// Shares the jewel photo itself with a small shop watermark + caption + app link.
Future<void> shareJewel(BuildContext context, {required String imageUrl, String title = '', String category = ''}) async {
  final name = [title, category].where((e) => e.isNotEmpty && e != 'null').toSet().join(' · ');
  final text = '${name.isNotEmpty ? '$name — ' : ''}சுப்புலட்சுமி தங்க மாளிகை, புளியங்குடி\n'
      'மேலும் டிசைன்கள், இன்றைய தங்க விலை App-ல்: ${appLink()}';
  final messenger = ScaffoldMessenger.of(context);
  messenger.showSnackBar(const SnackBar(content: Text('பகிரத் தயாராகிறது…'), duration: Duration(seconds: 2)));
  try {
    final r = await http.get(Uri.parse(imageUrl)).timeout(const Duration(seconds: 25));
    if (r.statusCode != 200) throw 'img';
    final codec = await ui.instantiateImageCodec(r.bodyBytes, targetWidth: 1280);
    final src = (await codec.getNextFrame()).image;
    final w = src.width.toDouble(), h = src.height.toDouble();
    final band = (w * .11).clamp(64.0, 150.0);
    final rec = ui.PictureRecorder();
    final cv = Canvas(rec);
    cv.drawImage(src, Offset.zero, Paint());
    // watermark band at the bottom
    final rect = Rect.fromLTWH(0, h - band, w, band);
    cv.drawRect(rect, Paint()..shader = ui.Gradient.linear(rect.topCenter, rect.bottomCenter, [const Color(0x00000000), const Color(0xB3000000)]));
    final logo = await _loadLogo();
    var x = band * .28;
    if (logo != null) {
      final lh = band * .62, lw = lh * logo.width / logo.height;
      cv.drawImageRect(logo, Rect.fromLTWH(0, 0, logo.width.toDouble(), logo.height.toDouble()), Rect.fromLTWH(x, h - band + (band - lh) / 2, lw, lh), Paint()..filterQuality = FilterQuality.high);
      x += lw + band * .2;
    }
    final tp = TextPainter(
      text: TextSpan(children: [
        TextSpan(text: 'சுப்புலட்சுமி தங்க மாளிகை\n', style: sans(band * .22, color: Colors.white, weight: FontWeight.w700)),
        TextSpan(text: 'புளியங்குடி · 97919 18344', style: sans(band * .17, color: const Color(0xFFF1E3BF))),
      ]),
      textDirection: TextDirection.ltr,
      maxLines: 2,
    )..layout(maxWidth: w - x - band * .2);
    tp.paint(cv, Offset(x, h - band + (band - tp.height) / 2));
    final out = await rec.endRecording().toImage(src.width, src.height);
    final png = await out.toByteData(format: ui.ImageByteFormat.png);
    if (png == null) throw 'png';
    await shareBytes(png.buffer.asUint8List(), 'subbulakshmi-design.png', 'image/png', text: text);
  } catch (_) {
    if (context.mounted) await SharePlus.instance.share(ShareParams(text: '$text\n$imageUrl'));
  }
}

/// "என் பிடித்தவை" — everything this phone has hearted.
class FavoritesPage extends StatefulWidget {
  const FavoritesPage({super.key});
  @override
  State<FavoritesPage> createState() => _FavoritesPageState();
}

class _FavoritesPageState extends State<FavoritesPage> {
  List<Map<String, dynamic>> items = [];
  bool loading = true, failed = false;

  @override
  void initState() {
    super.initState();
    _load();
    Likes.keys.addListener(_sync);
  }

  @override
  void dispose() {
    Likes.keys.removeListener(_sync);
    super.dispose();
  }

  // un-hearting inside the viewer removes it here too
  void _sync() {
    if (!mounted) return;
    setState(() => items = items.where((m) => Likes.has('${m['type']}', m['id'])).toList());
  }

  Future<void> _load() async {
    setState(() {
      loading = true;
      failed = false;
    });
    try {
      final l = await Likes.mine();
      if (mounted) setState(() => items = l);
    } catch (_) {
      if (mounted) setState(() => failed = true);
    }
    if (mounted) setState(() => loading = false);
  }

  @override
  Widget build(BuildContext context) {
    Widget body;
    if (loading) {
      body = const Center(child: CircularProgressIndicator(color: C.navy));
    } else if (items.isEmpty) {
      // 2026-12-21 redesign (design 21): Kavya with a gold necklace, a calm line and one button
      body = ListView(padding: const EdgeInsets.fromLTRB(24, 24, 24, 24), children: [
        if (!failed)
          Center(
            child: SizedBox(
              height: 230,
              child: Stack(alignment: Alignment.center, children: [
                Container(width: 210, height: 210, decoration: const BoxDecoration(shape: BoxShape.circle, gradient: RadialGradient(colors: [Color(0xFFFBEBC0), Color(0x00FBF5E8)]))),
                ClipRect(child: SizedBox(width: 190, height: 230, child: FittedBox(fit: BoxFit.fitWidth, alignment: Alignment.topCenter, child: Image.asset('assets/cast/kavya.webp', filterQuality: FilterQuality.medium)))),
                Positioned(right: 18, top: 40, child: Container(width: 46, height: 46, decoration: BoxDecoration(color: const Color(0xFFFFFBF2), shape: BoxShape.circle, border: Border.all(color: C.gold, width: 1.4)), child: const Icon(Icons.favorite_border, color: C.navy, size: 26))),
              ]),
            ),
          )
        else
          const Icon(Icons.wifi_off_rounded, size: 64, color: C.navy),
        const SizedBox(height: 14),
        Center(child: FittedBox(fit: BoxFit.scaleDown, child: HeavyText(failed ? 'விருப்பப் பட்டியலைப் பெற இயலவில்லை' : 'இன்னும் எதுவும் விரும்பவில்லை', style: serif(24, color: C.navy, weight: FontWeight.w700)))),
        LotusDivider(width: MediaQuery.of(context).size.width * .3, size: 22),
        const SizedBox(height: 6),
        // the ♡ glyph is missing from the Tamil web font → a real heart icon inside the sentence
        Text.rich(
          failed
              ? const TextSpan(text: 'இணைய இணைப்பைச் சரிபார்த்து மீண்டும் முயற்சிக்கவும்.')
              : const TextSpan(children: [
                  TextSpan(text: 'பிடித்த டிசைனில் '),
                  WidgetSpan(alignment: PlaceholderAlignment.middle, child: Icon(Icons.favorite_border, size: 20, color: C.navy)),
                  TextSpan(text: ' தொட்டால் இங்கே சேரும்'),
                ]),
          textAlign: TextAlign.center,
          style: sans(17, color: C.ink, height: 1.5),
        ),
        const SizedBox(height: 22),
        if (failed) OutlineBtn('மீண்டும் முயற்சி', icon: Icons.refresh, onTap: _load) else PrimaryButton('டிசைன்களைப் பார்க்க', onTap: () => Navigator.of(context).popUntil((r) => r.isFirst)),
      ]);
    } else {
      final photos = [
        for (final m in items) {'id': m['id'], 'image_url': m['image'], 'title': m['title'], 'note': m['cat'], '_type': m['type']}
      ];
      body = RefreshIndicator(
        color: C.navy,
        onRefresh: _load,
        child: GridView.builder(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
          gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(crossAxisCount: 2, mainAxisSpacing: 14, crossAxisSpacing: 12, childAspectRatio: .72),
          itemCount: photos.length,
          itemBuilder: (context, i) {
            final p = photos[i];
            final t = '${p['title'] ?? ''}';
            return GestureDetector(
              onTap: () => Navigator.of(context).push(PageRouteBuilder(
                opaque: false,
                barrierColor: Colors.black,
                pageBuilder: (_, __, ___) => PhotoViewer(photos: photos, start: i, category: ''),
                transitionsBuilder: (_, a, __, child) => FadeTransition(opacity: a, child: child),
              )),
              // 2026-12-21 redesign (design image 18-favourites): gold-rimmed card, photo in a gold frame,
              // filled heart top-right, share bottom-right, big serif name
              child: Container(
                decoration: BoxDecoration(
                  color: const Color(0xFFFFFBF2),
                  borderRadius: BorderRadius.circular(22),
                  border: Border.all(color: const Color(0xFFE6CF94), width: 1.4),
                  boxShadow: const [BoxShadow(color: Color(0x12000000), blurRadius: 10, offset: Offset(0, 4))],
                ),
                clipBehavior: Clip.antiAlias,
                child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                  Expanded(
                    child: Stack(fit: StackFit.expand, children: [
                      Padding(
                        padding: const EdgeInsets.fromLTRB(8, 8, 8, 0),
                        child: Container(
                          decoration: BoxDecoration(borderRadius: BorderRadius.circular(16), border: Border.all(color: C.gold, width: 1.4)),
                          child: ClipRRect(borderRadius: BorderRadius.circular(15), child: NetImage('${p['image_url']}', thumb: true)),
                        ),
                      ),
                      Positioned(
                        right: 4,
                        top: 4,
                        child: Container(
                          width: 44,
                          height: 44,
                          decoration: const BoxDecoration(color: Color(0xFFFFFBF2), shape: BoxShape.circle),
                          child: Center(child: LikeButton(type: '${p['_type']}', id: p['id'], size: 26)),
                        ),
                      ),
                      Positioned(
                        right: 4,
                        bottom: -2,
                        child: Material(
                          color: const Color(0xFFFFFBF2),
                          shape: const CircleBorder(),
                          child: InkWell(
                            customBorder: const CircleBorder(),
                            onTap: () => shareJewel(context, imageUrl: '${p['image_url']}', title: t == 'null' ? '' : t, category: '${p['note'] ?? ''}'),
                            child: const SizedBox(width: 42, height: 42, child: Icon(Icons.share, size: 22, color: C.navy)),
                          ),
                        ),
                      ),
                    ]),
                  ),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(8, 10, 8, 12),
                    child: FittedBox(fit: BoxFit.scaleDown, child: HeavyText(t.isNotEmpty && t != 'null' ? t : 'டிசைன்', weight: .02, style: serif(19, color: C.navy, weight: FontWeight.w700))),
                  ),
                ]),
              ),
            );
          },
        ),
      );
    }
    return Scaffold(
      backgroundColor: C.ivory,
      appBar: stmBar('விருப்பப் பட்டியல்'),
      body: body,
    );
  }
}

/// Opens "என் பிடித்தவை".
void openFavorites(BuildContext context) =>
    Navigator.of(context).push(MaterialPageRoute(builder: (_) => const FavoritesPage()));
