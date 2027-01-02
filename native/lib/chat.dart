import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:http/http.dart' as http;
import 'package:image_picker/image_picker.dart';

import 'api.dart';
import 'links.dart';
import 'login.dart';
import 'main.dart';
import 'usage.dart';
import 'ui.dart';

/// Unread shop replies (badge on the "எங்களிடம் கேளுங்கள்" entries).
final ValueNotifier<int> chatUnread = ValueNotifier(0);

/// Cheap unread check (no messages returned, nothing marked as read).
Future<void> refreshChatUnread() async {
  if (!app.loggedIn || app.mobile.isEmpty || app.pin.isEmpty) {
    chatUnread.value = 0;
    return;
  }
  try {
    final d = await Api.rpc('gold_chat_get', {'p_mobile': app.mobile, 'p_pin': app.pin, 'p_after': 9000000000000000, 'p_mark': false});
    if (d is Map && d['ok'] == true) chatUnread.value = (d['unread'] as num?)?.toInt() ?? 0;
  } catch (_) {}
}

void openChat(BuildContext context) {
  Usage.screen('Chat');
  tapFeel();
  if (!app.loggedIn) {
    showNote(context, 'கேள்வி கேட்க mPIN மூலம் உள்நுழையவும்');
    openPassbookLogin(context);
    return;
  }
  Navigator.of(context).push(MaterialPageRoute(builder: (_) => const ChatPage()));
}

/// WhatsApp-style private chat with the shop. Staff reply from the staff panel → push to this phone.
class ChatPage extends StatefulWidget {
  const ChatPage({super.key});
  @override
  State<ChatPage> createState() => _ChatPageState();
}

class _ChatPageState extends State<ChatPage> {
  final _in = TextEditingController();
  final _scroll = ScrollController();
  final List<Map<String, dynamic>> _msgs = [];
  bool loading = true, sending = false;
  String err = '';
  Timer? _poll;
  final Map<String, String> _urls = {}; // storage path → signed link (1 h)

  static const _quick = [
    'இந்த மாத தவணை எப்போ கட்டணும்?',
    'என் தவணை வரவு வைக்கப்பட்டதா?',
    'நகை எப்போ வாங்கலாம்?',
    'திட்டத் தொகையை மாற்றலாமா?',
  ];

  @override
  void initState() {
    super.initState();
    _load();
    _poll = Timer.periodic(const Duration(seconds: 10), (_) => _load(quiet: true));
  }

  @override
  void dispose() {
    _poll?.cancel();
    _in.dispose();
    _scroll.dispose();
    super.dispose();
  }

  int get _lastId => _msgs.isEmpty ? 0 : (_msgs.last['id'] as num).toInt();

  Future<void> _load({bool quiet = false}) async {
    try {
      final d = await Api.rpc('gold_chat_get', {'p_mobile': app.mobile, 'p_pin': app.pin, 'p_after': _lastId, 'p_mark': true});
      if (!mounted) return;
      if (d is Map && d['ok'] == true) {
        final add = (d['msgs'] as List? ?? []).map((e) => Map<String, dynamic>.from(e)).where((m) => !_msgs.any((x) => x['id'] == m['id'])).toList();
        setState(() {
          _msgs.addAll(add);
          loading = false;
          err = '';
        });
        chatUnread.value = 0;
        if (add.isNotEmpty) _toEnd();
        _signImages();
      } else {
        setState(() {
          loading = false;
          err = 'உள்நுழைவு காலாவதியானது. மீண்டும் உள்நுழையவும்.';
        });
      }
    } catch (_) {
      if (!mounted) return;
      setState(() {
        loading = false;
        if (!quiet) err = 'இணைய இணைப்பை சரிபார்க்கவும்';
      });
    }
  }

  Future<Map<String, dynamic>> _fn(String name, Map<String, dynamic> body) async {
    try {
      final r = await http.post(Uri.parse('${Api.url}/functions/v1/$name'),
          headers: {'apikey': Api.anon, 'Authorization': 'Bearer ${Api.anon}', 'Content-Type': 'application/json'}, body: jsonEncode(body)).timeout(const Duration(seconds: 40));
      final d = jsonDecode(utf8.decode(r.bodyBytes));
      return d is Map ? Map<String, dynamic>.from(d) : {'ok': false};
    } catch (_) {
      return {'ok': false, 'err': 'net'};
    }
  }

  Future<void> _signImages() async {
    final need = _msgs.map((m) => '${m['i'] ?? ''}').where((p) => p.isNotEmpty && p != 'null' && !_urls.containsKey(p)).toSet().toList();
    if (need.isEmpty) return;
    final d = await _fn('chat-img', {'action': 'sign', 'mobile': app.mobile, 'pin': app.pin, 'paths': need});
    final u = d['urls'];
    if (u is Map && mounted) setState(() => u.forEach((k, v) => _urls['$k'] = '$v'));
  }

  Future<void> _pickPhoto() async {
    if (sending) return;
    final src = await showModalBottomSheet<ImageSource>(
      context: context,
      backgroundColor: C.formBg,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(22))),
      builder: (ctx) => SafeArea(
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          const SizedBox(height: 8),
          ListTile(leading: const Icon(Icons.photo_library_outlined, color: C.navy), title: Text('Gallery-லிருந்து', style: sans(15.5)), onTap: () => Navigator.pop(ctx, ImageSource.gallery)),
          ListTile(leading: const Icon(Icons.photo_camera_outlined, color: C.navy), title: Text('Camera-வில் எடுக்க', style: sans(15.5)), onTap: () => Navigator.pop(ctx, ImageSource.camera)),
          const SizedBox(height: 8),
        ]),
      ),
    );
    if (src == null) return;
    XFile? f;
    try {
      f = await ImagePicker().pickImage(source: src, maxWidth: 1280, maxHeight: 1280, imageQuality: 72);
    } catch (_) {
      if (mounted) showNote(context, 'படத்தைத் திறக்க இயலவில்லை');
      return;
    }
    if (f == null) return;
    final bytes = await f.readAsBytes();
    if (bytes.length > 2 * 1024 * 1024) {
      if (mounted) showNote(context, 'படம் மிகப் பெரியது (2 MB-க்கு மேல்)');
      return;
    }
    setState(() => sending = true);
    final d = await _fn('chat-img', {'action': 'upload', 'mobile': app.mobile, 'pin': app.pin, 'data': base64Encode(bytes), 'caption': _in.text.trim()});
    if (!mounted) return;
    if (d['ok'] == true) {
      _in.clear();
      await _load(quiet: true);
      unawaited(_fn('push', {'action': 'chat_ask', 'mobile': app.mobile, 'pin': app.pin}));
    } else {
      showNote(context, d['err'] == 'too_many' ? 'இன்றைக்கான படம் அனுப்பும் வரம்பு முடிந்தது. நாளை மீண்டும் அனுப்பலாம்.' : 'படத்தை அனுப்ப இயலவில்லை. மீண்டும் முயற்சிக்கவும்.');
    }
    setState(() => sending = false);
  }

  void _toEnd() => WidgetsBinding.instance.addPostFrameCallback((_) {
        if (_scroll.hasClients) _scroll.animateTo(_scroll.position.maxScrollExtent, duration: const Duration(milliseconds: 250), curve: Curves.easeOut);
      });

  Future<void> _send() async {
    final t = _in.text.trim();
    if (t.isEmpty || sending) return;
    setState(() => sending = true);
    HapticFeedback.selectionClick();
    try {
      final d = await Api.rpc('gold_chat_send', {'p_mobile': app.mobile, 'p_pin': app.pin, 'p_body': t});
      if (!mounted) return;
      if (d is Map && d['ok'] == true) {
        _in.clear();
        await _load(quiet: true);
        // tell the shop's phones (fire and forget)
        unawaited(_fn('push', {'action': 'chat_ask', 'mobile': app.mobile, 'pin': app.pin}));
      } else {
        showNote(context, d is Map && d['err'] == 'too_many' ? 'இன்றைக்கான செய்தி வரம்பு முடிந்தது. அவசரம் என்றால் கடைக்கு அழைக்கவும்.' : 'அனுப்ப இயலவில்லை. மீண்டும் முயற்சிக்கவும்.');
      }
    } catch (_) {
      if (mounted) showNote(context, 'இணைய இணைப்பை சரிபார்க்கவும்');
    }
    if (mounted) setState(() => sending = false);
  }

  static DateTime _t(Map m) => DateTime.tryParse('${m['t']}')?.toUtc().add(const Duration(hours: 5, minutes: 30)) ?? DateTime.now();
  static String _hm(DateTime d) {
    final h = d.hour % 12 == 0 ? 12 : d.hour % 12;
    return '$h:${d.minute.toString().padLeft(2, '0')} ${d.hour < 12 ? 'AM' : 'PM'}';
  }

  static String _day(DateTime d) {
    final now = DateTime.now().toUtc().add(const Duration(hours: 5, minutes: 30));
    final today = DateTime(now.year, now.month, now.day), dd = DateTime(d.year, d.month, d.day);
    if (dd == today) return 'இன்று';
    if (dd == today.subtract(const Duration(days: 1))) return 'நேற்று';
    return '${d.day} ${taMonth(d.month)} ${d.year}';
  }

  bool get _afterHours {
    final h = DateTime.now().toUtc().add(const Duration(hours: 5, minutes: 30)).hour;
    return h < 9 || h >= 21;
  }

  // 2026-12-21 redesign (design image 15-chat): maroon bubbles for the customer, cream with a gold rim
  // for the shop (with the coin avatar), bigger text, the time under each bubble.
  Widget _bubble(Map<String, dynamic> m) {
    final mine = m['s'] == 'c';
    final hasImg = '${m['i'] ?? ''}'.isNotEmpty && '${m['i']}' != 'null';
    final parts = chatBodyParts('${m['b']}');
    final bubble = Container(
      constraints: BoxConstraints(maxWidth: MediaQuery.of(context).size.width * (mine ? .78 : .68)),
      padding: EdgeInsets.fromLTRB(16, hasImg || parts.$2 != null ? 8 : 12, 16, 12),
      decoration: BoxDecoration(
        color: mine ? C.navy : const Color(0xFFFFFBF2),
        border: mine ? null : Border.all(color: C.gold, width: 1.4),
        borderRadius: BorderRadius.only(
          topLeft: const Radius.circular(22),
          topRight: const Radius.circular(22),
          bottomLeft: Radius.circular(mine ? 22 : 6),
          bottomRight: Radius.circular(mine ? 6 : 22),
        ),
        boxShadow: const [BoxShadow(color: Color(0x14000000), blurRadius: 8, offset: Offset(0, 3))],
      ),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        if (hasImg) _photo('${m['i']}'),
        // catalogue enquiry: show the jewel picture instead of its long link
        if (parts.$2 != null)
          Padding(
            padding: const EdgeInsets.only(bottom: 6),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(14),
              child: Container(
                decoration: BoxDecoration(border: Border.all(color: C.gold, width: 1.4), borderRadius: BorderRadius.circular(14)),
                child: Image.network(parts.$2!, webHtmlElementStrategy: kIsWeb ? WebHtmlElementStrategy.prefer : WebHtmlElementStrategy.never, width: 220, fit: BoxFit.cover, errorBuilder: (_, __, ___) => const SizedBox.shrink()),
              ),
            ),
          ),
        if (!(hasImg && '${m['b']}' == '📷 படம்') && parts.$1.isNotEmpty)
          SelectableText(parts.$1, style: serif(18, color: mine ? Colors.white : C.ink, weight: FontWeight.w600, height: 1.45)),
      ]),
    );
    final time = Padding(
      padding: const EdgeInsets.only(top: 4, left: 4, right: 4),
      child: Row(mainAxisSize: MainAxisSize.min, children: [
        Text(_hm(_t(m)), style: sans(13, color: C.mute)),
        if (mine) ...[const SizedBox(width: 4), const Icon(Icons.done_all, size: 16, color: C.mute)],
      ]),
    );
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: mine
          ? Column(crossAxisAlignment: CrossAxisAlignment.end, children: [bubble, time])
          : Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Container(
                width: 58,
                height: 34,
                margin: const EdgeInsets.only(right: 8, top: 4),
                padding: const EdgeInsets.all(2),
                decoration: BoxDecoration(color: const Color(0xFFFFFBF2), borderRadius: BorderRadius.circular(10), border: Border.all(color: C.gold, width: 1.1)),
                child: Image.asset('assets/logo.png', fit: BoxFit.contain, filterQuality: FilterQuality.high),
              ),
              Flexible(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [bubble, time])),
            ]),
    );
  }

  Widget _photo(String path) {
    final u = _urls[path];
    return Padding(
      padding: const EdgeInsets.only(bottom: 4),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(10),
        child: u == null
            ? Container(width: 200, height: 150, color: const Color(0x22000000), alignment: Alignment.center, child: const Icon(Icons.image_outlined, color: Colors.white70))
            : GestureDetector(
                onTap: () => Navigator.of(context).push(MaterialPageRoute(
                    builder: (_) => Scaffold(
                          backgroundColor: Colors.black,
                          appBar: AppBar(backgroundColor: Colors.black, foregroundColor: Colors.white),
                          body: Center(child: InteractiveViewer(child: Image.network(u))),
                        ))),
                child: Image.network(u, webHtmlElementStrategy: kIsWeb ? WebHtmlElementStrategy.prefer : WebHtmlElementStrategy.never, width: 220, fit: BoxFit.cover, errorBuilder: (_, __, ___) => const SizedBox(width: 200, height: 60)),
              ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final items = <Widget>[
      // welcome note from the shop
      Align(
        alignment: Alignment.centerLeft,
        child: Container(
          margin: const EdgeInsets.only(bottom: 10),
          padding: const EdgeInsets.all(12),
          constraints: BoxConstraints(maxWidth: MediaQuery.of(context).size.width * .82),
          decoration: BoxDecoration(color: const Color(0xFFFFF7E0), borderRadius: BorderRadius.circular(16), border: Border.all(color: const Color(0xFFE7D49B))),
          child: Text('வணக்கம் ${Demo.firstName},\nசேமிப்புத் திட்டம், தவணை, நகைகள் தொடர்பான உங்கள் கேள்விகளை இங்கே கேட்கலாம். பதில் வந்ததும் அறிவிப்பு வரும்.\nஇந்த உரையாடல் உங்களுக்கும் கடைக்கும் மட்டுமே தெரியும்.',
              style: sans(13.5, color: const Color(0xFF5A4410), height: 1.6)),
        ),
      ),
    ];
    String? lastDay;
    for (final m in _msgs) {
      final d = _day(_t(m));
      if (d != lastDay) {
        lastDay = d;
        items.add(Center(
          child: Container(
            margin: const EdgeInsets.symmetric(vertical: 8),
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 2),
            decoration: BoxDecoration(color: C.ivory2, borderRadius: BorderRadius.circular(99)),
            child: Text(d, style: sans(12, color: C.mute)),
          ),
        ));
      }
      items.add(_bubble(m));
    }

    return Scaffold(
      // ONE header: back, small coin, shop name, reply-time line with a status dot
      appBar: AppBar(
        backgroundColor: C.ivory,
        surfaceTintColor: C.ivory,
        foregroundColor: C.navy,
        titleSpacing: 0,
        toolbarHeight: 76,
        leading: Padding(
          padding: const EdgeInsets.only(left: 8),
          child: Center(
            child: Material(
              color: C.navy,
              shape: const CircleBorder(),
              child: InkWell(
                customBorder: const CircleBorder(),
                onTap: () => Navigator.of(context).maybePop(),
                child: const SizedBox(width: 44, height: 44, child: Icon(Icons.arrow_back, color: Colors.white, size: 26)),
              ),
            ),
          ),
        ),
        leadingWidth: 60,
        title: Row(children: [
          // the shop's own logo (owner, 2026-12-22) — it already carries the shop name
          Image.asset('assets/logo.png', height: 46, filterQuality: FilterQuality.high),
          const SizedBox(width: 10),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [
              FittedBox(fit: BoxFit.scaleDown, alignment: Alignment.centerLeft, child: Text('புளியங்குடி', style: serif(15, color: C.navy, weight: FontWeight.w700))),
              const SizedBox(height: 3),
              Row(children: [
                Container(width: 10, height: 10, decoration: BoxDecoration(shape: BoxShape.circle, color: _afterHours ? C.mute : C.green)),
                const SizedBox(width: 6),
                Flexible(child: Text(_afterHours ? 'காலை 9 மணிக்கு பதில்' : 'விரைவில் பதில்', maxLines: 1, overflow: TextOverflow.ellipsis, style: sans(13, color: _afterHours ? C.mute : C.green, weight: FontWeight.w700))),
              ]),
            ]),
          ),
        ]),
        actions: [IconButton(tooltip: 'கடைக்கு அழை', onPressed: () => callShop(context), icon: const Icon(Icons.call, size: 26))],
        bottom: const PreferredSize(preferredSize: Size.fromHeight(1.4), child: ColoredBox(color: C.gold, child: SizedBox(height: 1.4, width: double.infinity))),
      ),
      body: Column(children: [
        Expanded(
          child: loading
              ? const Center(child: CircularProgressIndicator(color: C.navy))
              : RefreshIndicator(
                  color: C.navy,
                  onRefresh: () => _load(),
                  child: ListView(controller: _scroll, padding: const EdgeInsets.fromLTRB(12, 12, 12, 12), children: [
                    ...items,
                    if (err.isNotEmpty) Padding(padding: const EdgeInsets.only(top: 8), child: Text(err, textAlign: TextAlign.center, style: sans(13, color: C.red))),
                  ]),
                ),
        ),
        if (!loading && _msgs.isEmpty)
          SizedBox(
            height: 46,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 12),
              itemCount: _quick.length,
              separatorBuilder: (_, __) => const SizedBox(width: 8),
              itemBuilder: (_, i) => ActionChip(
                label: Text(_quick[i], style: sans(13, color: C.navy, weight: FontWeight.w600)),
                backgroundColor: C.paper,
                side: const BorderSide(color: C.line2),
                onPressed: () => setState(() => _in.text = _quick[i]),
              ),
            ),
          ),
        SafeArea(
          top: false,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(10, 6, 10, 10),
            child: Container(
              padding: const EdgeInsets.fromLTRB(6, 4, 4, 4),
              decoration: BoxDecoration(color: const Color(0xFFFFFBF2), borderRadius: BorderRadius.circular(36), border: Border.all(color: C.gold, width: 1.6), boxShadow: const [BoxShadow(color: Color(0x14000000), blurRadius: 10, offset: Offset(0, 3))]),
              child: Row(crossAxisAlignment: CrossAxisAlignment.center, children: [
                IconButton(tooltip: 'படம் அனுப்ப', onPressed: sending ? null : _pickPhoto, icon: const Icon(Icons.image_outlined, color: C.navy, size: 30)),
                Container(width: 1.4, height: 30, color: C.gold),
                Expanded(
                  child: TextField(
                    controller: _in,
                    minLines: 1,
                    maxLines: 5,
                    maxLength: 1000,
                    textCapitalization: TextCapitalization.sentences,
                    style: sans(17),
                    decoration: InputDecoration(
                      counterText: '',
                      hintText: 'செய்தி எழுதுங்கள்…',
                      hintStyle: sans(17, color: C.mute),
                      filled: false,
                      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
                      border: InputBorder.none,
                      enabledBorder: InputBorder.none,
                      focusedBorder: InputBorder.none,
                    ),
                  ),
                ),
                SizedBox(
                  width: 56,
                  height: 56,
                  child: IconButton.filled(
                    tooltip: 'அனுப்பு',
                    onPressed: sending ? null : _send,
                    style: IconButton.styleFrom(backgroundColor: C.navy, disabledBackgroundColor: C.mute),
                    icon: sending
                        ? const SizedBox(width: 22, height: 22, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                        : const Icon(Icons.send_rounded, color: Colors.white, size: 26),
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

/// Entry tile used on Home / Account: "எங்களிடம் கேளுங்கள்" with unread badge.
class ChatEntry extends StatelessWidget {
  const ChatEntry({super.key});
  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<int>(
      valueListenable: chatUnread,
      builder: (context, n, _) => Material(
        color: C.paper,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18), side: const BorderSide(color: C.line2)),
        child: InkWell(
          borderRadius: BorderRadius.circular(18),
          onTap: () => openChat(context),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(14, 14, 10, 14),
            child: Row(children: [
              Container(
                width: 46,
                height: 46,
                decoration: const BoxDecoration(color: Color(0xFFF6EAD0), shape: BoxShape.circle),
                child: Badge(isLabelVisible: n > 0, label: Text('$n'), backgroundColor: C.red, child: const Icon(Icons.forum_outlined, color: C.navy)),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text('எங்களிடம் கேளுங்கள்', style: sans(15.5, color: C.ink, weight: FontWeight.w700)),
                  Text(n > 0 ? 'கடையிலிருந்து $n புது பதில்' : 'உங்கள் கேள்விகளுக்கு கடையே நேரடியாகப் பதில் அளிக்கும்', style: sans(13, color: n > 0 ? C.navy : C.mute, weight: n > 0 ? FontWeight.w600 : FontWeight.w400)),
                ]),
              ),
              const Icon(Icons.chevron_right, color: C.mute),
            ]),
          ),
        ),
      ),
    );
  }
}

/// Floating round chat button on the home screen, with the unread-reply count.
class ChatFab extends StatelessWidget {
  const ChatFab({super.key});
  @override
  Widget build(BuildContext context) => ValueListenableBuilder<int>(
        valueListenable: chatUnread,
        builder: (context, n, _) => Semantics(
          button: true,
          label: n > 0 ? 'எங்களிடம் கேளுங்கள் · $n புது பதில்' : 'எங்களிடம் கேளுங்கள்',
          child: Badge(
            isLabelVisible: n > 0,
            label: Text('$n'),
            backgroundColor: C.red,
            offset: const Offset(-4, 4),
            child: FloatingActionButton(
              heroTag: 'chatFab',
              tooltip: 'எங்களிடம் கேளுங்கள்',
              backgroundColor: C.navy,
              foregroundColor: Colors.white,
              elevation: 6,
              mini: false,
              shape: const CircleBorder(side: BorderSide(color: C.gold, width: 1.5)),
              onPressed: () {
                tapFeel();
                openChat(context);
              },
              child: const Icon(Icons.forum_rounded, size: 26),
            ),
          ),
        ),
      );
}

/// கணக்கை நீக்க கோரிக்கை — sent inside the app as a chat message to the shop (no WhatsApp).
/// The shop sees it under "கேள்விகள்" and replies in the same chat.
Future<void> requestAccountDeletion(BuildContext context) async {
  tapFeel();
  if (!app.loggedIn) {
    showNote(context, 'கோரிக்கை அனுப்ப mPIN மூலம் உள்நுழையவும்');
    openPassbookLogin(context);
    return;
  }
  const reasons = ['இனி App பயன்படுத்தவில்லை', 'திட்டம் முடிந்தது', 'தகவல் பாதுகாப்பு', 'வேறு காரணம்'];
  String? reason;
  bool busy = false;
  final sent = await showModalBottomSheet<bool>(
    context: context,
    backgroundColor: C.ivory,
    isScrollControlled: true,
    shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
    builder: (ctx) => StatefulBuilder(
      builder: (ctx, set) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 18, 20, 16),
          child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            Text('கணக்கை நீக்க கோரிக்கை', style: serif(20)),
            const SizedBox(height: 8),
            Text('உங்கள் கோரிக்கை App வழியாகவே கடைக்குச் செல்லும். கடை உங்களைத் தொடர்பு கொண்டு உறுதி செய்யும்; பதில் "எங்களிடம் கேளுங்கள்" பகுதியில் வரும்.',
                style: sans(13.5, color: C.mute, height: 1.6)),
            const SizedBox(height: 14),
            Text('காரணம் (விருப்பம்)', style: sans(13, weight: FontWeight.w700)),
            const SizedBox(height: 8),
            Wrap(spacing: 8, runSpacing: 8, children: [
              for (final r in reasons)
                ChoiceChip(
                  label: Text(r, style: sans(13, color: reason == r ? Colors.white : C.ink)),
                  selected: reason == r,
                  selectedColor: C.navy,
                  backgroundColor: C.paper,
                  side: BorderSide(color: reason == r ? C.navy : C.line2),
                  showCheckmark: false,
                  onSelected: (_) => set(() => reason = reason == r ? null : r),
                ),
            ]),
            const SizedBox(height: 18),
            SizedBox(
              height: 50,
              child: ElevatedButton(
                onPressed: busy
                    ? null
                    : () async {
                        set(() => busy = true);
                        final body = '🗑 கணக்கை நீக்க கோரிக்கை\nபெயர்: ${Demo.name}${Demo.member.isNotEmpty ? ' · உறுப்பினர் எண்: ${Demo.member}' : ''}\nதிட்டம்: ${Demo.scheme}${reason != null ? '\nகாரணம்: $reason' : ''}';
                        bool ok = false;
                        try {
                          final d = await Api.rpc('gold_chat_send', {'p_mobile': app.mobile, 'p_pin': app.pin, 'p_body': body});
                          ok = d is Map && d['ok'] == true;
                        } catch (_) {}
                        if (ok) {
                          // tell the shop's phones (same push as a new question)
                          unawaited(http
                              .post(Uri.parse('${Api.url}/functions/v1/push'),
                                  headers: {'apikey': Api.anon, 'Authorization': 'Bearer ${Api.anon}', 'Content-Type': 'application/json'},
                                  body: jsonEncode({'action': 'chat_ask', 'mobile': app.mobile, 'pin': app.pin}))
                              .then((_) {}, onError: (_) {}));
                        }
                        if (ctx.mounted) Navigator.of(ctx).pop(ok);
                      },
                style: ElevatedButton.styleFrom(
                  backgroundColor: C.red,
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                ),
                child: busy
                    ? const SizedBox(width: 22, height: 22, child: CircularProgressIndicator(strokeWidth: 2.4, color: Colors.white))
                    : Text('கோரிக்கை அனுப்பு', style: sans(15.5, color: Colors.white, weight: FontWeight.w700)),
              ),
            ),
            const SizedBox(height: 8),
            TextButton(onPressed: () => Navigator.of(ctx).pop(), child: Text('வேண்டாம்', style: sans(14.5, color: C.navy, weight: FontWeight.w600))),
          ]),
        ),
      ),
    ),
  );
  if (!context.mounted || sent == null) return;
  if (sent) {
    showNote(context, 'கோரிக்கை அனுப்பப்பட்டது. கடையின் பதில் இங்கே வரும்.');
    Navigator.of(context).push(MaterialPageRoute(builder: (_) => const ChatPage()));
  } else {
    showNote(context, 'அனுப்ப இயலவில்லை. மீண்டும் முயற்சிக்கவும்.');
  }
}

/// Catalogue / story / scheme enquiries go to the shop inside the app (chat + push to staff phones),
/// not to WhatsApp. Shows the photo and an editable message first.
/// Not logged in → choose: log in, or WhatsApp as before.
final _slidesImg = RegExp(r'https://\S+/storage/v1/object/public/slides/\S+');

/// Splits a chat body into (text without the catalogue picture link, picture URL or null).
(String, String?) chatBodyParts(String body) {
  final m = _slidesImg.firstMatch(body);
  if (m == null) return (body, null);
  return (body.replaceFirst(m.group(0)!, '').trim(), m.group(0));
}

Future<void> askShop(BuildContext context, {required String message, String? imageUrl, String? whatsAppText}) async {
  tapFeel();
  if (!app.loggedIn) {
    final go = await showModalBottomSheet<String>(
      context: context,
      backgroundColor: C.ivory,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 18, 20, 14),
          child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            Text('எங்களிடம் கேளுங்கள்', style: serif(20)),
            const SizedBox(height: 6),
            Text('Passbook-ல் உள்நுழைந்தால் App-லேயே கேட்கலாம்; கடையின் பதில் இங்கே அறிவிப்பாக வரும்.', style: sans(13.5, color: C.mute, height: 1.6)),
            const SizedBox(height: 16),
            PrimaryButton('உள்நுழைந்து App-ல் கேட்க', icon: Icons.lock_open_rounded, onTap: () => Navigator.pop(ctx, 'login')),
            const SizedBox(height: 8),
            OutlineBtn('WhatsApp-ல் கேட்க', icon: Icons.chat_outlined, onTap: () => Navigator.pop(ctx, 'wa')),
          ]),
        ),
      ),
    );
    if (!context.mounted) return;
    if (go == 'login') openPassbookLogin(context);
    if (go == 'wa') whatsApp(context, whatsAppText ?? '$message${imageUrl != null ? '\n$imageUrl' : ''}');
    return;
  }
  final ctl = TextEditingController(text: message);
  bool busy = false;
  final ok = await showModalBottomSheet<bool>(
    context: context,
    backgroundColor: C.ivory,
    isScrollControlled: true,
    shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
    builder: (ctx) => StatefulBuilder(
      builder: (ctx, set) => Padding(
        padding: EdgeInsets.only(bottom: MediaQuery.of(ctx).viewInsets.bottom),
        child: SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 18, 20, 14),
            child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              Row(children: [
                if (imageUrl != null)
                  ClipRRect(
                    borderRadius: BorderRadius.circular(12),
                    child: Image.network(imageUrl, webHtmlElementStrategy: kIsWeb ? WebHtmlElementStrategy.prefer : WebHtmlElementStrategy.never, width: 64, height: 64, fit: BoxFit.cover, errorBuilder: (_, __, ___) => const SizedBox(width: 64, height: 64)),
                  ),
                if (imageUrl != null) const SizedBox(width: 12),
                Expanded(child: Text('எங்களிடம் கேளுங்கள்', style: serif(20))),
              ]),
              const SizedBox(height: 12),
              TextField(
                controller: ctl,
                minLines: 2,
                maxLines: 5,
                maxLength: 600,
                style: sans(15),
                decoration: InputDecoration(
                  filled: true,
                  fillColor: C.paper,
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: const BorderSide(color: C.line2)),
                  enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: const BorderSide(color: C.line2)),
                ),
              ),
              Text('கடையின் பதில் "எங்களிடம் கேளுங்கள்" பகுதியில் வரும்; அறிவிப்பும் வரும்.', style: sans(12.5, color: C.mute, height: 1.5)),
              const SizedBox(height: 12),
              PrimaryButton(busy ? 'அனுப்புகிறது…' : 'அனுப்பு', icon: Icons.send_rounded, onTap: () async {
                if (busy || ctl.text.trim().isEmpty) return;
                set(() => busy = true);
                final body = '${ctl.text.trim()}${imageUrl != null ? '\n$imageUrl' : ''}';
                bool sent = false;
                try {
                  final d = await Api.rpc('gold_chat_send', {'p_mobile': app.mobile, 'p_pin': app.pin, 'p_body': body});
                  sent = d is Map && d['ok'] == true;
                } catch (_) {}
                if (sent) {
                  unawaited(http
                      .post(Uri.parse('${Api.url}/functions/v1/push'),
                          headers: {'apikey': Api.anon, 'Authorization': 'Bearer ${Api.anon}', 'Content-Type': 'application/json'},
                          body: jsonEncode({'action': 'chat_ask', 'mobile': app.mobile, 'pin': app.pin}))
                      .then((_) {}, onError: (_) {}));
                }
                if (ctx.mounted) Navigator.of(ctx).pop(sent);
              }),
            ]),
          ),
        ),
      ),
    ),
  );
  if (!context.mounted || ok == null) return;
  if (ok) {
    showNote(context, 'கேள்வி கடைக்கு அனுப்பப்பட்டது. பதில் வந்ததும் அறிவிப்பு வரும்.');
    Navigator.of(context).push(MaterialPageRoute(builder: (_) => const ChatPage()));
  } else {
    showNote(context, 'அனுப்ப இயலவில்லை. மீண்டும் முயற்சிக்கவும்.');
  }
}
