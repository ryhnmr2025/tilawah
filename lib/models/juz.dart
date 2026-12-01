import 'verse_range.dart';

class Juz {
  final int number;
  final List<VerseRange> segments;

  const Juz({required this.number, required this.segments});

  VerseRange get first => segments.first;
  VerseRange get last => segments.last;

  int get verseCount => segments.fold(0, (sum, s) => sum + s.verseCount);
}
