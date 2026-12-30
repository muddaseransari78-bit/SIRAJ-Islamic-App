import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';
import 'i18n.dart';
import 'theme.dart';
import 'ui.dart' show liteMode;

/// Small settings kept on the phone (they work before login too): language, theme,
/// onboarding, and the guest settings (city, method ...) used when nobody is signed in.
class Prefs {
  static SharedPreferences? _p;

  static Future<void> init() async {
    try {
      _p = await SharedPreferences.getInstance();
      final l = _p!.getString('lang');
      if (l != null) langId.value = l;
      final t = _p!.getString('theme');
      if (t != null) themeId.value = t;
      liteMode.value = _p!.getBool('lite') ?? false;
    } catch (_) {}
    liteMode.addListener(() => _p?.setBool('lite', liteMode.value));
    langId.addListener(() => _p?.setString('lang', langId.value));
    themeId.addListener(() => _p?.setString('theme', themeId.value));
  }

  static bool get onboarded => _p?.getBool('onboarded') ?? false;
  static Future<void> setOnboarded() async => _p?.setBool('onboarded', true);

  static Map<String, dynamic> getMap(String key) {
    try {
      final raw = _p?.getString(key);
      if (raw == null || raw.isEmpty) return <String, dynamic>{};
      return Map<String, dynamic>.from(jsonDecode(raw) as Map);
    } catch (_) {
      return <String, dynamic>{};
    }
  }

  static Future<void> setMap(String key, Map<String, dynamic> v) async {
    try {
      await _p?.setString(key, jsonEncode(v));
    } catch (_) {}
  }

  static List<String> getList(String key) =>
      _p?.getStringList(key) ?? <String>[];
  static Future<void> setList(String key, List<String> v) async =>
      _p?.setStringList(key, v);

  static String? getString(String key) => _p?.getString(key);
  static Future<void> setString(String key, String v) async =>
      _p?.setString(key, v);
}
