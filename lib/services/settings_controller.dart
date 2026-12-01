import 'package:flutter/material.dart';
import 'package:quran/quran.dart' as quran;
import 'package:shared_preferences/shared_preferences.dart';

/// Pengaturan tampilan yang disimpan di perangkat.
class SettingsController extends ChangeNotifier {
  static const _themeKey = 'theme_mode';
  static const _fontKey = 'arabic_font_size';
  static const _translationKey = 'show_translation';
  static const _reciterKey = 'reciter';
  static const _autoLastReadKey = 'auto_last_read';

  static const minFontSize = 22.0;
  static const maxFontSize = 40.0;

  ThemeMode themeMode = ThemeMode.system;
  double arabicFontSize = 28;
  bool showTranslation = true;
  quran.Reciter reciter = quran.Reciter.arAlafasy;

  /// Simpan ayat teratas yang sedang dibaca saat keluar dari halaman baca.
  bool autoLastRead = true;

  Future<void> load() async {
    final prefs = await SharedPreferences.getInstance();

    themeMode = ThemeMode.values.firstWhere(
      (m) => m.name == prefs.getString(_themeKey),
      orElse: () => ThemeMode.system,
    );
    arabicFontSize = (prefs.getDouble(_fontKey) ?? 28)
        .clamp(minFontSize, maxFontSize)
        .toDouble();
    showTranslation = prefs.getBool(_translationKey) ?? true;
    reciter = quran.Reciter.values.firstWhere(
      (r) => r.name == prefs.getString(_reciterKey),
      orElse: () => quran.Reciter.arAlafasy,
    );
    autoLastRead = prefs.getBool(_autoLastReadKey) ?? true;
    notifyListeners();
  }

  Future<void> setThemeMode(ThemeMode mode) async {
    themeMode = mode;
    notifyListeners();
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_themeKey, mode.name);
  }

  Future<void> setArabicFontSize(double size) async {
    arabicFontSize = size;
    notifyListeners();
    final prefs = await SharedPreferences.getInstance();
    await prefs.setDouble(_fontKey, size);
  }

  Future<void> setShowTranslation(bool value) async {
    showTranslation = value;
    notifyListeners();
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_translationKey, value);
  }

  Future<void> setReciter(quran.Reciter value) async {
    reciter = value;
    notifyListeners();
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_reciterKey, value.name);
  }

  Future<void> setAutoLastRead(bool value) async {
    autoLastRead = value;
    notifyListeners();
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_autoLastReadKey, value);
  }
}

/// Instance tunggal yang dipakai di seluruh aplikasi.
final settings = SettingsController();
