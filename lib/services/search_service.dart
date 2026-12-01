import 'package:quran/quran.dart' as quran;

import '../core/search_text.dart';
import '../models/surah.dart';
import 'quran_service.dart';

/// Kata kunci yang sudah dinormalisasi. Dipakai untuk mencari sekaligus
/// menandai kata di teks ayat.
class SearchQuery {
  final String raw;
  final List<String> terms;

  /// True kalau pengguna mengetik huruf Arab, jadi yang dicari teks Arab.
  final bool arabic;

  const SearchQuery._(this.raw, this.terms, this.arabic);

  factory SearchQuery.parse(String raw) {
    final arabic = SearchText.containsArabic(raw);
    return SearchQuery._(
      raw.trim(),
      SearchText.terms(raw, arabic: arabic),
      arabic,
    );
  }

  bool get isEmpty => terms.isEmpty;

  /// Posisi kata kunci di [text]. [text] harus satu jenis dengan
  /// [arabic] (teks Arab untuk pencarian Arab, terjemahan untuk Latin).
  List<MatchRange> rangesIn(String text) =>
      SearchText.matchRanges(text, terms, arabic: arabic);
}

enum MatchLevel {
  /// Seluruh kata kunci muncul berurutan sebagai kata utuh.
  exact,

  /// Semua kata kunci muncul sebagai kata utuh, tapi tidak berurutan.
  allWords,

  /// Ada kata kunci yang hanya cocok sebagai potongan kata,
  /// misalnya "sabar" di "kesabaran".
  partial,
}

class SearchHit {
  final int surah;
  final int verse;
  final MatchLevel level;

  const SearchHit(this.surah, this.verse, this.level);

  String get key => '$surah:$verse';

  bool get isWholeWord => level != MatchLevel.partial;
}

/// Rujukan langsung seperti "2:255" atau "baqarah 255".
class VerseReference {
  final int surah;
  final int? verse;

  const VerseReference(this.surah, [this.verse]);
}

class SearchResult {
  final SearchQuery query;
  final VerseReference? reference;
  final List<Surah> surahs;
  final List<SearchHit> hits;

  const SearchResult({
    required this.query,
    required this.reference,
    required this.surahs,
    required this.hits,
  });

  int get wholeWordCount => hits.where((h) => h.isWholeWord).length;

  bool get isEmpty => reference == null && surahs.isEmpty && hits.isEmpty;
}

/// Pencarian di seluruh mushaf: terjemahan, teks Arab, nama surah,
/// dan rujukan ayat.
class SearchService {
  SearchService._();
  static final SearchService instance = SearchService._();

  /// Teks yang sudah dinormalisasi, diberi spasi di kedua ujung supaya
  /// pengecekan kata utuh cukup dengan `contains(' kata ')`.
  /// Indeks list = nomor ayat global - 1.
  late final List<String> _translationIndex = _buildIndex(arabic: false);
  late final List<String> _arabicIndex = _buildIndex(arabic: true);

  /// Pasangan (surah, ayat) untuk tiap posisi indeks.
  late final List<(int, int)> _verseKeys = [
    for (var s = 1; s <= QuranService.totalSurah; s++)
      for (var v = 1; v <= quran.getVerseCount(s); v++) (s, v),
  ];

  late final List<(Surah, List<String>)> _surahKeys = [
    for (final surah in QuranService.surahs)
      (surah, surah.searchNames.map(SearchText.compactName).toList()),
  ];

  List<String> _buildIndex({required bool arabic}) {
    final index = <String>[];
    for (final (surah, verse) in _verseKeys) {
      final text = arabic
          ? QuranService.arabicOf(surah, verse)
          : QuranService.translationOf(surah, verse);
      index.add(' ${SearchText.fold(text, arabic: arabic)} ');
    }
    return index;
  }

  /// Menyusun indeks terjemahan lebih awal supaya pencarian pertama cepat.
  void warmUp() => _translationIndex.length;

  SearchResult search(String input) {
    final query = SearchQuery.parse(input);
    // "baqarah 255": nama surah dicocokkan tanpa nomor ayatnya
    final surahPart = _namedReference.firstMatch(input)?.group(1) ?? input;
    return SearchResult(
      query: query,
      reference: _parseReference(input),
      surahs: query.arabic ? const [] : _matchSurahs(surahPart),
      hits: query.isEmpty ? const [] : _matchVerses(query),
    );
  }

  // ------------------------------------------------------------ rujukan

  static final _numericReference =
      RegExp(r'^\s*(\d{1,3})\s*(?:[:.\s/-]\s*(\d{1,3}))?\s*$');
  static final _namedReference = RegExp(r'^(.*?)[\s:.]*(\d{1,3})\s*$');

  /// "QS.", "surah", "surat" di depan nama surah diabaikan.
  static final _surahPrefix =
      RegExp(r'^\s*(?:q\.?\s?s\.?|surah|surat)\s+', caseSensitive: false);

  VerseReference? _parseReference(String raw) {
    final input = raw.replaceFirst(_surahPrefix, '');
    final numeric = _numericReference.firstMatch(input);
    if (numeric != null) {
      return _validReference(
        int.parse(numeric[1]!),
        numeric[2] == null ? null : int.parse(numeric[2]!),
      );
    }

    // "al baqarah 255", "yasin:12"
    final named = _namedReference.firstMatch(input);
    if (named == null) return null;
    final surahs = _matchSurahs(named[1]!);
    if (surahs.isEmpty) return null;
    return _validReference(surahs.first.number, int.parse(named[2]!));
  }

  VerseReference? _validReference(int surah, int? verse) {
    if (surah < 1 || surah > QuranService.totalSurah) return null;
    if (verse == null) return VerseReference(surah);
    return QuranService.isValidVerse(surah, verse)
        ? VerseReference(surah, verse)
        : null;
  }

  // -------------------------------------------------------------- surah

  /// Surah yang namanya memuat input. Urutan: nama sama persis,
  /// diawali input, lalu memuat input.
  List<Surah> _matchSurahs(String input) {
    final key = SearchText.compactName(input.replaceFirst(_surahPrefix, ''));
    if (key.length < 3) return const [];

    final ranked = <(int rank, Surah surah)>[];
    for (final (surah, names) in _surahKeys) {
      int? rank;
      for (final name in names) {
        final r = name == key
            ? 0
            : name.startsWith(key)
                ? 1
                : name.contains(key)
                    ? 2
                    : null;
        if (r != null && (rank == null || r < rank)) rank = r;
      }
      if (rank != null) ranked.add((rank, surah));
    }
    ranked.sort((a, b) => a.$1 != b.$1
        ? a.$1.compareTo(b.$1)
        : a.$2.number.compareTo(b.$2.number));
    return [for (final (_, surah) in ranked) surah];
  }

  // --------------------------------------------------------------- ayat

  /// Ayat yang memuat semua kata kunci. Hasil diurutkan dari yang paling
  /// cocok (frasa persis), lalu urutan mushaf.
  List<SearchHit> _matchVerses(SearchQuery query) {
    final index = query.arabic ? _arabicIndex : _translationIndex;
    final terms = query.terms;
    final phrase = ' ${terms.join(' ')} ';
    final buckets = {for (final level in MatchLevel.values) level: <SearchHit>[]};

    for (var i = 0; i < index.length; i++) {
      final text = index[i];
      if (!terms.every(text.contains)) continue;

      final level = text.contains(phrase)
          ? MatchLevel.exact
          : terms.every((t) => text.contains(' $t '))
              ? MatchLevel.allWords
              : MatchLevel.partial;
      final (surah, verse) = _verseKeys[i];
      buckets[level]!.add(SearchHit(surah, verse, level));
    }
    return [for (final level in MatchLevel.values) ...buckets[level]!];
  }
}
