import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Menyimpan ayat yang ditandai dan posisi terakhir dibaca, terpisah
/// untuk tiap akun. Format kunci ayat: "surah:ayat", misalnya "2:255".
class BookmarkService extends ChangeNotifier {
  BookmarkService._();
  static final BookmarkService instance = BookmarkService._();

  // Kunci lama (versi awal) yang belum dipisah per akun.
  static const _legacyBookmarksKey = 'bookmarks';
  static const _legacyLastReadKey = 'last_read';

  static String _bookmarksKey(String owner) => 'bookmarks:$owner';
  static String _lastReadKey(String owner) => 'last_read:$owner';

  String? _owner;
  List<String> _bookmarks = [];
  String? _lastRead;

  List<String> get bookmarks => List.unmodifiable(_bookmarks);
  String? get lastRead => _lastRead;

  /// Memuat data milik akun [email]. Dipanggil saat login/restore sesi.
  /// Data dari versi lama (tanpa akun) dipindahkan ke akun pertama
  /// yang memuat data.
  Future<void> loadFor(String email) async {
    final prefs = await SharedPreferences.getInstance();
    await _migrateLegacy(prefs, email);

    _owner = email;
    _bookmarks = prefs.getStringList(_bookmarksKey(email)) ?? [];
    _lastRead = prefs.getString(_lastReadKey(email));
    notifyListeners();
  }

  Future<void> _migrateLegacy(SharedPreferences prefs, String email) async {
    final legacyBookmarks = prefs.getStringList(_legacyBookmarksKey);
    final legacyLastRead = prefs.getString(_legacyLastReadKey);
    if (legacyBookmarks == null && legacyLastRead == null) return;

    if (legacyBookmarks != null && !prefs.containsKey(_bookmarksKey(email))) {
      await prefs.setStringList(_bookmarksKey(email), legacyBookmarks);
    }
    if (legacyLastRead != null && !prefs.containsKey(_lastReadKey(email))) {
      await prefs.setString(_lastReadKey(email), legacyLastRead);
    }
    await prefs.remove(_legacyBookmarksKey);
    await prefs.remove(_legacyLastReadKey);
  }

  /// Mengosongkan data di memori saat logout. Data tetap tersimpan.
  void clear() {
    _owner = null;
    _bookmarks = [];
    _lastRead = null;
    notifyListeners();
  }

  bool isBookmarked(String key) => _bookmarks.contains(key);

  /// Mengembalikan true kalau ayat jadi tersimpan, false kalau dihapus.
  Future<bool> toggle(String key) async {
    if (isBookmarked(key)) {
      await remove(key);
      return false;
    }
    await insert(key);
    return true;
  }

  /// Menghapus bookmark dan mengembalikan posisinya (untuk "Urungkan"),
  /// atau -1 kalau memang tidak ada.
  Future<int> remove(String key) async {
    final index = _bookmarks.indexOf(key);
    if (index < 0) return -1;
    _bookmarks.removeAt(index);
    notifyListeners();
    await _saveBookmarks();
    return index;
  }

  /// Menambah bookmark di [index] (default paling atas).
  Future<void> insert(String key, [int index = 0]) async {
    if (isBookmarked(key)) return;
    _bookmarks.insert(index.clamp(0, _bookmarks.length), key);
    notifyListeners();
    await _saveBookmarks();
  }

  Future<void> setLastRead(String key) async {
    if (_lastRead == key) return;
    _lastRead = key;
    notifyListeners();

    final owner = _owner;
    if (owner == null) return;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_lastReadKey(owner), key);
  }

  Future<void> _saveBookmarks() async {
    final owner = _owner;
    if (owner == null) return;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setStringList(_bookmarksKey(owner), _bookmarks);
  }

  static (int surah, int verse) parse(String key) {
    final parts = key.split(':');
    return (int.parse(parts[0]), int.parse(parts[1]));
  }
}
