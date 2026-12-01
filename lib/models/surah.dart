class Surah {
  final int number;

  /// Nama Latin versi Kemenag, misalnya "Al-Baqarah".
  final String name;
  final String nameArabic;
  final String nameEnglish;
  final String place; // Makkah / Madinah
  final int verseCount;

  /// Ejaan lain yang juga dikenali saat mencari, misalnya "Al Kahfi".
  final List<String> aliases;

  const Surah({
    required this.number,
    required this.name,
    required this.nameArabic,
    required this.nameEnglish,
    required this.place,
    required this.verseCount,
    this.aliases = const [],
  });

  bool get isMakkiyah => place.toLowerCase().startsWith('makk');

  String get placeLabel => isMakkiyah ? 'Makkiyah' : 'Madaniyah';

  /// Nama Latin beserta ejaan lainnya, dipakai untuk pencocokan pencarian.
  List<String> get searchNames => [name, ...aliases];
}
