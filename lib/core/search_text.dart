/// Alat bantu teks untuk pencarian: menyamakan huruf (diakritik, tanda baca,
/// harakat Arab) dan mencari posisi kata kunci di teks asli untuk ditandai.
class SearchText {
  SearchText._();

  /// Huruf Latin bertanda yang ada di terjemahan (transliterasi Arab).
  static const Map<String, String> _latinFold = {
    'à': 'a', 'á': 'a', 'â': 'a', 'ä': 'a', 'ā': 'a',
    'è': 'e', 'é': 'e', 'ê': 'e', 'ë': 'e', 'ē': 'e',
    'ì': 'i', 'í': 'i', 'î': 'i', 'ï': 'i', 'ī': 'i',
    'ò': 'o', 'ó': 'o', 'ô': 'o', 'ö': 'o', 'ō': 'o',
    'ù': 'u', 'ú': 'u', 'û': 'u', 'ü': 'u', 'ū': 'u',
    'ḍ': 'd', 'ḏ': 'd', 'ġ': 'g', 'ğ': 'g', 'ḥ': 'h', 'ḫ': 'h',
    'ñ': 'n', 'ç': 'c', 'ṣ': 's', 'ṡ': 's', 'ś': 's', 'š': 's',
    'ṭ': 't', 'ṯ': 't', 'ẓ': 'z', 'ż': 'z', 'ź': 'z', 'ž': 'z',
  };

  /// Karakter yang dibuang tanpa jadi spasi, supaya "Qur'an" = "quran".
  static const Set<int> _dropped = {
    0x0027, 0x0060, 0x00B4, 0x2018, 0x2019, 0x02BC, 0x02BB, 0x00AD,
  };

  /// Variasi ejaan yang sering diketik, disamakan dengan ejaan Kemenag
  /// yang dipakai di terjemahan.
  static const Map<String, String> _aliases = {
    'al quran': 'alquran',
    'quran': 'alquran',
    'sholat': 'salat',
    'shalat': 'salat',
    'solat': 'salat',
    'dzikir': 'zikir',
    'shodaqoh': 'sedekah',
    'sodaqoh': 'sedekah',
    'sadaqah': 'sedekah',
    'shadaqah': 'sedekah',
    'taqwa': 'takwa',
    'taubat': 'tobat',
    'syaitan': 'setan',
    'syetan': 'setan',
    'syaithan': 'setan',
    'mumin': 'mukmin',
    'qiyamat': 'kiamat',
    'kiyamat': 'kiamat',
    'qiamat': 'kiamat',
    'rizki': 'rezeki',
    'rizqi': 'rezeki',
    'rezki': 'rezeki',
    'rejeki': 'rezeki',
    'syurga': 'surga',
    'sorga': 'surga',
    'akherat': 'akhirat',
    'kakbah': 'kabah',
  };

  static bool containsArabic(String text) =>
      text.runes.any((r) => r >= 0x0600 && r <= 0x06FF);

  /// Versi teks untuk dicocokkan: huruf kecil, tanpa diakritik/harakat,
  /// tanda baca jadi satu spasi.
  static String fold(String text, {bool arabic = false}) =>
      foldWithOrigin(text, arabic: arabic).text;

  /// Sama seperti [fold], tapi juga mencatat posisi asal tiap karakter
  /// supaya hasil pencocokan bisa dipetakan balik ke teks asli.
  static FoldedText foldWithOrigin(String text, {bool arabic = false}) {
    final out = StringBuffer();
    final origin = <int>[];
    var lastWasSpace = true;

    void emit(String char, int index) {
      if (char == ' ') {
        if (lastWasSpace) return;
        lastWasSpace = true;
      } else {
        lastWasSpace = false;
      }
      out.write(char);
      origin.add(index);
    }

    for (var i = 0; i < text.length; i++) {
      final unit = text.codeUnitAt(i);
      final folded = arabic ? _foldArabic(unit) : _foldLatin(text[i], unit);
      if (folded == null) continue;
      emit(folded, i);
    }

    var result = out.toString();
    if (result.endsWith(' ')) {
      result = result.substring(0, result.length - 1);
      origin.removeLast();
    }
    return FoldedText(result, origin);
  }

  static String? _foldLatin(String char, int unit) {
    if (_dropped.contains(unit)) return null;
    final lower = char.toLowerCase();
    final mapped = _latinFold[lower] ?? lower;
    final code = mapped.codeUnitAt(0);
    final isAlphaNum = (code >= 0x61 && code <= 0x7A) || // a-z
        (code >= 0x30 && code <= 0x39); // 0-9
    return isAlphaNum && mapped.length == 1 ? mapped : ' ';
  }

  static String? _foldArabic(int unit) {
    // harakat, tanda waqaf, tatwil: dibuang
    if ((unit >= 0x0610 && unit <= 0x061A) ||
        (unit >= 0x064B && unit <= 0x065F) ||
        unit == 0x0670 ||
        unit == 0x0640 ||
        (unit >= 0x06D6 && unit <= 0x06ED)) {
      return null;
    }
    switch (unit) {
      case 0x0622 || 0x0623 || 0x0625 || 0x0671: // alif bertanda
        return 'ا';
      case 0x0649 || 0x0626: // alif maqsurah, ya hamzah
        return 'ي';
      case 0x0629: // ta marbutah
        return 'ه';
      case 0x0624: // waw hamzah
        return 'و';
    }
    final isLetter = (unit >= 0x0621 && unit <= 0x064A) ||
        (unit >= 0x0671 && unit <= 0x06D3);
    return isLetter ? String.fromCharCode(unit) : ' ';
  }

  /// Kata kunci dari input pengguna, sudah dinormalisasi dan diganti
  /// dengan ejaan baku kalau ada di [_aliases].
  static List<String> terms(String query, {bool arabic = false}) {
    var folded = fold(query, arabic: arabic);
    if (!arabic) {
      folded = ' $folded ';
      for (final entry in _aliases.entries) {
        folded = folded.replaceAll(' ${entry.key} ', ' ${entry.value} ');
      }
      folded = folded.trim();
    }
    final seen = <String>{};
    return [
      for (final word in folded.split(' '))
        if (word.length >= 2 && seen.add(word)) word,
    ];
  }

  /// Bentuk ringkas nama surah: tanpa spasi, huruf dobel dan ejaan
  /// "dz/th/sy/..." disederhanakan. "Yaasiin" dan "Yasin" jadi sama.
  static String compactName(String name) {
    var value = fold(name).replaceAll(' ', '');
    const digraphs = {
      'dz': 'z', 'dh': 'd', 'ts': 's', 'th': 't', 'sh': 's', 'sy': 's',
      'gh': 'g',
    };
    digraphs.forEach((from, to) => value = value.replaceAll(from, to));
    return value.replaceAllMapped(RegExp(r'(.)\1+'), (m) => m[1]!);
  }

  /// Posisi semua kemunculan [terms] di [text] asli, sudah digabung
  /// kalau saling menempel/tumpang tindih.
  static List<MatchRange> matchRanges(
    String text,
    List<String> terms, {
    bool arabic = false,
  }) {
    if (terms.isEmpty || text.isEmpty) return const [];
    final folded = foldWithOrigin(text, arabic: arabic);
    final raw = <MatchRange>[];

    for (final term in terms) {
      var from = 0;
      while (true) {
        final at = folded.text.indexOf(term, from);
        if (at < 0) break;
        raw.add(folded.originalRange(at, at + term.length, text, arabic));
        from = at + term.length;
      }
    }
    if (raw.isEmpty) return const [];

    raw.sort((a, b) => a.start.compareTo(b.start));
    final merged = <MatchRange>[raw.first];
    for (final range in raw.skip(1)) {
      final last = merged.last;
      if (range.start <= last.end) {
        merged[merged.length - 1] = MatchRange(
          last.start,
          range.end > last.end ? range.end : last.end,
        );
      } else {
        merged.add(range);
      }
    }
    return merged;
  }
}

class FoldedText {
  final String text;

  /// `origin[i]` = indeks di teks asli untuk karakter ke-i di [text].
  final List<int> origin;

  const FoldedText(this.text, this.origin);

  /// Petakan rentang [start, end) di teks terlipat ke teks asli.
  /// Untuk Arab, harakat setelah huruf terakhir ikut ditandai.
  MatchRange originalRange(int start, int end, String original, bool arabic) {
    final from = origin[start];
    var to = origin[end - 1] + 1;
    if (arabic) {
      while (to < original.length &&
          SearchText._foldArabic(original.codeUnitAt(to)) == null) {
        to++;
      }
    }
    return MatchRange(from, to);
  }
}

/// Rentang [start, end) pada sebuah teks.
class MatchRange {
  final int start;
  final int end;

  const MatchRange(this.start, this.end);

  @override
  bool operator ==(Object other) =>
      other is MatchRange && other.start == start && other.end == end;

  @override
  int get hashCode => Object.hash(start, end);

  @override
  String toString() => 'MatchRange($start, $end)';
}
