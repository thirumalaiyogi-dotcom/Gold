import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/cupertino.dart' show CupertinoPageTransitionsBuilder;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';

/// 2026-12-26 "Gen-Z Bold Royal" tokens (design: STM-genz-screens, 21 screens).
/// Page = warm gold, cards = ivory, every card / button has a 2.5 px dark outline and a hard (no blur) shadow.
/// Old names are kept so every screen picks the new look up; `navy` is the brand maroon.
class C {
  static const navy = Color(0xFF6E1423); // maroon
  static const navy2 = Color(0xFF4A0C17);
  static const page = Color(0xFFD4A64A); // page background (gold)
  static const ivory = Color(0xFFFFF8EC); // cards
  static const navy3 = Color(0xFF801F32);
  static const paper = Color(0xFFFFF8EC);
  static const edge = Color(0xFF2B0509); // outlines + hard shadows
  static const pink = Color(0xFFFF3D7F);
  static const lemon = Color(0xFFFFE45C);
  static const mint = Color(0xFF3DDC97);
  static const ink = Color(0xFF4A1A22);
  static const mute = Color(0xFF5C3A3F);
  static const gold = Color(0xFFD4A64A);
  static const goldText = Color(0xFF7A5512);
  static const goldLine = Color(0xFF2B0509);
  static const goldSoft = Color(0xFFFFE45C);
  static const line = Color(0xFFE9D9B8);
  static const line2 = Color(0xFF2B0509);
  static const ivory2 = Color(0xFFF7EBD2);
  static const formBg = Color(0xFFFFF8EC);
  static const head = Color(0xFF6E1423);
  static const red = Color(0xFFC63C45);
  static const green = Color(0xFF1E8A5A);
  static const navyMute = Color(0xFFEAD9B8);
  static const cardLine = Color(0xFF2B0509);
}

/// The one shape used everywhere: ivory (or [color]) fill, 2.5 px dark outline, hard shadow.
BoxDecoration gzBox({Color color = C.ivory, double radius = 24, double shadow = 6, Color shadowColor = C.navy, BorderRadius? borderRadius, double outline = 2.5}) => BoxDecoration(
      color: color,
      borderRadius: borderRadius ?? BorderRadius.circular(radius),
      border: Border.all(color: C.edge, width: outline),
      boxShadow: shadow <= 0 ? null : [BoxShadow(color: shadowColor, offset: Offset(shadow, shadow))],
    );

const kFont = 'BalooThambi2';
List<String>? _fallback;
List<String> _fb() => _fallback ??= [GoogleFonts.notoSansTamil().fontFamily ?? 'Noto Sans Tamil'];

/// Headings (was Noto Serif Tamil) → Baloo Thambi 2.
TextStyle serif(double size, {Color color = C.navy, FontWeight weight = FontWeight.w700, double? height}) =>
    TextStyle(fontFamily: kFont, fontFamilyFallback: _fb(), fontSize: size, color: color, fontWeight: weight.index < FontWeight.w600.index ? FontWeight.w700 : weight, height: height);

/// Body text → Baloo Thambi 2 (it reads best at 600+).
TextStyle sans(double size, {Color color = C.ink, FontWeight weight = FontWeight.w600, double? height}) =>
    TextStyle(fontFamily: kFont, fontFamilyFallback: _fb(), fontSize: color == C.mute && size < 12.5 ? 12.5 : size, color: color, fontWeight: weight.index < FontWeight.w600.index ? FontWeight.w600 : weight, height: height);

String rupees(num v, {int decimals = 0}) {
  final s = v.toStringAsFixed(decimals);
  final parts = s.split('.');
  var n = parts[0];
  var out = '';
  if (n.length > 3) {
    out = ',${n.substring(n.length - 3)}';
    n = n.substring(0, n.length - 3);
    while (n.length > 2) {
      out = ',${n.substring(n.length - 2)}$out';
      n = n.substring(0, n.length - 2);
    }
    out = '$n$out';
  } else {
    out = n;
  }
  return '₹$out${parts.length > 1 ? '.${parts[1]}' : ''}';
}

void tapFeel() => HapticFeedback.lightImpact();

/// White card with a thin border (Style 4 card).
class LuxCard extends StatelessWidget {
  const LuxCard({super.key, required this.child, this.padding = const EdgeInsets.all(16), this.topGold = false, this.inner = false});
  final Widget child;
  final EdgeInsets padding;
  final bool topGold;
  final bool inner;
  @override
  Widget build(BuildContext context) {
    final card = Container(
      decoration: gzBox(), // 2026-12-26 Gen-Z card
      clipBehavior: Clip.antiAlias,
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        if (topGold) Container(height: 3, color: C.gold),
        Padding(padding: padding, child: child),
      ]),
    );
    return card;
  }

  // ignore: unused_element
  Widget _oldInner(Widget card) {
    return Stack(children: [
      card,
      Positioned.fill(
        child: IgnorePointer(
          child: Container(
            margin: const EdgeInsets.all(7),
            decoration: BoxDecoration(borderRadius: BorderRadius.circular(13), border: Border.all(color: const Color(0xFFEFE5CB))),
          ),
        ),
      ),
    ]);
  }
}

/// Circle with a thin gold ring around a navy line icon.
class RingIcon extends StatelessWidget {
  const RingIcon(this.icon, {super.key, this.size = 56, this.color = C.navy, this.ring = C.goldLine, this.bg = C.paper});
  final IconData icon;
  final double size;
  final Color color, ring, bg;
  @override
  Widget build(BuildContext context) => Container(
        width: size,
        height: size,
        decoration: BoxDecoration(shape: BoxShape.circle, color: bg, border: Border.all(color: ring)),
        child: Icon(icon, size: size * .42, color: color),
      );
}

/// Button design system (2026-11-09):
/// primary  = maroon #6E1423, white text
/// gold     = champagne #D6B56D, dark burgundy text
/// outline  = white, maroon text, #E8D9B9 border
/// disabled = #EAE4DA, muted text. One height (52), one radius (14).
const kBtnRadius = 24.0; // 2026-12-26 Gen-Z: chunky rounded
const kBtnHeight = 64.0; // 2026-12-26 Gen-Z: big main buttons
const kDisabledBg = Color(0xFFEAE4DA);
const kDisabledFg = Color(0xFF9A8F86);


/// Button label that fits any phone without cutting a Tamil word in half:
/// fits → one line; a little too wide → shrink up to 15 %; much too wide → wrap between words
/// (a single word that still does not fit is shrunk on its own line).
Widget btnLabel(String label) => _BtnLabel(label);

class _BtnLabel extends StatelessWidget {
  const _BtnLabel(this.label);
  final String label;
  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(builder: (context, k) {
      final style = DefaultTextStyle.of(context).style;
      final scaler = MediaQuery.textScalerOf(context);
      double w(String t) => (TextPainter(text: TextSpan(text: t, style: style), textDirection: TextDirection.ltr, textScaler: scaler, maxLines: 1)..layout()).width;
      final max = k.maxWidth;
      if (!max.isFinite) return Text(label, maxLines: 1);
      final full = w(label);
      if (full <= max) return Text(label, maxLines: 1, textAlign: TextAlign.center);
      final words = label.trim().split(RegExp(r'\s+'));
      if (full * .85 <= max || words.length == 1) {
        return FittedBox(fit: BoxFit.scaleDown, child: Text(label, maxLines: 1, textAlign: TextAlign.center));
      }
      return Column(mainAxisSize: MainAxisSize.min, children: [
        for (final line in _lines(words, max, w))
          FittedBox(fit: BoxFit.scaleDown, child: Text(line, maxLines: 1, textAlign: TextAlign.center)),
      ]);
    });
  }

  static List<String> _lines(List<String> words, double max, double Function(String) w) {
    final out = <String>[];
    var cur = '';
    for (final x in words) {
      final t = cur.isEmpty ? x : '$cur $x';
      if (cur.isNotEmpty && w(t) > max) {
        out.add(cur);
        cur = x;
      } else {
        cur = t;
      }
    }
    if (cur.isNotEmpty) out.add(cur);
    return out;
  }
}

/// Gen-Z button body: outlined, hard shadow; pressing pushes it into its shadow.
class GzPress extends StatefulWidget {
  const GzPress({super.key, required this.child, required this.onTap, this.color = C.navy, this.shadowColor = C.edge, this.shadow = 6, this.radius = kBtnRadius, this.height = kBtnHeight, this.padding = const EdgeInsets.symmetric(horizontal: 14), this.semantics});
  final Widget child;
  final VoidCallback? onTap;
  final Color color, shadowColor;
  final double shadow, radius;
  final double? height;
  final EdgeInsets padding;
  final String? semantics;
  @override
  State<GzPress> createState() => _GzPressState();
}

class _GzPressState extends State<GzPress> {
  bool _down = false;
  @override
  Widget build(BuildContext context) {
    final on = widget.onTap != null;
    final d = _down ? widget.shadow * .7 : 0.0;
    return Semantics(
      button: true,
      enabled: on,
      label: widget.semantics,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTapDown: on ? (_) => setState(() => _down = true) : null,
        onTapCancel: on ? () => setState(() => _down = false) : null,
        onTapUp: on ? (_) => setState(() => _down = false) : null,
        onTap: on
            ? () {
                tapFeel();
                widget.onTap!();
              }
            : null,
        child: Padding(
          // room for the shadow so it is never clipped
          padding: EdgeInsets.only(right: widget.shadow, bottom: widget.shadow),
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 70),
            transform: Matrix4.translationValues(d, d, 0),
            height: widget.height,
            padding: widget.padding,
            alignment: Alignment.center,
            decoration: gzBox(color: on ? widget.color : kDisabledBg, radius: widget.radius, shadow: on ? widget.shadow - d : 0, shadowColor: widget.shadowColor),
            child: widget.child,
          ),
        ),
      ),
    );
  }
}

class PrimaryButton extends StatelessWidget {
  const PrimaryButton(this.label, {super.key, required this.onTap, this.gold = false, this.pink = false, this.icon, this.busy = false, this.oneLine = false});
  final String label;
  final bool oneLine;
  final VoidCallback? onTap;
  /// gold = lemon button with maroon text (design: "தவணை செலுத்த", "₹1,000 செலுத்து")
  final bool gold;
  /// pink = hot-pink button with white text (design: "இப்போதே சேருங்கள்", "அடுத்து")
  final bool pink;
  final IconData? icon;
  final bool busy;
  @override
  Widget build(BuildContext context) {
    final enabled = onTap != null && !busy;
    final bg = pink ? C.pink : (gold ? C.lemon : C.navy);
    final fg = !enabled && !busy ? kDisabledFg : (gold ? C.navy : (pink ? Colors.white : C.ivory));
    return GzPress(
      onTap: enabled ? onTap : null,
      color: busy ? bg : bg,
      shadowColor: gold ? C.navy : C.edge,
      semantics: label,
      child: busy
          ? SizedBox(width: 24, height: 24, child: CircularProgressIndicator(strokeWidth: 2.6, color: fg))
          : DefaultTextStyle(
              style: serif(22, color: fg, weight: FontWeight.w800, height: 1.2),
              child: IconTheme(
                data: IconThemeData(color: fg, size: 22),
                child: Row(mainAxisSize: MainAxisSize.min, children: [
                  if (icon != null) ...[Icon(icon), const SizedBox(width: 10)],
                  Flexible(child: oneLine ? FittedBox(fit: BoxFit.scaleDown, child: Text(label, maxLines: 1)) : btnLabel(label)),
                ]),
              ),
            ),
    );
  }
}

class OutlineBtn extends StatelessWidget {
  const OutlineBtn(this.label, {super.key, required this.onTap, this.light = false, this.icon});
  final String label;
  final VoidCallback? onTap;
  /// light = on a dark (maroon) background: maroon fill, ivory text
  final bool light;
  final IconData? icon;
  @override
  Widget build(BuildContext context) {
    final fg = onTap == null ? kDisabledFg : (light ? C.ivory : C.navy);
    return GzPress(
      onTap: onTap,
      color: light ? C.navy : C.ivory,
      shadowColor: light ? C.edge : C.navy,
      semantics: label,
      child: DefaultTextStyle(
        style: serif(20, color: fg, weight: FontWeight.w800, height: 1.2),
        child: IconTheme(
          data: IconThemeData(color: fg, size: 21),
          child: Row(mainAxisSize: MainAxisSize.min, children: [
            if (icon != null) ...[Icon(icon), const SizedBox(width: 8)],
            Flexible(child: btnLabel(label)),
          ]),
        ),
      ),
    );
  }
}

class SectionTitle extends StatelessWidget {
  const SectionTitle(this.text, {super.key, this.action, this.onAction, this.center = false, this.lotus = false});
  /// centred title only: a gold lotus between the first word and the rest ("நகை 🪷 வகைகள்")
  final bool lotus;
  final String text;
  final String? action;
  final VoidCallback? onAction;
  /// centered title under a small gold lotus divider (2026-12-19 mockup style)
  final bool center;
  // 2026-12-26 Gen-Z: every section title is a big bold maroon heading on the left (design 05-Home)
  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(bottom: 12),
        child: Row(crossAxisAlignment: CrossAxisAlignment.center, children: [
          Expanded(child: FittedBox(fit: BoxFit.scaleDown, alignment: Alignment.centerLeft, child: Text(text, maxLines: 1, style: serif(24, color: C.navy, weight: FontWeight.w800, height: 1.4)))),
          if (action != null)
            GestureDetector(
              onTap: onAction,
              child: Container(
                padding: const EdgeInsets.fromLTRB(12, 4, 12, 4),
                decoration: gzBox(radius: 16, shadow: 3),
                child: Text(action!.replaceAll(' ›', ''), style: sans(13.5, color: C.navy, weight: FontWeight.w800)),
              ),
            ),
        ]),
      );
}

/// Number keypad used for mobile number and mPIN.
class KeyPad extends StatelessWidget {
  const KeyPad({super.key, required this.onKey, this.bio = false});
  final void Function(String key) onKey;
  final bool bio; // show the fingerprint key (bottom-left)
  @override
  Widget build(BuildContext context) {
    const keys = ['1', '2', '3', '4', '5', '6', '7', '8', '9', '', '0', 'del'];
    // shorter keys on short screens so the number, message, keypad and button all fit
    final h = MediaQuery.of(context).size.height;
    // 2026-12-21 redesign: round keys like the design image (shorter on short screens)
    final ratio = h < 640 ? 1.7 : (h < 720 ? 1.4 : (h < 800 ? 1.22 : 1.1));
    return GridView.count(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      crossAxisCount: 3,
      mainAxisSpacing: 12,
      crossAxisSpacing: 22,
      childAspectRatio: ratio,
      // shadows need a little room around the keys
      padding: const EdgeInsets.all(2),
      children: [for (final k in keys) k.isEmpty ? (bio ? _PadKey('bio', onKey) : const SizedBox.shrink()) : _PadKey(k, onKey)],
    );
  }
}

/// mPIN key: white, maroon number, thin champagne border, 18px corners;
/// turns maroon with a white number while pressed.
class _PadKey extends StatefulWidget {
  const _PadKey(this.k, this.onKey);
  final String k;
  final void Function(String key) onKey;
  @override
  State<_PadKey> createState() => _PadKeyState();
}

class _PadKeyState extends State<_PadKey> {
  bool down = false;
  void _set(bool v) {
    if (down != v) setState(() => down = v);
  }

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: widget.k == 'del' ? 'அழி' : (widget.k == 'bio' ? 'கைரேகை / phone lock மூலம் உள்நுழைய' : widget.k),
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTapDown: (_) => _set(true),
        onTapCancel: () => _set(false),
        onTapUp: (_) {
          Future.delayed(const Duration(milliseconds: 90), () {
            if (mounted) _set(false);
          });
        },
        onTap: () {
          HapticFeedback.selectionClick();
          widget.onKey(widget.k);
        },
        // 2026-12-26 Gen-Z: round ivory key (lemon for delete), dark outline, hard maroon shadow; pressed = pushed in
        child: Center(
          child: AspectRatio(
            aspectRatio: 1,
            child: LayoutBuilder(builder: (context, b) {
              final sz = b.maxWidth - 6;
              final dd = down ? 4.0 : 0.0;
              final del = widget.k == 'del';
              return Stack(children: [
                AnimatedPositioned(
                  duration: const Duration(milliseconds: 70),
                  left: dd,
                  top: dd,
                  width: sz,
                  height: sz,
                  child: Container(
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: del ? C.lemon : C.ivory,
                      shape: BoxShape.circle,
                      border: Border.all(color: C.edge, width: 2.5),
                      boxShadow: [BoxShadow(color: C.navy, offset: Offset(6 - dd, 6 - dd))],
                    ),
                    child: del
                        ? const Icon(Icons.backspace_outlined, size: 28, color: C.navy)
                        : widget.k == 'bio'
                            ? const Icon(Icons.fingerprint, size: 32, color: C.navy)
                            : Text(widget.k, style: serif(sz * .42, color: C.navy, weight: FontWeight.w800, height: 1.15)),
                  ),
                ),
              ]);
            }),
          ),
        ),
      ),
    );
  }
}

/// Short horizontal shake used when an mPIN is wrong.
class Shake extends StatefulWidget {
  const Shake({super.key, required this.child, required this.trigger});
  final Widget child;
  final int trigger;
  @override
  State<Shake> createState() => _ShakeState();
}

class _ShakeState extends State<Shake> with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(vsync: this, duration: const Duration(milliseconds: 420));
  @override
  void didUpdateWidget(covariant Shake old) {
    super.didUpdateWidget(old);
    if (old.trigger != widget.trigger) _c.forward(from: 0);
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
        animation: _c,
        builder: (_, child) {
          final t = _c.value;
          final dx = (1 - t) * 10 * ((t * 8).floor().isEven ? 1 : -1) * (t == 0 ? 0 : 1);
          return Transform.translate(offset: Offset(dx, 0), child: child);
        },
        child: widget.child,
      );
}

/// Small message bar (2026-12-21 redesign, design 23): rounded 16px bar with an icon and one line.
/// ok → deep maroon with a green tick and soft-gold text; error → soft red with white text;
/// [light] → white with a gold rim (e.g. "added to favourites").
void showNote(BuildContext context, String text, {bool ok = true, bool light = false, IconData? icon}) {
  final bg = light ? Colors.white : (ok ? C.navy2 : const Color(0xFFD9534F));
  final fg = light ? C.ink : (ok ? C.goldSoft : Colors.white);
  final ic = icon ?? (ok ? Icons.check_circle : Icons.error_outline);
  final icColor = light ? C.navy : (ok ? const Color(0xFF4CAF6A) : Colors.white);
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(
      content: Row(children: [
        Icon(ic, color: icColor, size: 26),
        const SizedBox(width: 12),
        Expanded(child: Text(text, style: sans(15.5, color: fg, weight: FontWeight.w700, height: 1.35))),
      ]),
      backgroundColor: bg,
      elevation: 6,
      behavior: SnackBarBehavior.floating,
      margin: const EdgeInsets.fromLTRB(14, 0, 14, 14),
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16), side: light ? const BorderSide(color: C.gold, width: 1.4) : BorderSide.none),
    ));
}

/// "Internet இணைப்பு இல்லை" (design 22): grandmother Kamatchi with a phone, a calm line and a retry pill.
class OfflineView extends StatelessWidget {
  const OfflineView({super.key, required this.onRetry});
  final VoidCallback onRetry;
  @override
  Widget build(BuildContext context) => SafeArea(
        child: ListView(padding: const EdgeInsets.fromLTRB(24, 30, 24, 24), children: [
          SizedBox(
            height: 260,
            child: Stack(alignment: Alignment.bottomCenter, children: [
              Container(width: 240, height: 230, decoration: const BoxDecoration(shape: BoxShape.circle, gradient: RadialGradient(colors: [Color(0xFFFBEBC0), Color(0x00FBF5E8)]))),
              ClipRect(child: SizedBox(width: 180, height: 240, child: FittedBox(fit: BoxFit.fitWidth, alignment: Alignment.topCenter, child: Image.asset('assets/cast/kamatchi.webp', filterQuality: FilterQuality.medium)))),
              Positioned(
                top: 0,
                right: 40,
                child: Container(
                  width: 58,
                  height: 58,
                  decoration: BoxDecoration(color: const Color(0xFFFFFBF2), shape: BoxShape.circle, border: Border.all(color: C.gold, width: 1.4)),
                  child: const Icon(Icons.cloud_off_rounded, size: 30, color: C.navy),
                ),
              ),
            ]),
          ),
          const SizedBox(height: 16),
          Center(child: FittedBox(fit: BoxFit.scaleDown, child: HeavyText('Internet இணைப்பு இல்லை', style: serif(26, color: C.navy, weight: FontWeight.w700)))),
          LotusDivider(width: MediaQuery.of(context).size.width * .3, size: 22),
          const SizedBox(height: 4),
          Text('இணைப்பு வந்ததும் தானாக ஏற்றும்', textAlign: TextAlign.center, style: sans(17, color: C.ink, weight: FontWeight.w600)),
          const SizedBox(height: 22),
          OutlineBtn('மீண்டும் முயற்சி', icon: Icons.refresh_rounded, onTap: onRetry),
        ]),
      );
}

/// Swipe-to-pay: drag the gold coin to the right to start a payment.
/// Past 85% it locks, gives a firm haptic and calls [onDone]; otherwise it springs back.
class SwipeToPay extends StatefulWidget {
  const SwipeToPay({super.key, required this.label, required this.onDone, this.amount, this.silver = false});
  final String label;
  final bool silver;
  final String? amount;
  final VoidCallback onDone;
  @override
  State<SwipeToPay> createState() => _SwipeToPayState();
}

class _SwipeToPayState extends State<SwipeToPay> with TickerProviderStateMixin {
  static const h = 62.0, pad = 5.0;
  double x = 0;
  bool done = false;
  int _lastTick = 0;
  late final AnimationController back = AnimationController(vsync: this, duration: const Duration(milliseconds: 380));
  late final AnimationController shine = AnimationController(vsync: this, duration: const Duration(milliseconds: 2200))..repeat();
  Animation<double>? _a;

  @override
  void dispose() {
    back.dispose();
    shine.dispose();
    super.dispose();
  }

  void _reset() {
    _a = Tween(begin: x, end: 0.0).animate(CurvedAnimation(parent: back, curve: Curves.easeOutBack))
      ..addListener(() => setState(() => x = _a!.value));
    back.forward(from: 0);
  }

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(builder: (context, c) {
      final travel = (c.maxWidth - h).clamp(1.0, double.infinity);
      final p = (x / travel).clamp(0.0, 1.0);
      return Semantics(
        button: true,
        label: widget.label,
        onTap: widget.onDone, // accessibility: a plain tap still works for screen readers
        child: Container(
          height: h,
          decoration: BoxDecoration(
            color: C.navy,
            borderRadius: BorderRadius.circular(h),
            boxShadow: const [BoxShadow(color: Color(0x1F6E1423), blurRadius: 10, offset: Offset(0, 4))],
          ),
          child: Stack(alignment: Alignment.centerLeft, children: [
            // gold fill that follows the coin
            Positioned(
              left: 0,
              top: 0,
              bottom: 0,
              width: x + h,
              child: Container(
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(h),
                  gradient: LinearGradient(colors: widget.silver ? [const Color(0x40D9DDE2), const Color(0x8CD9DDE2)] : [C.gold.withValues(alpha: .25), C.gold.withValues(alpha: .55)]),
                ),
              ),
            ),
            // label with a moving shine
            Positioned.fill(
              left: h,
              right: 14,
              child: Opacity(
                opacity: (1 - p * 1.4).clamp(0.0, 1.0),
                child: AnimatedBuilder(
                  animation: shine,
                  builder: (_, child) => ShaderMask(
                    blendMode: BlendMode.srcIn,
                    shaderCallback: (r) {
                      final t = shine.value * 2 - .5;
                      return LinearGradient(
                        colors: const [C.goldSoft, Colors.white, C.goldSoft],
                        stops: [(t - .2).clamp(0.0, 1.0), t.clamp(0.0, 1.0), (t + .2).clamp(0.0, 1.0)],
                      ).createShader(r);
                    },
                    child: child,
                  ),
                  child: Center(
                    child: Column(mainAxisSize: MainAxisSize.min, children: [
                      Text(widget.label, maxLines: 1, overflow: TextOverflow.ellipsis, style: sans(15, color: Colors.white, weight: FontWeight.w700)),
                      if (widget.amount != null) Text(widget.amount!, maxLines: 1, style: sans(12, color: Colors.white, weight: FontWeight.w600)),
                    ]),
                  ),
                ),
              ),
            ),
            // the coin
            Positioned(
              left: pad + x,
              child: GestureDetector(
                onHorizontalDragUpdate: done
                    ? null
                    : (d) {
                        setState(() => x = (x + d.delta.dx).clamp(0.0, travel));
                        final tick = (x / travel * 5).floor();
                        if (tick != _lastTick) {
                          _lastTick = tick;
                          HapticFeedback.selectionClick();
                        }
                      },
                onHorizontalDragEnd: done
                    ? null
                    : (_) {
                        if (x / travel > .85) {
                          setState(() {
                            x = travel;
                            done = true;
                          });
                          HapticFeedback.heavyImpact();
                          Future.delayed(const Duration(milliseconds: 260), () {
                            widget.onDone();
                            if (mounted) {
                              setState(() => done = false);
                              _reset();
                            }
                          });
                        } else {
                          _lastTick = 0;
                          _reset();
                        }
                      },
                child: Container(
                  width: h - pad * 2,
                  height: h - pad * 2,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: widget.silver ? const Color(0xFFE6E8EB) : C.goldSoft,
                    boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: .25), blurRadius: 8, offset: const Offset(0, 3))],
                  ),
                  padding: const EdgeInsets.all(3),
                  child: Transform.rotate(
                    angle: p * 6.283,
                    child: done
                        ? const Icon(Icons.check_rounded, color: C.navy, size: 28)
                        : ClipOval(
                            child: widget.silver
                                // silver scheme: same Lakshmi coin rendered in silver tones
                                ? ColorFiltered(
                                    colorFilter: const ColorFilter.matrix([
                                      0.30, 0.55, 0.15, 0, 18, //
                                      0.30, 0.55, 0.15, 0, 22, //
                                      0.30, 0.55, 0.15, 0, 30, //
                                      0, 0, 0, 1, 0,
                                    ]),
                                    child: Image.asset('assets/coin.png', fit: BoxFit.cover),
                                  )
                                : Image.asset('assets/coin.png', fit: BoxFit.cover)),
                  ),
                ),
              ),
            ),
            // chevrons hint on the right
            Positioned(
              right: 14,
              child: Opacity(
                opacity: (1 - p * 2).clamp(0.0, 1.0),
                child: const Icon(Icons.keyboard_double_arrow_right_rounded, color: C.goldSoft, size: 26),
              ),
            ),
          ]),
        ),
      );
    });
  }
}


/// Gold shine: a soft light band sweeps across [child] (text, coin or button).
/// Once by default; [loop] repeats it after [pause]. Used only in a few special places.
class GoldShine extends StatefulWidget {
  const GoldShine({super.key, required this.child, this.loop = false, this.delay = const Duration(milliseconds: 500), this.pause = const Duration(milliseconds: 3500), this.color = const Color(0xD9FFF4CF)});
  final Widget child;
  final bool loop;
  final Duration delay, pause;
  final Color color;
  @override
  State<GoldShine> createState() => _GoldShineState();
}

class _GoldShineState extends State<GoldShine> with SingleTickerProviderStateMixin {
  late final AnimationController c = AnimationController(vsync: this, duration: const Duration(milliseconds: 1300));

  @override
  void initState() {
    super.initState();
    c.addStatusListener((s) {
      if (s == AnimationStatus.completed && widget.loop) {
        Future.delayed(widget.pause, () {
          if (mounted) c.forward(from: 0);
        });
      }
    });
    Future.delayed(widget.delay, () {
      if (mounted) c.forward(from: 0);
    });
  }

  @override
  void dispose() {
    c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
        animation: c,
        child: widget.child,
        builder: (_, child) {
          if (c.value == 0 || c.value == 1) return child!;
          final x = -1.6 + 3.2 * Curves.easeInOut.transform(c.value);
          return ShaderMask(
            blendMode: BlendMode.srcATop,
            shaderCallback: (r) => LinearGradient(
              begin: Alignment(x - .8, -1),
              end: Alignment(x + .8, 1),
              colors: [Colors.transparent, widget.color, Colors.transparent],
              stops: const [.35, .5, .65],
            ).createShader(r),
            child: child,
          );
        },
      );
}

/// Small burst of falling gold flakes (payment success).
class GoldConfetti extends StatefulWidget {
  const GoldConfetti({super.key});
  @override
  State<GoldConfetti> createState() => _GoldConfettiState();
}

class _GoldConfettiState extends State<GoldConfetti> with SingleTickerProviderStateMixin {
  late final AnimationController c = AnimationController(vsync: this, duration: const Duration(milliseconds: 2600))..forward();
  final rnd = math.Random(7);
  late final parts = List.generate(46, (_) => [rnd.nextDouble(), rnd.nextDouble() * .35, .55 + rnd.nextDouble() * .6, rnd.nextDouble() * 6.28, 3 + rnd.nextDouble() * 5, rnd.nextInt(3).toDouble()]);

  @override
  void dispose() {
    c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => IgnorePointer(child: AnimatedBuilder(animation: c, builder: (_, __) => CustomPaint(size: Size.infinite, painter: _Flakes(parts, c.value))));
}

class _Flakes extends CustomPainter {
  _Flakes(this.p, this.t);
  final List<List<double>> p;
  final double t;
  static const cols = [Color(0xFFE5C98B), Color(0xFFC9A45C), Color(0xFFFFF1BF)];
  @override
  void paint(Canvas canvas, Size s) {
    final fade = t < .75 ? 1.0 : (1 - (t - .75) / .25);
    for (final q in p) {
      final y = (-.1 + q[1] + t * q[2]) * s.height;
      final x = q[0] * s.width + math.sin(t * 6 + q[3]) * 14;
      canvas.save();
      canvas.translate(x, y);
      canvas.rotate(q[3] + t * 8);
      canvas.drawRRect(RRect.fromRectAndRadius(Rect.fromCenter(center: Offset.zero, width: q[4], height: q[4] * 1.8), const Radius.circular(1.5)),
          Paint()..color = cols[q[5].toInt()].withValues(alpha: fade));
      canvas.restore();
    }
  }

  @override
  bool shouldRepaint(covariant _Flakes o) => o.t != t;
}


// ======================= v0.9.5 premium UI pieces =======================

/// Today's date in IST as yyyy-mm-dd.
String istToday() => DateTime.now().toUtc().add(const Duration(hours: 5, minutes: 30)).toIso8601String().substring(0, 10);

/// The Lakshmi coin image; silver schemes get the same coin in silver tones.
Widget coinImage({bool silver = false, bool dim = false}) {
  Widget img = Image.asset('assets/coin.png', fit: BoxFit.cover);
  if (silver) {
    img = ColorFiltered(
      colorFilter: const ColorFilter.matrix([
        0.30, 0.55, 0.15, 0, 18, //
        0.30, 0.55, 0.15, 0, 22, //
        0.30, 0.55, 0.15, 0, 30, //
        0, 0, 0, 1, 0,
      ]),
      child: img,
    );
  }
  return ClipOval(child: dim ? Opacity(opacity: .25, child: img) : img);
}

/// Maroon velvet + gold light (brand reference image), used for hero surfaces.
const _velvet = ResizeImage(AssetImage('assets/velvet.jpg'), width: 1080);

BoxDecoration velvetDeco({BorderRadius? radius, Border? border, Alignment alignment = Alignment.topCenter, BoxBorder? frame, List<BoxShadow>? shadow, bool silver = false}) => BoxDecoration(
      color: C.navy2,
      borderRadius: radius,
      border: frame ?? border,
      boxShadow: shadow,
      // Owner (2026-11-22): silver cards use the same maroon velvet again; `silver` is kept so callers stay unchanged.
      image: DecorationImage(image: _velvet, fit: BoxFit.cover, alignment: alignment),
    );

/// Scheme cards (2026-12-20): wide maroon velvet with the light only on the right,
/// so the scheme name on the left reads clearly. Gold light for gold schemes, silver light for silver.
const _schemeGold = ResizeImage(AssetImage('assets/scheme-gold.jpg'), width: 1200);
const _schemeSilver = ResizeImage(AssetImage('assets/scheme-silver.jpg'), width: 1200);
// 2026-12-20: also used for the maroon cards/headers (passbook, account, home savings, about); taller boxes pass Alignment.center so the light stays at the right edge
BoxDecoration schemeBgDeco({bool silver = false, BorderRadius? radius, BoxBorder? frame, Border? border, List<BoxShadow>? shadow, Alignment? alignment}) => BoxDecoration(
      // 2026-12-26 Gen-Z: flat maroon, dark outline, hard shadow (old params kept so callers stay unchanged)
      color: C.navy,
      borderRadius: radius ?? BorderRadius.circular(24),
      border: border ?? Border.all(color: C.edge, width: 2.5),
      boxShadow: const [BoxShadow(color: C.edge, offset: Offset(6, 6))],
    );

/// Faint dot-kolam lattice used behind the maroon headers (shop signature).
class KolamBg extends StatelessWidget {
  const KolamBg({super.key, required this.child, this.festive = false});
  final Widget child;
  final bool festive;
  @override
  // Owner (2026-11-08): only the velvet background, no dot-kolam on top. Kept as a pass-through so callers stay unchanged.
  Widget build(BuildContext context) => child;
}


/// Festival of the day (Tamil Nadu government holiday list 2026 / 2027).
class Fest {
  const Fest(this.wish);
  final String wish;
  static const _days = {
    '2026-11-08': '🪔  இனிய தீபாவளி நல்வாழ்த்துகள்',
    '2026-12-25': '🎄  கிறிஸ்துமஸ் நல்வாழ்த்துகள்',
    '2027-01-01': '✨  இனிய ஆங்கிலப் புத்தாண்டு நல்வாழ்த்துகள்',
    '2027-01-15': '🌾  இனிய பொங்கல் நல்வாழ்த்துகள்',
    '2027-01-16': '🌾  இனிய பொங்கல் நல்வாழ்த்துகள்',
    '2027-01-17': '🌾  இனிய பொங்கல் நல்வாழ்த்துகள்',
    '2027-04-14': '🌸  இனிய தமிழ்ப் புத்தாண்டு நல்வாழ்த்துகள்',
    '2027-09-04': '🙏  விநாயகர் சதுர்த்தி நல்வாழ்த்துகள்',
    '2027-10-08': '🙏  ஆயுத பூஜை நல்வாழ்த்துகள்',
    '2027-10-09': '🙏  விஜயதசமி நல்வாழ்த்துகள்',
    '2027-10-28': '🪔  இனிய தீபாவளி நல்வாழ்த்துகள்',
    '2027-12-25': '🎄  கிறிஸ்துமஸ் நல்வாழ்த்துகள்',
  };
  static Fest? get today {
    final w = _days[istToday()];
    return w == null ? null : Fest(w);
  }
}

/// Gold ribbon with the festival greeting (only on festival days).
class FestRibbon extends StatelessWidget {
  const FestRibbon({super.key});
  @override
  Widget build(BuildContext context) {
    final f = Fest.today;
    if (f == null) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.only(top: 10),
      child: GoldShine(
        loop: true,
        delay: const Duration(milliseconds: 700),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 7),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(99),
            gradient: const LinearGradient(colors: [Color(0xFFB8893A), C.goldSoft, Color(0xFFB8893A)]),
          ),
          child: Text(f.wish, textAlign: TextAlign.center, style: sans(13.5, color: C.navy2, weight: FontWeight.w700)),
        ),
      ),
    );
  }
}

/// Twinkling gold sparkles over a header (festival days only).
class Sparkles extends StatefulWidget {
  const Sparkles({super.key});
  @override
  State<Sparkles> createState() => _SparklesState();
}

class _SparklesState extends State<Sparkles> with SingleTickerProviderStateMixin {
  late final AnimationController c = AnimationController(vsync: this, duration: const Duration(seconds: 4))..repeat();
  final rnd = math.Random(11);
  late final pts = List.generate(22, (_) => [rnd.nextDouble(), rnd.nextDouble(), rnd.nextDouble(), 1 + rnd.nextDouble() * 1.8]);
  @override
  void dispose() {
    c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => IgnorePointer(child: AnimatedBuilder(animation: c, builder: (_, __) => CustomPaint(size: Size.infinite, painter: _Spark(pts, c.value))));
}

class _Spark extends CustomPainter {
  _Spark(this.p, this.t);
  final List<List<double>> p;
  final double t;
  @override
  void paint(Canvas canvas, Size s) {
    for (final q in p) {
      final v = (math.sin((t + q[2]) * 6.283) + 1) / 2;
      canvas.drawCircle(Offset(q[0] * s.width, q[1] * s.height), q[3] * (.6 + v * .6), Paint()..color = const Color(0xFFFFE9A8).withValues(alpha: v * .8));
    }
  }

  @override
  bool shouldRepaint(covariant _Spark o) => o.t != t;
}

/// Grey shimmer box shown while data loads (instead of a spinner).
class Skeleton extends StatefulWidget {
  const Skeleton({super.key, this.width = double.infinity, this.height = 16, this.radius = 8, this.dark = false});
  final double width, height, radius;
  final bool dark;
  @override
  State<Skeleton> createState() => _SkeletonState();
}

class _SkeletonState extends State<Skeleton> with SingleTickerProviderStateMixin {
  late final AnimationController c = AnimationController(vsync: this, duration: const Duration(milliseconds: 1300))..repeat();
  @override
  void dispose() {
    c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final base = widget.dark ? const Color(0x33FFFFFF) : const Color(0xFFEFE8D8);
    final hi = widget.dark ? const Color(0x66FFFFFF) : const Color(0xFFFAF6EC);
    return AnimatedBuilder(
      animation: c,
      builder: (_, __) {
        final x = -1.5 + 3 * c.value;
        return Container(
          width: widget.width,
          height: widget.height,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(widget.radius),
            gradient: LinearGradient(begin: Alignment(x - 1, 0), end: Alignment(x + 1, 0), colors: [base, hi, base]),
          ),
        );
      },
    );
  }
}

/// Simple list of skeleton cards (notices, rate history).
class SkeletonList extends StatelessWidget {
  const SkeletonList({super.key, this.count = 4});
  final int count;
  @override
  Widget build(BuildContext context) => Column(children: [
        for (var i = 0; i < count; i++)
          Container(
            margin: const EdgeInsets.only(bottom: 12),
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(color: C.paper, borderRadius: BorderRadius.circular(18), border: Border.all(color: C.line)),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Skeleton(width: 120 + (i % 3) * 40.0, height: 16),
              const SizedBox(height: 10),
              const Skeleton(height: 12),
              const SizedBox(height: 6),
              const Skeleton(width: 200, height: 12),
            ]),
          ),
      ]);
}

/// Passbook "gold-coin stack": one coin per installment.
/// Paid = shining coin, next = pulsing gold ring, later = faint coin.
/// Coins drop in one after another; the newest paid coin bounces and shines.
class CoinStack extends StatefulWidget {
  const CoinStack({super.key, required this.total, required this.paid, this.silver = false, this.labels = const []});
  final int total, paid;
  final bool silver;
  final List<String> labels;
  @override
  State<CoinStack> createState() => _CoinStackState();
}

class _CoinStackState extends State<CoinStack> with TickerProviderStateMixin {
  late AnimationController drop = _mk();
  late final AnimationController pulse = AnimationController(vsync: this, duration: const Duration(milliseconds: 1400))..repeat(reverse: true);
  bool _felt = false;

  AnimationController _mk() {
    final c = AnimationController(vsync: this, duration: Duration(milliseconds: 500 + math.min(math.max(widget.paid, 0), 30) * 110));
    c.addListener(() {
      if (!_felt && c.value > .97 && widget.paid > 0) {
        _felt = true;
        HapticFeedback.lightImpact();
      }
    });
    c.forward();
    return c;
  }

  @override
  void didUpdateWidget(covariant CoinStack old) {
    super.didUpdateWidget(old);
    if (widget.paid != old.paid || widget.total != old.total) {
      drop.dispose();
      _felt = false;
      drop = _mk();
    }
  }

  @override
  void dispose() {
    drop.dispose();
    pulse.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final int n = math.min(math.max(widget.total, 1), 60);
    final int paid = math.min(math.max(widget.paid, 0), n);
    return LayoutBuilder(builder: (context, c) {
      final perRow = n <= 12 ? (n / 2).ceil() : (n <= 24 ? 8 : 10);
      const gap = 8.0;
      final size = ((c.maxWidth - gap * (perRow - 1)) / perRow).clamp(22.0, 46.0);
      final showLabels = widget.labels.length >= n && size >= 34;
      return AnimatedBuilder(
        animation: Listenable.merge([drop, pulse]),
        builder: (_, __) => Wrap(
          alignment: WrapAlignment.center,
          spacing: gap,
          runSpacing: 10,
          children: [
            for (var i = 0; i < n; i++) _coin(i, paid, size, showLabels ? widget.labels[i] : null),
          ],
        ),
      );
    });
  }

  Widget _coin(int i, int paid, double size, String? label) {
    final isPaid = i < paid;
    final isNext = i == paid;
    Widget face;
    if (isPaid) {
      // staggered drop: coin i starts at i / (paid + 1) of the timeline
      final start = paid == 0 ? 0.0 : i / (paid + 1);
      final end = (start + 2 / (paid + 1)).clamp(0.0, 1.0);
      final raw = ((drop.value - start) / (end - start)).clamp(0.0, 1.0);
      final last = i == paid - 1;
      final v = (last ? Curves.elasticOut : Curves.easeOutCubic).transform(raw);
      face = Opacity(
        opacity: raw.clamp(0.0, 1.0),
        child: Transform.translate(
          offset: Offset(0, (1 - v) * -size * .9),
          child: Container(
            width: size,
            height: size,
            decoration: BoxDecoration(shape: BoxShape.circle, boxShadow: [
              BoxShadow(color: (widget.silver ? const Color(0xFF8C939B) : C.gold).withValues(alpha: .45), blurRadius: last ? 10 : 4, offset: const Offset(0, 2)),
            ]),
            child: last && drop.isCompleted ? GoldShine(loop: true, pause: const Duration(seconds: 4), child: coinImage(silver: widget.silver)) : coinImage(silver: widget.silver),
          ),
        ),
      );
    } else if (isNext) {
      final p = pulse.value;
      face = Container(
        width: size,
        height: size,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: const Color(0xFFFFF7E0),
          border: Border.all(color: C.gold.withValues(alpha: .5 + p * .5), width: 1.6 + p),
          boxShadow: [BoxShadow(color: C.gold.withValues(alpha: p * .35), blurRadius: 8 + p * 6)],
        ),
        child: Text('${i + 1}', style: serif(size * .36, color: C.goldText)),
      );
    } else {
      face = Container(
        width: size,
        height: size,
        alignment: Alignment.center,
        decoration: BoxDecoration(shape: BoxShape.circle, color: const Color(0xFFF7F2E6), border: Border.all(color: C.line2)),
        child: Text('${i + 1}', style: sans(size * .3, color: const Color(0xFFB9AE9C), weight: FontWeight.w600)),
      );
    }
    return Semantics(
      label: 'தவணை ${i + 1}: ${isPaid ? 'செலுத்தியது' : (isNext ? 'அடுத்தது' : 'மீதி')}',
      child: Column(mainAxisSize: MainAxisSize.min, children: [
        face,
        if (label != null) ...[
          const SizedBox(height: 3),
          Text(label, style: sans(10.5, color: isPaid ? C.goldText : (isNext ? C.navy : C.mute), weight: isPaid || isNext ? FontWeight.w700 : FontWeight.w400)),
        ],
      ]),
    );
  }
}

/// Small row of dots (paid = gold) used in the home savings hero.
class CoinDots extends StatelessWidget {
  const CoinDots({super.key, required this.total, required this.paid, this.silver = false});
  final int total, paid;
  final bool silver;
  @override
  Widget build(BuildContext context) {
    final int n = math.min(math.max(total, 1), 24);
    final on = silver ? const Color(0xFFDDE1E6) : C.goldSoft;
    return Row(mainAxisSize: MainAxisSize.min, children: [
      for (var i = 0; i < n; i++)
        TweenAnimationBuilder<double>(
          tween: Tween<double>(begin: 0.0, end: i < paid ? 1.0 : 0.0),
          duration: Duration(milliseconds: 300 + i * 70),
          curve: Curves.easeOut,
          builder: (_, v, __) => Container(
            width: 9,
            height: 9,
            margin: const EdgeInsets.only(right: 5),
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: Color.lerp(const Color(0x33FFFFFF), on, v),
              boxShadow: v > .5 ? [BoxShadow(color: on.withValues(alpha: .6), blurRadius: 4)] : null,
            ),
          ),
        ),
    ]);
  }
}


/// Warm ivory + champagne page background (owner's image). Decoration only at the
/// edges, plain cream in the middle, so white cards stay easy to read.

class IvoryBg extends StatelessWidget {
  const IvoryBg({super.key, required this.child});
  final Widget child;
  @override
  Widget build(BuildContext context) => DecoratedBox(
        // plain warm ivory behind content (design audit 12-11): no pattern / ribbon behind text
        decoration: const BoxDecoration(color: C.page),
        child: child,
      );
}

/// Every pushed page gets the ivory background underneath its (transparent) Scaffold,
/// so the picture slides together with the page.
class IvoryPageTransitions extends PageTransitionsBuilder {
  const IvoryPageTransitions();
  @override
  Widget buildTransitions<T>(PageRoute<T> route, BuildContext context, Animation<double> animation, Animation<double> secondaryAnimation, Widget child) =>
      const CupertinoPageTransitionsBuilder().buildTransitions(route, context, animation, secondaryAnimation, IvoryBg(child: child));
}


/// Inner information box: ivory, no border, soft separation inside white cards.
class InfoBox extends StatelessWidget {
  const InfoBox({super.key, required this.child, this.padding = const EdgeInsets.symmetric(vertical: 12, horizontal: 8)});
  final Widget child;
  final EdgeInsets padding;
  @override
  Widget build(BuildContext context) => Container(
        padding: padding,
        decoration: BoxDecoration(color: C.ivory, borderRadius: BorderRadius.circular(14)),
        child: child,
      );
}

/// Page top bar (2026-12-19 mockup style): ivory, centered maroon serif title with a small gold lotus divider under it.
/// Inner-page header (2026-12-21 redesign): ONE simple header — back arrow, centred heavy maroon title,
/// gold lotus under it. An empty [title] gives just the back arrow (the page's hero carries the name).
PreferredSizeWidget stmBar(String title, {List<Widget>? actions}) => AppBar(
      // 2026-12-26 Gen-Z: round ivory back button + big left-aligned maroon title on the gold page
      backgroundColor: C.page,
      surfaceTintColor: C.page,
      foregroundColor: C.navy,
      elevation: 0,
      scrolledUnderElevation: 0,
      centerTitle: false,
      toolbarHeight: 76,
      leadingWidth: 74,
      titleSpacing: 4,
      automaticallyImplyLeading: false,
      leading: Builder(builder: (context) => (ModalRoute.of(context)?.canPop ?? false) ? const Padding(padding: EdgeInsets.only(left: 16), child: Center(child: GzBack())) : const SizedBox.shrink()),
      actions: [...?actions, const SizedBox(width: 12)],
      title: title.isEmpty
          ? null
          : FittedBox(fit: BoxFit.scaleDown, alignment: Alignment.centerLeft, child: Text(title, maxLines: 1, style: serif(30, color: C.navy, weight: FontWeight.w800, height: 1.3))),
    );

/// Round ivory back button with outline + hard shadow (design header).
class GzBack extends StatelessWidget {
  const GzBack({super.key, this.onTap});
  final VoidCallback? onTap;
  @override
  Widget build(BuildContext context) => GzRound(icon: Icons.arrow_back_rounded, label: 'பின் செல்ல', onTap: onTap ?? () => Navigator.of(context).maybePop());
}

/// 50 px round ivory icon button (back, bell, share, heart …).
class GzRound extends StatelessWidget {
  const GzRound({super.key, required this.icon, required this.onTap, this.label, this.color = C.ivory, this.iconColor = C.navy, this.size = 50});
  final IconData icon;
  final VoidCallback? onTap;
  final String? label;
  final Color color, iconColor;
  final double size;
  @override
  Widget build(BuildContext context) => SizedBox(
        width: size + 4,
        height: size + 4,
        child: GzPress(
          onTap: onTap,
          color: color,
          shadowColor: C.navy,
          shadow: 4,
          radius: size / 2,
          height: size,
          padding: EdgeInsets.zero,
          semantics: label,
          child: Icon(icon, color: iconColor, size: size * .52),
        ),
      );
}

/// ── ✿ ── small gold lotus between two fading hairlines.
class LotusDivider extends StatelessWidget {
  const LotusDivider({super.key, this.width = 56, this.size = 16});
  final double width, size;
  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(bottom: 6),
        child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
          Container(width: width, height: 1.2, decoration: const BoxDecoration(gradient: LinearGradient(colors: [Color(0x00D6B56D), C.gold]))),
          Padding(padding: const EdgeInsets.symmetric(horizontal: 7), child: LotusMark(size: size)),
          Container(width: width, height: 1.2, decoration: const BoxDecoration(gradient: LinearGradient(colors: [C.gold, Color(0x00D6B56D)]))),
        ]),
      );
}

/// 2026-12-21 redesign: the gold lotus from the design images (5 petals, two flat leaves, a small diamond),
/// drawn as vector so it stays sharp at every size. [size] is the height; width is ~1.5× height.
class LotusMark extends StatelessWidget {
  const LotusMark({super.key, this.size = 16});
  final double size;
  @override
  Widget build(BuildContext context) => CustomPaint(size: Size(size * 100 / 66, size), painter: _LotusPainter());
}

class _LotusPainter extends CustomPainter {
  static Path _leaf(Offset b, Offset t, double w) {
    final d = t - b;
    final len = d.distance;
    final n = Offset(-d.dy / len, d.dx / len) * w;
    return Path()
      ..moveTo(b.dx, b.dy)
      ..cubicTo((b + d * .2 + n).dx, (b + d * .2 + n).dy, (b + d * .72 + n * .85).dx, (b + d * .72 + n * .85).dy, t.dx, t.dy)
      ..cubicTo((b + d * .72 - n * .85).dx, (b + d * .72 - n * .85).dy, (b + d * .2 - n).dx, (b + d * .2 - n).dy, b.dx, b.dy)
      ..close();
  }

  @override
  void paint(Canvas canvas, Size size) {
    final s = size.height / 66;
    canvas.save();
    canvas.scale(s);
    final rect = const Rect.fromLTWH(0, 0, 100, 66);
    canvas.saveLayer(rect.inflate(4), Paint());
    final fill = Paint()
      ..shader = const LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [Color(0xFFFBE6A6), Color(0xFFE2BE68), Color(0xFFB98A3C)]).createShader(rect);
    final cut = Paint()
      ..blendMode = BlendMode.clear
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.6;
    Offset m(Offset o) => Offset(100 - o.dx, o.dy);
    final petals = <Path>[];
    for (final p in [
      [const Offset(44, 40), const Offset(30, 7), 7.0],
      [const Offset(46, 50), const Offset(12, 22), 12.0],
      [const Offset(48, 55), const Offset(6, 47), 8.0],
    ]) {
      petals.add(_leaf(p[0] as Offset, p[1] as Offset, p[2] as double));
      petals.add(_leaf(m(p[0] as Offset), m(p[1] as Offset), p[2] as double));
    }
    petals.add(_leaf(const Offset(50, 56), const Offset(50, 0), 15));
    for (final p in petals) {
      canvas.drawPath(p, cut);
      canvas.drawPath(p, fill);
    }
    final dia = Path()
      ..moveTo(50, 57)
      ..lineTo(55, 61.5)
      ..lineTo(50, 66)
      ..lineTo(45, 61.5)
      ..close();
    canvas.drawPath(dia, cut);
    canvas.drawPath(dia, fill);
    canvas.restore();
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

/// Gold gradient text, as in the design images' big headings on velvet.
class GoldText extends StatelessWidget {
  const GoldText(this.text, {super.key, required this.style, this.textAlign = TextAlign.center, this.shine = false});
  final String text;
  final TextStyle style;
  final TextAlign textAlign;
  /// a soft light that sweeps across the gold letters every few seconds (owner, 2026-12-22)
  final bool shine;
  @override
  Widget build(BuildContext context) => Stack(children: [
        Text(text, textAlign: textAlign, style: style.copyWith(color: const Color(0x00000000), shadows: const [Shadow(color: Color(0x99000000), blurRadius: 12, offset: Offset(0, 4))])),
        ShaderMask(
          blendMode: BlendMode.srcIn,
          shaderCallback: (r) => const LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [Color(0xFFFCEAB0), Color(0xFFE9C46E), Color(0xFFC6963F)]).createShader(r),
          child: Stack(children: [
            // a thin outline of the same text makes the gold letters as heavy as in the design
            Text(text, textAlign: textAlign, style: style.copyWith(foreground: Paint()
              ..style = PaintingStyle.stroke
              ..strokeWidth = (style.fontSize ?? 16) * .035
              ..color = Colors.white)),
            Text(text, textAlign: textAlign, style: style.copyWith(color: Colors.white)),
          ]),
        ),
        if (shine) Positioned.fill(child: _TextSweep(text: text, style: style, textAlign: textAlign)),
      ]);
}

/// One moving band of light, drawn only inside the letters.
class _TextSweep extends StatefulWidget {
  const _TextSweep({required this.text, required this.style, required this.textAlign});
  final String text;
  final TextStyle style;
  final TextAlign textAlign;
  @override
  State<_TextSweep> createState() => _TextSweepState();
}

class _TextSweepState extends State<_TextSweep> with SingleTickerProviderStateMixin {
  late final _c = AnimationController(vsync: this, duration: const Duration(milliseconds: 3600))..repeat();
  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => IgnorePointer(
        child: AnimatedBuilder(
          animation: _c,
          builder: (_, child) {
            // the band crosses in the first 40% of the cycle, then rests
            final t = (_c.value / .4).clamp(0.0, 1.0);
            final x = -1.6 + 3.2 * Curves.easeInOut.transform(t);
            return ShaderMask(
              blendMode: BlendMode.srcIn,
              shaderCallback: (r) => LinearGradient(
                begin: Alignment(x - .5, -1),
                end: Alignment(x + .5, 1),
                colors: const [Color(0x00FFFFFF), Color(0xE6FFFDF2), Color(0x00FFFFFF)],
                stops: const [.3, .5, .7],
              ).createShader(r),
              child: child,
            );
          },
          child: Text(widget.text, textAlign: widget.textAlign, style: widget.style.copyWith(color: Colors.white)),
        ),
      );
}

/// A band of light that sweeps across a whole button / card every few seconds (owner, 2026-12-22).
class ShineSweep extends StatefulWidget {
  const ShineSweep({super.key, required this.child, this.radius = 99});
  final Widget child;
  final double radius;
  @override
  State<ShineSweep> createState() => _ShineSweepState();
}

class _ShineSweepState extends State<ShineSweep> with SingleTickerProviderStateMixin {
  late final _c = AnimationController(vsync: this, duration: const Duration(milliseconds: 3600))..repeat();
  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Stack(children: [
        widget.child,
        Positioned.fill(
          child: IgnorePointer(
            child: ClipRRect(
              borderRadius: BorderRadius.circular(widget.radius),
              child: AnimatedBuilder(
                animation: _c,
                builder: (_, __) {
                  final t = ((_c.value - .15) / .4).clamp(0.0, 1.0);
                  final x = -1.8 + 3.6 * Curves.easeInOut.transform(t);
                  return DecoratedBox(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment(x - .35, -1),
                        end: Alignment(x + .35, 1),
                        colors: const [Color(0x00FFFFFF), Color(0x8CFFFFFF), Color(0x00FFFFFF)],
                      ),
                    ),
                  );
                },
              ),
            ),
          ),
        ),
      ]);
}

/// Heavy heading text: a thin outline of the same colour makes the letters as bold as in the design images.
class HeavyText extends StatelessWidget {
  const HeavyText(this.text, {super.key, required this.style, this.textAlign = TextAlign.center, this.weight = .03});
  final String text;
  final TextStyle style;
  final TextAlign textAlign;
  final double weight;
  @override
  Widget build(BuildContext context) => Stack(children: [
        Text(text,
            textAlign: textAlign,
            style: TextStyle(
                fontFamily: style.fontFamily,
                fontFamilyFallback: style.fontFamilyFallback,
                fontSize: style.fontSize,
                fontWeight: style.fontWeight,
                height: style.height,
                letterSpacing: style.letterSpacing,
                foreground: Paint()
                  ..style = PaintingStyle.stroke
                  ..strokeWidth = (style.fontSize ?? 16) * weight
                  ..color = style.color ?? C.ink)),
        Text(text, textAlign: textAlign, style: style),
      ]);
}

/// Form field look: warm white, champagne border, maroon focus.
/// 2026-12-21 redesign (design image 08-join): cream field, gold rim, 20px corners,
/// maroon icon followed by a thin gold divider.
InputDecoration formDeco({String? label, String? hint, String? prefix, TextStyle? prefixStyle, IconData? icon}) => InputDecoration(
      prefixIcon: icon == null
          ? null
          : Padding(
              padding: const EdgeInsets.only(left: 14, right: 4),
              child: Row(mainAxisSize: MainAxisSize.min, children: [
                Icon(icon, color: C.navy, size: 24),
                Container(width: 1.3, height: 26, margin: const EdgeInsets.only(left: 12), color: C.gold),
              ]),
            ),
      labelText: label,
      hintText: hint,
      prefixText: prefix,
      prefixStyle: prefixStyle,
      filled: true,
      fillColor: const Color(0xFFFFFBF2),
      counterText: '',
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 19),
      labelStyle: sans(15.5, color: C.ink, weight: FontWeight.w500),
      floatingLabelStyle: sans(14, color: C.navy, weight: FontWeight.w600),
      hintStyle: sans(15, color: const Color(0xFFB4A99F)),
      border: OutlineInputBorder(borderRadius: BorderRadius.circular(20), borderSide: const BorderSide(color: Color(0xFFE6CF94), width: 1.4)),
      enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(20), borderSide: const BorderSide(color: Color(0xFFE6CF94), width: 1.4)),
      focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(20), borderSide: const BorderSide(color: C.navy, width: 1.8)),
      disabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: const BorderSide(color: Color(0xFFEFE8DC))),
      errorBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: const BorderSide(color: C.red)),
      focusedErrorBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: const BorderSide(color: C.red, width: 1.6)),
    );


/// Soft fade + rise when a list item first appears (staggered by [index]; capped so long lists stay quick).
class FadeSlideIn extends StatelessWidget {
  const FadeSlideIn({super.key, required this.child, this.index = 0});
  final Widget child;
  final int index;
  @override
  Widget build(BuildContext context) {
    if (MediaQuery.of(context).disableAnimations) return child;
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: 1),
      duration: Duration(milliseconds: 380 + 60 * (index.clamp(0, 6))),
      curve: Curves.easeOutCubic,
      builder: (_, v, c) => Opacity(opacity: v, child: Transform.translate(offset: Offset(0, 14 * (1 - v)), child: c)),
      child: child,
    );
  }
}

/// Network photo with a shimmer while it downloads (slow mobile data), a soft fade-in when ready,
/// and "tap to retry" if it fails — instead of a blank grey box.
class NetImage extends StatefulWidget {
  const NetImage(this.url, {super.key, this.fit = BoxFit.cover, this.alignment = Alignment.center, this.radius = 0, this.thumb = false});
  final String url;
  /// lists/grids: load the small copy (…_t.jpg, ~600px) first; falls back to the full photo if there is none
  final bool thumb;
  final BoxFit fit;
  final Alignment alignment;
  final double radius;
  @override
  State<NetImage> createState() => _NetImageState();
}

/// The staff panel saves a small copy next to every photo it uploads: slides/x.jpg → slides/x_t.jpg (2026-12-21).
String thumbOf(String url) {
  final m = RegExp(r'^(.*/storage/v1/object/public/slides/[^?]+)\.jpg(\?.*)?$').firstMatch(url);
  if (m == null) return url;
  return '${m[1]}_t.jpg${m[2] ?? ''}';
}

class _NetImageState extends State<NetImage> {
  int _try = 0;
  bool _full = false; // thumb missing → use the full photo
  Timer? _again;
  @override
  void dispose() {
    _again?.cancel();
    super.dispose();
  }

  // weak mobile data: try again by itself after 2 s, 6 s, 15 s before asking the customer to tap
  void _autoRetry() {
    if (_again != null || _try >= 3) return;
    _again = Timer(Duration(seconds: const [2, 6, 15][_try]), () {
      _again = null;
      if (mounted) setState(() => _try++);
    });
  }

  @override
  Widget build(BuildContext context) {
    final t = widget.thumb && !_full ? thumbOf(widget.url) : widget.url;
    final useThumb = t != widget.url;
    final u = t;
    // decode only as many pixels as the box shows (a full camera photo would otherwise use ~50 MB of memory
    // each, and a grid of them crashes Chrome on low-memory phones: "Aw, Snap!")
    return LayoutBuilder(builder: (context, box) {
      final dpr = MediaQuery.maybeDevicePixelRatioOf(context) ?? 2.0;
      final bw = box.hasBoundedWidth ? box.maxWidth : MediaQuery.sizeOf(context).width;
      final bh = box.hasBoundedHeight ? box.maxHeight : bw;
      // a little extra so a wide photo cropped into a tall box (BoxFit.cover) stays sharp
      final cw = (math.max(bw, bh) * dpr * 1.4).clamp(64, 1600).round();
      return _img(u, useThumb, cw);
    });
  }

  Widget _img(String u, bool useThumb, int cw) {
    return Image.network(
      _try == 0 ? u : '$u${u.contains('?') ? '&' : '?'}r=$_try',
      key: ValueKey('$u#$_try'),
      cacheWidth: cw,
      fit: widget.fit,
      alignment: widget.alignment,
      // until the first frame arrives: shimmer + spinner; then a soft fade-in
      frameBuilder: (_, child, frame, sync) {
        if (sync) return child;
        // 2026-12-22: while a big photo comes, show its small copy (loads ~10x faster) or a cream lotus card —
        // never a grey blur that looks broken
        final small = !useThumb ? thumbOf(widget.url) : widget.url;
        final preview = !useThumb && small != widget.url;
        return Stack(fit: StackFit.expand, children: [
          if (frame == null) _ImgWait(radius: widget.radius),
          if (frame == null && preview)
            Image.network(small, fit: widget.fit, alignment: widget.alignment, cacheWidth: (cw / 2).round().clamp(64, 800).toInt(), errorBuilder: (_, __, ___) => const SizedBox.shrink()),
          AnimatedOpacity(opacity: frame == null ? 0 : 1, duration: const Duration(milliseconds: 380), curve: Curves.easeOut, child: child),
        ]);
      },
      errorBuilder: (_, __, ___) {
        if (useThumb) {
          // no small copy for this photo yet → switch to the full one straight away
          WidgetsBinding.instance.addPostFrameCallback((_) {
            if (mounted && !_full) setState(() => _full = true);
          });
          return _ImgWait(radius: widget.radius);
        }
        if (_try < 3) {
          _autoRetry();
          return _ImgWait(radius: widget.radius);
        }
        return GestureDetector(
        onTap: () => setState(() => _try++),
        child: Container(
          color: C.ivory2,
          alignment: Alignment.center,
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            const Icon(Icons.refresh_rounded, color: C.mute, size: 22),
            const SizedBox(height: 4),
            Text('மீண்டும் ஏற்ற தொடவும்', style: sans(11.5, color: C.mute)),
          ]),
        ),
      );
      },
    );
  }
}


/// Waiting for a photo: a warm cream card with a faint lotus and a thin gold ring (2026-12-22).
class _ImgWait extends StatelessWidget {
  const _ImgWait({this.radius = 0});
  final double radius;
  @override
  Widget build(BuildContext context) => LayoutBuilder(builder: (context, box) {
        final small = box.maxWidth < 120 || box.maxHeight < 120;
        return DecoratedBox(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(radius),
            gradient: const LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight, colors: [Color(0xFFFBF3E2), Color(0xFFF1E2C2)]),
          ),
          child: Center(
            child: Stack(alignment: Alignment.center, children: [
              Opacity(opacity: .45, child: LotusMark(size: small ? 18 : 30)),
              SizedBox(
                width: small ? 40 : 64,
                height: small ? 40 : 64,
                child: const CircularProgressIndicator(strokeWidth: 1.6, color: C.gold),
              ),
            ]),
          ),
        );
      });
}

/// Four-point sparkle with a dark outline (design stickers).
class GzSparkle extends StatelessWidget {
  const GzSparkle({super.key, this.size = 36, this.color = C.lemon});
  final double size;
  final Color color;
  @override
  Widget build(BuildContext context) => ExcludeSemantics(child: CustomPaint(size: Size.square(size), painter: _SparklePainter(color)));
}

class _SparklePainter extends CustomPainter {
  const _SparklePainter(this.color);
  final Color color;
  @override
  void paint(Canvas c, Size s) {
    final k = s.width / 48;
    final p = Path()
      ..moveTo(24 * k, 2 * k)
      ..cubicTo(27 * k, 17 * k, 31 * k, 21 * k, 46 * k, 24 * k)
      ..cubicTo(31 * k, 27 * k, 27 * k, 31 * k, 24 * k, 46 * k)
      ..cubicTo(21 * k, 31 * k, 17 * k, 27 * k, 2 * k, 24 * k)
      ..cubicTo(17 * k, 21 * k, 21 * k, 17 * k, 24 * k, 2 * k)
      ..close();
    c.drawPath(p, Paint()..color = color);
    c.drawPath(p, Paint()
      ..color = C.edge
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.5 * k.clamp(.7, 1.2)
      ..strokeJoin = StrokeJoin.round);
  }

  @override
  bool shouldRepaint(covariant _SparklePainter o) => o.color != color;
}
