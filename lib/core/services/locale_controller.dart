import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Keeps the user's language choice (Arabic / English) and remembers it.
class LocaleController {
  LocaleController._();

  static final ValueNotifier<Locale> locale = ValueNotifier(const Locale('ar'));
  static const _key = 'language_code';

  static bool get isArabic => locale.value.languageCode == 'ar';

  static Future<void> load() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      if (prefs.getString(_key) == 'en') locale.value = const Locale('en');
    } catch (_) {
      // Keep Arabic if storage is unavailable.
    }
  }

  static Future<void> set(Locale value) async {
    locale.value = value;
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_key, value.languageCode);
    } catch (_) {}
  }
}

/// Returns the text that matches the selected language.
String tr(String ar, String en) => LocaleController.isArabic ? ar : en;
