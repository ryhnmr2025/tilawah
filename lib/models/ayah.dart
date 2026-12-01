class Ayah {
  final int surah;
  final int number;
  final String arabic;
  final String translation;
  final int juz;
  final int page;
  final bool isSajdah;

  const Ayah({
    required this.surah,
    required this.number,
    required this.arabic,
    required this.translation,
    required this.juz,
    required this.page,
    required this.isSajdah,
  });

  /// Kunci unik, contoh "2:255".
  String get key => '$surah:$number';
}
