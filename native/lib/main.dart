import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';

import 'api.dart';
import 'bio.dart';
import 'data.dart';
import 'login.dart';
import 'notify.dart';
import 'onboard.dart';
import 'webpush.dart';
import 'usage.dart';
import 'ui.dart';

const _taMon = ['ஜன.', 'பிப்.', 'மார்.', 'ஏப்.', 'மே', 'ஜூன்', 'ஜூலை', 'ஆக.', 'செப்.', 'அக்.', 'நவ.', 'டிச.'];
const _taMonLong = ['ஜனவரி', 'பிப்ரவரி', 'மார்ச்', 'ஏப்ரல்', 'மே', 'ஜூன்', 'ஜூலை', 'ஆகஸ்ட்', 'செப்டம்பர்', 'அக்டோபர்', 'நவம்பர்', 'டிசம்பர்'];
String taDate(String iso) {
  final d = DateTime.tryParse(iso.length >= 10 ? iso.substring(0, 10) : iso);
  return d == null ? iso : '${d.day} ${_taMon[d.month - 1]} ${d.year}';
}

String taMonth(int m) => _taMon[(m - 1) % 12];

DateTime nowIst() => DateTime.now().toUtc().add(const Duration(hours: 5, minutes: 30));

/// Live values (from Supabase) with the old Demo names, so screens stay simple.
class Demo {
  static Map<String, dynamic> get _pb => app.demoPb ?? app.pb ?? const {};
  static Map<String, dynamic> get _rt => app.rate ?? const {};
  static String get name => (_pb['name'] ?? '').toString().trim().isEmpty ? 'வாடிக்கையாளர்' : _pb['name'].toString().trim();
  static String get firstName => name.split(RegExp(r'\s+')).first;
  static String get member => ((_pb['refer'] is Map) ? (_pb['refer']['code'] ?? '') : '').toString();
  static Map get _ref => (_pb['refer'] is Map) ? _pb['refer'] as Map : const {};
  static int _ri(String k) => (num.tryParse('${_ref[k] ?? 0}') ?? 0).toInt();
  /// Referral reward (5% of each friend's first instalment, owner rule 10 Nov 2026).
  static int get refCount => _ri('count');
  static int get refEarned => _ri('earned');
  static int get refGiven => _ri('given');
  static int get refPending => _ri('pending');
  static String get refPct {
    final p = num.tryParse('${_ref['pct'] ?? 5}') ?? 5;
    return p == p.roundToDouble() ? '${p.toInt()}' : '$p';
  }
  static String get schemeKey => (_pb['scheme'] ?? '').toString();
  static String get scheme => app.schemeName(schemeKey);
  static int get months => app.schemeMonths(schemeKey);
  static bool get silver => app.schemeSilver(schemeKey);
  static bool get grams => app.schemeGrams(schemeKey);
  static bool get fixed => app.schemeFixed(schemeKey);
  static List<Map<String, dynamic>> get _ps =>
      ((_pb['payments'] as List?) ?? const []).map((e) => Map<String, dynamic>.from(e as Map)).toList();
  /// newest first: [number, date, amount, grams, gold rate that day, month label, short month label]
  static List<List<Object>> get payments {
    final p = _ps;
    final s = startDate;
    // silver: many payments a month → number by month (1…11) and count each payment inside the month (வரவு 1, 2 …)
    final mNo = <int>[], eNo = <int>[], mCnt = <String, int>{}, order = <String>[];
    for (final x in p) {
      final m = (x['on'] ?? '').toString().padRight(7).substring(0, 7);
      if (!order.contains(m)) order.add(m);
      mCnt[m] = (mCnt[m] ?? 0) + 1;
      mNo.add(order.indexOf(m) + 1);
      eNo.add(mCnt[m]!);
    }
    String mk(int i) => (p[i]['on'] ?? '').toString().padRight(7).substring(0, 7);
    return [
      for (var i = p.length - 1; i >= 0; i--)
        [
          silver ? '${mNo[i]}' : '${i + 1}',
          taDate((p[i]['on'] ?? '').toString()),
          (num.tryParse('${p[i]['amount']}') ?? 0).round(),
          (num.tryParse('${p[i]['grams'] ?? 0}') ?? 0).toDouble(),
          (num.tryParse('${p[i]['rate'] ?? 0}') ?? 0).toDouble(),
          _payMonth(p[i], i, s),
          _payMonth(p[i], i, s, short: true),
          eNo[i], // [7] silver: payment number inside its month
          mCnt[mk(i)] ?? 1, // [8] silver: payments in that month
        ]
    ];
  }

  /// Instalment n belongs to start month + (n-1); silver (many per month) uses the payment's own month.
  static String _payMonth(Map<String, dynamic> p, int i, DateTime? s, {bool short = false}) {
    DateTime? d;
    if (!silver && s != null) {
      d = DateTime(s.year, s.month + i);
    } else {
      d = DateTime.tryParse((p['on'] ?? '').toString());
    }
    return d == null ? '' : '${short ? _taMon[d.month - 1] : _taMonLong[d.month - 1]} ${d.year}';
  }

  static DateTime? get startDate => DateTime.tryParse((_pb['start'] ?? '').toString());
  static String get startText => startDate == null ? '—' : taDate(startDate!.toIso8601String());

  /// Average gold rate across instalments that have grams (gram schemes only).
  static double get avgRate {
    double a = 0, g = 0;
    for (final p in _ps) {
      final gr = (num.tryParse('${p['grams'] ?? 0}') ?? 0).toDouble();
      if (gr <= 0) continue;
      g += gr;
      a += (num.tryParse('${p['amount']}') ?? 0).toDouble();
    }
    return g > 0 ? a / g : 0;
  }

  /// Month index (0-based) of today within the scheme.
  static int get currentIndex {
    final s = startDate;
    if (s == null) return -1;
    final n = nowIst();
    return (n.year - s.year) * 12 + n.month - s.month;
  }

  static Set<String> get _months => _ps.map((e) => (e['on'] ?? '').toString().padRight(7).substring(0, 7)).toSet();
  static String get _cur => nowIst().toIso8601String().substring(0, 7);
  static int get paidCount => silver ? _months.length : _ps.length;
  static bool get paidThisMonth => _months.contains(_cur);
  /// Amount saved in the current month (silver can pay many times a month).
  static int get thisMonthTotal => _ps
      .where((p) => (p['on'] ?? '').toString().startsWith(_cur))
      .fold(0, (s, p) => s + (num.tryParse('${p['amount']}') ?? 0).round());
  static int get total => _ps.fold(0, (s, p) => s + (num.tryParse('${p['amount']}') ?? 0).round());
  static double get gramsTotal => _ps.fold(0.0, (s, p) => s + (num.tryParse('${p['grams'] ?? 0}') ?? 0).toDouble());
  static int get monthly {
    final p = _ps;
    if (fixed && p.isNotEmpty) return (num.tryParse('${p.first['amount']}') ?? 0).round();
    final m = (num.tryParse('${_pb['monthly_amount'] ?? 0}') ?? 0).round();
    if (m > 0) return m;
    return p.isNotEmpty ? (num.tryParse('${p.last['amount']}') ?? 0).round() : (silver ? 100 : 1000);
  }

  static String get buyMonth {
    final s = DateTime.tryParse((_pb['start'] ?? '').toString());
    if (s == null) return '—';
    final d = DateTime(s.year, s.month + months);
    return '${_taMonLong[d.month - 1]} ${d.year}';
  }

  /// Every installment paid (silver keeps saving monthly).
  /// Account closed by the shop (2026-11-28): redeemed / refunded / nominee. No more payments.
  static String get status => '${_pb['status'] ?? 'active'}';
  static bool get closed => status != 'active' && status.isNotEmpty && status != 'null';
  static String get closeTitle => switch (status) {
        'redeemed' => 'திட்டம் நிறைவு · நகை வாங்கப்பட்டது',
        'refunded' => 'திட்டம் நிறைவு · தொகை திருப்பித் தரப்பட்டது',
        'nominee' => 'திட்டம் நிறைவு · Nominee-க்கு வழங்கப்பட்டது',
        _ => 'திட்டம் நிறைவு',
      };
  static String get closedOn => taDate('${_pb['closed_on'] ?? ''}');
  static bool get schemeDone => closed || ((months - paidCount) <= 0 && !(silver && paidThisMonth));
  static bool get canPay => !closed && !schemeDone && (!paidThisMonth || silver);

  /// Short month name for each installment, from the start date.
  static List<String> get monthLabels {
    final s = DateTime.tryParse((_pb['start'] ?? '').toString());
    if (s == null) return const [];
    return [for (var i = 0; i < months; i++) taMonth(s.month + i)];
  }

  static String get dueText {
    final n = nowIst();
    final d = DateTime(n.year, n.month + (paidThisMonth ? 1 : 0), 7);
    return '${d.day} ${_taMon[d.month - 1]} ${d.year}-க்குள்';
  }

  static int get gold22 => (num.tryParse('${_rt['rate22'] ?? 0}') ?? 0).round();
  static int get goldChange => _rt['prev_rate22'] == null ? 0 : gold22 - (num.tryParse('${_rt['prev_rate22']}') ?? gold22).round();
  static double get silverRate => (num.tryParse('${_rt['silver'] ?? 0}') ?? 0).toDouble();
  static double get silverChange => _rt['prev_silver'] == null ? 0 : silverRate - (num.tryParse('${_rt['prev_silver']}') ?? silverRate).toDouble();
  /// True only when the shop has entered the rate for today's IST date.
  static bool get rateIsToday {
    final u = '${_rt['updated_on'] ?? ''}';
    if (u.length < 10) return false;
    final today = DateTime.now().toUtc().add(const Duration(hours: 5, minutes: 30)).toIso8601String().substring(0, 10);
    return u.substring(0, 10) == today;
  }

  /// "12 நவ." (no year) of the shown rate, for the small date chip.
  static String get rateDay {
    final u = '${_rt['updated_on'] ?? ''}';
    if (u.length < 10) return '';
    final p = taDate(u).split(' ');
    return p.length >= 2 ? '${p[0]} ${p[1]}' : taDate(u);
  }

  static String get rateStamp => _rt['updated_on'] == null
      ? (app.rateError ? 'விலை தற்போது கிடைக்கவில்லை' : 'இன்றைய விலை வருகிறது…')
      : (rateIsToday ? 'இன்றைய விலை · ${taDate(_rt['updated_on'].toString())}' : 'கடைசி விலை · ${taDate(_rt['updated_on'].toString())} · இன்றைய விலை இன்னும் பதிவாகவில்லை');
}

/// App state: live rate / notices / schemes for everyone, passbook after mPIN login.
class AppState extends ChangeNotifier {
  String mobile = '';
  String pin = '';
  bool loggedIn = false;
  bool haptics = true;
  Map<String, dynamic>? pb;
  /// Sample passbook for the hidden preview screen only (never saved, never sent).
  Map<String, dynamic>? demoPb;
  void setDemo(Map<String, dynamic>? d) {
    demoPb = d;
    notifyListeners();
  }
  Map<String, dynamic>? rate;
  bool rateError = false;
  List<Map<String, dynamic>> notices = [];
  List<Map<String, dynamic>> stories = [];
  List<Map<String, dynamic>> cats = [];
  bool noticesLoaded = false;
  List<Scheme> schemes = List.of(offlineSchemes);

  Scheme? _s(String k) {
    for (final s in schemes) {
      if (s.key == k) return s;
    }
    return null;
  }

  String schemeName(String k) => _s(k)?.name ?? k;
  int schemeMonths(String k) => _s(k)?.months ?? 11;
  bool schemeSilver(String k) => _s(k)?.silver ?? false;
  bool schemeGrams(String k) => _s(k)?.grams ?? (k == 'kubera');
  bool schemeFixed(String k) => _s(k)?.fixed ?? (k == 'kubera');

  /// true when the first public load could not reach the server at all (no internet)
  bool offline = false;
  Timer? _retry;

  Future<void> loadPublic() async {
    try {
      rate = await Api.rate();
      rateError = rate == null;
      offline = false;
    } catch (_) {
      rateError = true;
      offline = rate == null && cats.isEmpty;
    }
    notifyListeners();
    // "இணைப்பு வந்ததும் தானாக ஏற்றும்": try again every 8 s while offline
    _retry?.cancel();
    if (offline) _retry = Timer(const Duration(seconds: 8), loadPublic);
    try {
      notices = await Api.notices();
      noticesLoaded = true;
    } catch (_) {}
    notifyListeners();
    try {
      final ex = await Api.extraSchemes();
      schemes = [...baseSchemes, ...ex.map(Scheme.fromDb)];
    } catch (_) {}
    notifyListeners();
    try {
      final r = await Future.wait([Api.whatsNew(), Api.categories()]);
      stories = r[0].where((x) => '${x['image_url'] ?? ''}'.startsWith('http')).toList();
      cats = r[1].where((x) => '${x['image_url'] ?? ''}'.startsWith('http')).toList();
    } catch (_) {}
    notifyListeners();
  }

  void login(String m, String p, Map<String, dynamic> data) {
    mobile = m;
    pin = p;
    pb = data;
    loggedIn = true;
    notifyListeners();
    _syncNotify();
    Notify.linkFcm(mobile: m, pin: p);
    webPushLink(m, p);
  }

  void _syncNotify() {
    try {
      Notify.saveAccount(paidThisMonth: Demo.paidThisMonth, done: Demo.paidCount >= Demo.months, silver: Demo.silver, firstName: Demo.firstName);
    } catch (_) {}
  }

  Future<void> refreshPassbook() async {
    if (!loggedIn) return;
    try {
      final d = await Api.login(mobile, pin);
      if (d != null && d['name'] != null && d['wrong'] != true && d['locked'] != true && d['locked_otp'] != true) {
        pb = d;
        notifyListeners();
        _syncNotify();
      }
    } catch (_) {}
  }

  void logout() {
    Bio.disable();
    loggedIn = false;
    pin = '';
    pb = null;
    notifyListeners();
  }
}

final app = AppState();

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  // 2026-12-21: Tamil text showed as boxes for a moment at start — the first frames were drawn
  // before the Noto Tamil fonts finished loading. Load every weight we use first (bundled asset
  // files, so this is quick); never wait more than 5 s so a slow phone still opens.
  // 2026-12-22: the fonts now ship inside the app (assets/google_fonts/); never wait for the internet for them.
  GoogleFonts.config.allowRuntimeFetching = false;
  try {
    await GoogleFonts.pendingFonts([
      for (final w in const [FontWeight.w400, FontWeight.w500, FontWeight.w600, FontWeight.w700]) ...[
        GoogleFonts.notoSansTamil(fontWeight: w),
        GoogleFonts.notoSerifTamil(fontWeight: w),
      ],
    ]).timeout(const Duration(seconds: 5));
  } catch (_) {}
  SystemChrome.setPreferredOrientations([DeviceOrientation.portraitUp]);
  SystemChrome.setSystemUIOverlayStyle(const SystemUiOverlayStyle(
    statusBarColor: C.navy,
    statusBarIconBrightness: Brightness.light,
    statusBarBrightness: Brightness.dark,
    systemNavigationBarColor: C.ivory,
    systemNavigationBarIconBrightness: Brightness.dark,
  ));
  app.loadPublic();
  runApp(const StmApp());
  WidgetsBinding.instance.addPostFrameCallback((_) {
    Notify.start();
    Usage.start();
  });
}

class StmApp extends StatelessWidget {
  const StmApp({super.key});
  @override
  Widget build(BuildContext context) {
    final base = ThemeData(
      useMaterial3: true,
      colorScheme: ColorScheme.fromSeed(seedColor: C.navy, primary: C.navy, surface: C.ivory),
      fontFamily: kFont,
      scaffoldBackgroundColor: Colors.transparent, // ivory picture comes from IvoryPageTransitions
      appBarTheme: const AppBarTheme(centerTitle: false, backgroundColor: C.page, surfaceTintColor: C.page, foregroundColor: C.navy, elevation: 0, scrolledUnderElevation: 0),
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        backgroundColor: C.navy2,
        contentTextStyle: sans(15.5, color: C.lemon, weight: FontWeight.w700),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        insetPadding: const EdgeInsets.fromLTRB(14, 0, 14, 14),
      ),
      switchTheme: SwitchThemeData(
        thumbColor: WidgetStateProperty.resolveWith((s) => s.contains(WidgetState.disabled) ? const Color(0xFFF4F0EA) : Colors.white),
        trackColor: WidgetStateProperty.resolveWith((s) {
          if (s.contains(WidgetState.disabled)) return kDisabledBg;
          return s.contains(WidgetState.selected) ? C.navy : const Color(0xFFE8DCCB);
        }),
        trackOutlineColor: WidgetStateProperty.all(Colors.transparent),
        overlayColor: WidgetStateProperty.all(C.navy.withValues(alpha: .08)),
        thumbIcon: WidgetStateProperty.all(null),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: C.navy,
          disabledForegroundColor: kDisabledFg,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(kBtnRadius)),
          textStyle: const TextStyle(fontWeight: FontWeight.w700),
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: C.navy,
          foregroundColor: Colors.white,
          disabledBackgroundColor: kDisabledBg,
          disabledForegroundColor: kDisabledFg,
          minimumSize: const Size(0, kBtnHeight),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(kBtnRadius)),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: C.navy,
          backgroundColor: C.paper,
          disabledForegroundColor: kDisabledFg,
          side: const BorderSide(color: C.line2, width: 1.2),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(kBtnRadius)),
        ),
      ),
      pageTransitionsTheme: PageTransitionsTheme(builders: {
        TargetPlatform.android: IvoryPageTransitions(),
        TargetPlatform.iOS: IvoryPageTransitions(),
      }),
    );
    return MaterialApp(
      title: 'சுப்புலட்சுமி தங்க மாளிகை',
      debugShowCheckedModeBanner: false,
      theme: base.copyWith(textTheme: base.textTheme.apply(fontFamily: kFont, bodyColor: C.ink, displayColor: C.navy)),
      home: const Boot(),
      // Phones differ: Samsung / vivo "font size" settings can make Tamil text 1.3–1.6x bigger and
      // break layouts. Keep the user's choice but within a range the screens are designed for.
      builder: (context, child) {
        final mq = MediaQuery.of(context);
        final scale = mq.textScaler.scale(14) / 14;
        final inner = MediaQuery(
          data: mq.copyWith(textScaler: TextScaler.linear(scale.clamp(0.9, 1.15).toDouble())),
          child: child ?? const SizedBox.shrink(),
        );
        // Website on a computer / tablet: show the app as a phone-width column in the middle
        // (the screens are designed for phones), on a soft ivory backdrop with the shop name.
        const maxW = 480.0;
        if (mq.size.width <= maxW + 80) return inner;
        return ColoredBox(
          color: const Color(0xFFEFE6D6),
          child: Center(
            child: Container(
              width: maxW,
              decoration: const BoxDecoration(boxShadow: [BoxShadow(color: Color(0x264A0D18), blurRadius: 40, offset: Offset(0, 10))]),
              child: MediaQuery(
                data: mq.copyWith(
                  size: Size(maxW, mq.size.height),
                  textScaler: TextScaler.linear(scale.clamp(0.9, 1.15).toDouble()),
                ),
                child: ClipRect(child: child ?? const SizedBox.shrink()),
              ),
            ),
          ),
        );
      },
    );
  }
}
