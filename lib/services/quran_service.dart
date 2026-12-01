import 'package:quran/quran.dart' as quran;
import 'package:quran/translations/indonesian.dart' as indonesian;

import '../data/surah_names.dart';
import '../models/ayah.dart';
import '../models/juz.dart';
import '../models/surah.dart';
import '../models/verse_range.dart';

/// Pembungkus package `quran` supaya halaman tidak memanggil
/// fungsi package secara langsung.
///
/// Beberapa fungsi package (terjemahan, nomor halaman) menyisir seluruh
/// 6.236 ayat setiap kali dipanggil. Karena itu datanya disusun sekali
/// menjadi tabel per surah, lalu dibaca langsung dari tabel.
class QuranService {
  QuranService._();

  static const translation = quran.Translation.indonesian;

  static int get totalSurah => quran.totalSurahCount;
  static int get totalVerse => quran.totalVerseCount;
  static int get totalJuz => quran.totalJuzCount;

  static String get basmala => quran.basmala;

  // ---------------------------------------------------------------- tabel

  /// `_translations[surah - 1][verse - 1]`, sudah dibersihkan.
  static final List<List<String>> _translations = _buildTranslations();

  /// `_juzOf[surah - 1][verse - 1]`
  static final List<List<int>> _juzOf = _buildJuzTable();

  /// `_pageOf[surah - 1][verse - 1]`
  static final List<List<int>> _pageOf = _buildPageTable();

  /// Jumlah ayat sebelum surah ke-n, untuk nomor ayat global.
  static final List<int> _offsets = _buildOffsets();

  static List<List<T>> _emptyTable<T>(T filler) => [
        for (var s = 1; s <= quran.totalSurahCount; s++)
          List<T>.filled(quran.getVerseCount(s), filler),
      ];

  static List<List<String>> _buildTranslations() {
    final table = _emptyTable('');
    for (final row in indonesian.indonesian) {
      final map = row as Map;
      final surah = map['surah_number'] as int;
      final verse = map['verse_number'] as int;
      table[surah - 1][verse - 1] = cleanTranslation('${map['content']}');
    }
    return table;
  }

  /// Data juz di package tumpang tindih di satu tempat: juz 11 tercatat
  /// mulai At-Taubah 92, padahal ayat 92 masih juz 10 (juz 11 mulai
  /// ayat 93). Karena itu ayat yang sudah punya juz tidak ditimpa.
  static List<List<int>> _buildJuzTable() {
    final table = _emptyTable(0);
    for (var j = 1; j <= quran.totalJuzCount; j++) {
      quran.getSurahAndVersesFromJuz(j).forEach((surah, range) {
        for (var v = range.first; v <= range.last; v++) {
          if (table[surah - 1][v - 1] == 0) table[surah - 1][v - 1] = j;
        }
      });
    }
    return table;
  }

  static List<List<int>> _buildPageTable() {
    final table = _emptyTable(0);
    for (var p = 1; p <= quran.totalPagesCount; p++) {
      for (final entry in quran.getPageData(p)) {
        final map = entry as Map;
        final surah = map['surah'] as int;
        for (var v = map['start'] as int; v <= (map['end'] as int); v++) {
          table[surah - 1][v - 1] = p;
        }
      }
    }
    return table;
  }

  static List<int> _buildOffsets() {
    final offsets = <int>[];
    var total = 0;
    for (var s = 1; s <= quran.totalSurahCount; s++) {
      offsets.add(total);
      total += quran.getVerseCount(s);
    }
    return offsets;
  }

  /// Menyusun semua tabel di awal (dipanggil saat splash) supaya
  /// halaman pertama yang dibuka tidak tersendat.
  static void warmUp() {
    _translations.length;
    _juzOf.length;
    _pageOf.length;
    _offsets.length;
    surahs.length;
  }

  // --------------------------------------------------------- pembersihan

  /// Nomor catatan kaki yang menempel di terjemahan, contoh
  /// "menginfakkan6) sebagian" atau "maqam Ibrahim 45) itu".
  static final _footnote = RegExp(r' ?(?<![(\d])\d{1,4}\)');
  static final _doubleSpace = RegExp(r' {2,}');

  static String cleanTranslation(String raw) => raw
      .replaceAll('­', '') // soft hyphen
      .replaceAll(_footnote, '')
      .replaceAll(_doubleSpace, ' ')
      .trim();

  // --------------------------------------------------------------- surah

  static final List<Surah> surahs =
      List.generate(quran.totalSurahCount, (i) => _buildSurah(i + 1));

  static Surah _buildSurah(int number) {
    final packageName = quran.getSurahName(number);
    return Surah(
      number: number,
      name: surahNamesId[number - 1],
      nameArabic: quran.getSurahNameArabic(number),
      nameEnglish: quran.getSurahNameEnglish(number),
      place: quran.getPlaceOfRevelation(number),
      verseCount: quran.getVerseCount(number),
      aliases: [packageName, ...?surahAliasesId[number]],
    );
  }

  static Surah surah(int number) => surahs[number - 1];

  static bool isValidVerse(int surah, int verse) =>
      surah >= 1 &&
      surah <= quran.totalSurahCount &&
      verse >= 1 &&
      verse <= quran.getVerseCount(surah);

  /// Basmalah tidak ditampilkan terpisah untuk Al-Fatihah (sudah jadi ayat 1)
  /// dan At-Taubah (memang tidak diawali basmalah).
  static bool showBasmala(int surah) => surah != 1 && surah != 9;

  // ---------------------------------------------------------------- ayat

  static String translationOf(int surah, int verse) =>
      _translations[surah - 1][verse - 1];

  /// Teks Arab di package menyertakan basmalah di awal ayat 1 setiap surah
  /// (kecuali Al-Fatihah yang ayat 1-nya memang basmalah, dan At-Taubah).
  /// Basmalah sudah tampil di header surah, jadi di ayat 1 dibuang.
  static String arabicOf(int surah, int verse) {
    final text = quran.getVerse(surah, verse);
    final prefix = _basmalaText;
    if (verse == 1 && showBasmala(surah) && text.startsWith(prefix)) {
      return text.substring(prefix.length).trim();
    }
    return text;
  }

  /// Basmalah persis seperti tertulis di data (= Al-Fatihah ayat 1).
  static final String _basmalaText = quran.getVerse(1, 1);

  static Ayah ayah(int surah, int verse) => Ayah(
        surah: surah,
        number: verse,
        arabic: arabicOf(surah, verse),
        translation: translationOf(surah, verse),
        juz: _juzOf[surah - 1][verse - 1],
        page: _pageOf[surah - 1][verse - 1],
        isSajdah: quran.isSajdahVerse(surah, verse),
      );

  static List<Ayah> ayahsOfSurah(int surah) =>
      List.generate(quran.getVerseCount(surah), (i) => ayah(surah, i + 1));

  static List<Ayah> ayahsOfJuz(Juz juz) => [
        for (final range in juz.segments)
          for (var v = range.startVerse; v <= range.endVerse; v++)
            ayah(range.surah, v),
      ];

  /// Nomor urut ayat 1..6236 di seluruh mushaf.
  static int globalIndex(int surah, int verse) => _offsets[surah - 1] + verse;

  /// Kebalikan [globalIndex].
  static (int surah, int verse) fromGlobalIndex(int index) {
    var surah = quran.totalSurahCount;
    while (surah > 1 && _offsets[surah - 1] >= index) {
      surah--;
    }
    return (surah, index - _offsets[surah - 1]);
  }

  /// Ayat pilihan harian. Nomor ayat digeser 37 langkah per hari
  /// supaya ayat yang muncul tidak berurutan.
  static Ayah ayahOfTheDay(DateTime date) {
    final day = DateTime(date.year, date.month, date.day)
        .difference(DateTime(2024))
        .inDays;
    final index = (day * 37) % quran.totalVerseCount + 1;
    final (surah, verse) = fromGlobalIndex(index);
    return ayah(surah, verse);
  }

  // ----------------------------------------------------------------- juz

  /// Juz disusun dari tabel juz (bukan langsung dari package) supaya
  /// setiap ayat hanya masuk satu juz.
  static Juz juz(int number) => juzList[number - 1];

  static final List<Juz> juzList = _buildJuzList();

  static List<Juz> _buildJuzList() {
    final segments = [
      for (var j = 0; j < quran.totalJuzCount; j++) <VerseRange>[],
    ];
    for (var s = 1; s <= quran.totalSurahCount; s++) {
      final juzOfVerse = _juzOf[s - 1];
      var start = 1;
      for (var v = 2; v <= juzOfVerse.length + 1; v++) {
        if (v > juzOfVerse.length || juzOfVerse[v - 1] != juzOfVerse[start - 1]) {
          segments[juzOfVerse[start - 1] - 1].add(
            VerseRange(surah: s, startVerse: start, endVerse: v - 1),
          );
          start = v;
        }
      }
    }
    return [
      for (var j = 0; j < quran.totalJuzCount; j++)
        Juz(number: j + 1, segments: segments[j]),
    ];
  }

  // --------------------------------------------------------------- audio

  /// Audio per ayat tersedia untuk semua qari di CDN islamic.network,
  /// sedangkan audio satu surah utuh hanya ada untuk Alafasy. Karena itu
  /// murottal surah/juz diputar ayat demi ayat.
  static String verseAudioUrl(int surah, int verse, quran.Reciter reciter) =>
      quran.getAudioURLByVerse(surah, verse, reciter: reciter);
}
