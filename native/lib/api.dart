import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

/// Live Supabase access — the SAME public (anon) key the website uses.
/// Everything sensitive goes through the same RPCs as the website (mobile + mPIN checked in the database).
/// No service key, no direct table access to customers / payments.
class Api {
  static const url = 'https://efvcsxgzxkfcqjhgvniz.supabase.co';
  static const anon =
      'eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJpc3MiOiJzdXBhYmFzZSIsInJlZiI6ImVmdmNzeGd6eGtmY3FqaGd2bml6Iiwicm9sZSI6ImFub24iLCJpYXQiOjE3NzkwMTM3NTQsImV4cCI6MjA5NDU4OTc1NH0.b_y6Hm61BVbDJmERAF_CEGcPIEZi51xL2SgAqZJlqI4';
  static const site = 'https://subbulakshmithangamaaligai.com';
  static final _h = {'apikey': anon, 'Authorization': 'Bearer $anon', 'Content-Type': 'application/json'};
  static const _t = Duration(seconds: 15);

  // 2026-12-23: every public list (rate, categories, stories, banners, shop photos, notices, schemes …) is kept
  // on the phone after each good fetch. No signal (bus, travel) or a very weak one → the last saved copy is shown
  // instead of empty sections. (Photos themselves are kept by the service worker.)
  static SharedPreferences? _sp;
  static Future<SharedPreferences?> _prefs() async {
    try {
      return _sp ??= await SharedPreferences.getInstance();
    } catch (_) {
      return null;
    }
  }

  static Future<dynamic> _get(String path) async {
    final sp = await _prefs();
    final key = 'api:$path';
    final saved = sp?.getString(key);
    try {
      // with a saved copy in hand, don't keep the customer waiting 15 s on a dead signal
      final r = await http.get(Uri.parse('$url/rest/v1/$path'), headers: _h).timeout(saved != null ? const Duration(seconds: 7) : _t);
      if (r.statusCode >= 300) throw ApiError(r.statusCode, r.body);
      final body = utf8.decode(r.bodyBytes);
      final d = jsonDecode(body);
      if (body.length < 200000) {
        try {
          await sp?.setString(key, body);
        } catch (_) {}
      }
      return d;
    } catch (e) {
      if (saved != null) return jsonDecode(saved);
      rethrow;
    }
  }

  static Future<dynamic> rpc(String fn, Map<String, dynamic> body) async {
    final r = await http.post(Uri.parse('$url/rest/v1/rpc/$fn'), headers: _h, body: jsonEncode(body)).timeout(_t);
    if (r.statusCode >= 300) throw ApiError(r.statusCode, r.body);
    final s = utf8.decode(r.bodyBytes);
    return s.isEmpty ? null : jsonDecode(s);
  }

  static Future<Map<String, dynamic>?> rate() async {
    final d = await _get('gold_rate?select=*&id=eq.1&limit=1');
    return (d is List && d.isNotEmpty) ? Map<String, dynamic>.from(d.first) : null;
  }

  static Future<List<Map<String, dynamic>>> history(int days) async {
    final since = DateTime.now().subtract(Duration(days: days)).toIso8601String().substring(0, 10);
    final d = await _get('gold_rate_history?select=day,rate22,silver&day=gte.$since&order=day.asc');
    return (d as List).map((e) => Map<String, dynamic>.from(e)).toList();
  }

  static Future<List<Map<String, dynamic>>> notices() async {
    final d = await _get('gold_notices?select=*&order=created_at.desc&limit=30');
    return (d as List).map((e) => Map<String, dynamic>.from(e)).toList();
  }

  /// Opening poster — same gold_popup rows the website uses (staff panel → Poster).
  static Future<List<Map<String, dynamic>>> popups() async {
    final d = await _get('gold_popup?select=id,image_url,link,starts_on,ends_on&active=eq.true&order=created_at.desc&limit=5');
    return (d as List).map((e) => Map<String, dynamic>.from(e)).toList();
  }

  /// "புதுசு என்ன" stories (staff panel → அறிவிப்பு → புதுசு என்ன). RLS shows only active / not expired rows.
  static Future<List<Map<String, dynamic>>> whatsNew() async {
    final d = await _get('gold_whatsnew?select=id,title,image_url,body,btn_label,btn_link&order=sort.asc,created_at.desc&limit=60');
    final l = (d as List).map((e) => Map<String, dynamic>.from(e)).toList();
    // photos with the same name sit together → one circle per collection (first appearance keeps its place)
    final order = <String>[];
    final by = <String, List<Map<String, dynamic>>>{};
    for (final s in l) {
      final k = '${s['title'] ?? ''}'.trim().toLowerCase();
      if (!by.containsKey(k)) order.add(k);
      (by[k] ??= []).add(s);
    }
    return [for (final k in order) ...by[k]!];
  }

  /// Home banners (staff panel → Banner படங்கள் (Home)) — same gold_banners rows the website shows.
  static Future<List<String>> banners() async {
    final d = await _get('gold_banners?select=pos,image_url&order=pos.asc');
    return (d as List).map((e) => '${e['image_url'] ?? ''}').where((u) => u.startsWith('http')).toList();
  }

  /// Shop photos (staff panel → கடை புகைப்படம்): keys shop, shop2 … shop5 in gold_scheme_img.
  static Future<List<String>> shopPhotos() async {
    final d = await _get('gold_scheme_img?select=scheme,image_url&scheme=in.(shop,shop2,shop3,shop4,shop5)');
    final l = (d as List).map((e) => Map<String, dynamic>.from(e)).toList()
      ..sort((a, b) => '${a['scheme']}'.replaceAll('shop', 'shop1').compareTo('${b['scheme']}'.replaceAll('shop', 'shop1')));
    return l.map((e) => '${e['image_url'] ?? ''}').where((u) => u.startsWith('http')).toList();
  }

  /// நகை வகைகள் swipe cards (staff panel → அறிவிப்பு → நகை வகைகள்).
  static Future<List<Map<String, dynamic>>> categories() async {
    final d = await _get('gold_categories?select=id,name,image_url,wa_text&order=sort.asc,created_at.asc&limit=20');
    return (d as List).map((e) => Map<String, dynamic>.from(e)).toList();
  }

  /// Photos inside one நகை வகை (staff panel → நகை வகைகள் → 📷 படங்கள்).
  static Future<List<Map<String, dynamic>>> categoryPhotos(dynamic categoryId) async {
    final d = await _get('gold_category_photos?select=id,image_url,title,note,code,weight_g,purity,size,tag,badge,hallmark,more_images,created_at&category_id=eq.$categoryId&order=sort.asc,created_at.asc&limit=120');
    return (d as List).map((e) => Map<String, dynamic>.from(e)).toList();
  }

  static Future<List<Map<String, dynamic>>> extraSchemes() async {
    final d = await _get('gold_schemes?select=*&active=eq.true&order=created_at.asc');
    return (d as List).map((e) => Map<String, dynamic>.from(e)).toList();
  }

  /// Same call as the website's Passbook login (5 wrong tries → OTP lock, enforced in the database).
  static Future<Map<String, dynamic>?> login(String mobile, String pin) async {
    final d = await rpc('gold_login', {'p_mobile': mobile, 'p_pin': pin});
    return d is Map ? Map<String, dynamic>.from(d) : null;
  }

  static Future<bool?> mobileOk(String mobile) async {
    final d = await rpc('gold_mobile_ok', {'p_mobile': mobile});
    return d is bool ? d : null;
  }

  /// Email OTP (edge function email-otp): send → {ok,to}, set → {ok}. Never throws; network error → {ok:false, err:'net'}.
  static Future<Map<String, dynamic>> emailOtp(Map<String, dynamic> body) async {
    try {
      final r = await http.post(Uri.parse('$url/functions/v1/email-otp'), headers: _h, body: jsonEncode(body)).timeout(const Duration(seconds: 25));
      final d = jsonDecode(utf8.decode(r.bodyBytes));
      return d is Map ? Map<String, dynamic>.from(d) : {'ok': false, 'err': 'http${r.statusCode}'};
    } catch (_) {
      return {'ok': false, 'err': 'net'};
    }
  }

  static Future<Map<String, dynamic>?> activate(String mobile, String code, String pin) async {
    final d = await rpc('gold_activate', {'p_mobile': mobile, 'p_code': code, 'p_pin': pin});
    return d is Map ? Map<String, dynamic>.from(d) : null;
  }

  /// Join request — anon may only INSERT into gold_requests (RLS), same as the website form.
  static Future<void> enrol(Map<String, dynamic> row) async {
    final r = await http
        .post(Uri.parse('$url/rest/v1/gold_requests'), headers: {..._h, 'Prefer': 'return=minimal'}, body: jsonEncode(row))
        .timeout(_t);
    if (r.statusCode >= 300) throw ApiError(r.statusCode, r.body);
  }
}

class ApiError implements Exception {
  ApiError(this.status, this.body);
  final int status;
  final String body;
  bool get duplicate => status == 409 || body.contains('23505');
  @override
  String toString() => 'ApiError($status)';
}

/// Same Cashfree edge function the website uses (cf-pay). The function itself
/// re-checks mobile + mPIN, scheme rules, one-per-month etc. — the app adds no new rules.
class PayApi {
  static Future<Map<String, dynamic>> call(Map<String, dynamic> body) async {
    try {
      final r = await http
          .post(Uri.parse('${Api.url}/functions/v1/cf-pay'),
              headers: {'apikey': Api.anon, 'Authorization': 'Bearer ${Api.anon}', 'Content-Type': 'application/json'}, body: jsonEncode(body))
          .timeout(const Duration(seconds: 25));
      try {
        return Map<String, dynamic>.from(jsonDecode(utf8.decode(r.bodyBytes)));
      } catch (_) {
        return {'ok': false, 'err': 'http${r.statusCode}'};
      }
    } catch (_) {
      return {'ok': false, 'err': 'net'};
    }
  }
}
