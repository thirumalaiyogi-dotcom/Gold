import 'dart:async';
import 'package:flutter/material.dart';
import 'api.dart';
import 'ui.dart';

/// Auto-sliding photo strip used for the home banners and the shop photos.
/// Images come only from the staff panel; nothing shows when staff hasn't added any.
class AutoSlides extends StatefulWidget {
  const AutoSlides({super.key, required this.load, this.aspect = 1080 / 500, this.radius = 20, this.label = 'படம்', this.every = const Duration(seconds: 4), this.gap = 0});
  final Future<List<String>> Function() load;
  final double aspect;
  final double radius;
  final String label;
  final Duration every;
  final double gap; // space below, only when there are photos
  @override
  State<AutoSlides> createState() => _AutoSlidesState();
}

class _AutoSlidesState extends State<AutoSlides> {
  final _pc = PageController();
  List<String> _imgs = const [];
  Timer? _t;
  int _i = 0;
  DateTime _touched = DateTime(2000);

  @override
  void initState() {
    super.initState();
    widget.load().then((l) {
      if (!mounted) return;
      setState(() => _imgs = l);
      _start();
    }).catchError((_) {});
  }

  void _start() {
    _t?.cancel();
    if (_imgs.length < 2) return;
    _t = Timer.periodic(widget.every, (_) {
      // pause for 6 s after the customer touches it
      if (!mounted || !_pc.hasClients || DateTime.now().difference(_touched).inSeconds < 6) return;
      _pc.animateToPage((_i + 1) % _imgs.length, duration: const Duration(milliseconds: 650), curve: Curves.easeInOutCubic);
    });
  }

  @override
  void dispose() {
    _t?.cancel();
    _pc.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (_imgs.isEmpty) return const SizedBox.shrink();
    return Padding(padding: EdgeInsets.only(bottom: widget.gap), child: Column(children: [
      Listener(
        onPointerDown: (_) => _touched = DateTime.now(),
        child: AspectRatio(
          aspectRatio: widget.aspect,
          child: Container(
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(widget.radius),
              boxShadow: const [BoxShadow(color: Color(0x1F4A0D18), blurRadius: 18, offset: Offset(0, 8))],
            ),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(widget.radius),
              child: PageView.builder(
                controller: _pc,
                itemCount: _imgs.length,
                onPageChanged: (i) => setState(() => _i = i),
                itemBuilder: (_, i) => Semantics(
                  label: '${widget.label} ${i + 1} / ${_imgs.length}',
                  image: true,
                  child: Image.network(
                    _imgs[i],
                    fit: BoxFit.cover,
                    loadingBuilder: (_, c, p) => p == null ? c : const ColoredBox(color: C.ivory2),
                    errorBuilder: (_, __, ___) => const ColoredBox(color: C.ivory2),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
      if (_imgs.length > 1) ...[
        const SizedBox(height: 10),
        Row(mainAxisAlignment: MainAxisAlignment.center, children: [
          for (var k = 0; k < _imgs.length; k++)
            AnimatedContainer(
              duration: const Duration(milliseconds: 260),
              margin: const EdgeInsets.symmetric(horizontal: 3),
              width: k == _i ? 20 : 7,
              height: 7,
              decoration: BoxDecoration(color: k == _i ? C.navy : C.goldLine.withValues(alpha: .6), borderRadius: BorderRadius.circular(9)),
            ),
        ]),
      ],
    ]));
  }
}

/// Home banners from the staff panel (5 max).
class HomeBanners extends StatelessWidget {
  const HomeBanners({super.key});
  @override
  Widget build(BuildContext context) => const AutoSlides(load: Api.banners, label: 'விளம்பரம்', gap: 28);
}

/// Shop photos from the staff panel, shown at the top of "எங்கள் கடை".
class ShopPhotos extends StatelessWidget {
  const ShopPhotos({super.key});
  @override
  Widget build(BuildContext context) => const AutoSlides(load: Api.shopPhotos, aspect: 16 / 10, radius: 16, label: 'கடை புகைப்படம்', every: Duration(seconds: 5), gap: 12);
}
