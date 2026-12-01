/// Rentang ayat berurutan dalam satu surah, misalnya Al-Baqarah 142-252.
class VerseRange {
  final int surah;
  final int startVerse;
  final int endVerse;

  const VerseRange({
    required this.surah,
    required this.startVerse,
    required this.endVerse,
  });

  int get verseCount => endVerse - startVerse + 1;

  bool contains(int verse) => verse >= startVerse && verse <= endVerse;
}
