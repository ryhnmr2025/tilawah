import 'package:flutter_test/flutter_test.dart';
import 'package:quran/quran.dart' as quran;
import 'package:tilawah/services/quran_service.dart';

void main() {
  test('data surah dan juz lengkap', () {
    expect(QuranService.surahs.length, 114);
    expect(QuranService.juzList.length, 30);
    expect(QuranService.surah(1).verseCount, 7);

    final totalInJuz =
        QuranService.juzList.fold<int>(0, (sum, j) => sum + j.verseCount);
    expect(totalInJuz, QuranService.totalVerse);
  });

  test('nama surah memakai ejaan Kemenag, nama package jadi alias', () {
    expect(QuranService.surah(1).name, 'Al-Fatihah');
    expect(QuranService.surah(10).name, 'Yunus');
    expect(QuranService.surah(36).name, 'Yasin');
    expect(QuranService.surah(114).name, 'An-Nas');
    expect(QuranService.surah(10).aliases, contains('Al Yunus'));
  });

  test('tabel juz, halaman, dan teks Arab sama dengan package', () {
    for (var s = 1; s <= 114; s++) {
      for (var v = 1; v <= quran.getVerseCount(s); v++) {
        final ayah = QuranService.ayah(s, v);
        expect(ayah.juz, quran.getJuzNumber(s, v), reason: '$s:$v juz');
        expect(ayah.page, quran.getPageNumber(s, v), reason: '$s:$v page');
        expect(quran.getVerse(s, v), endsWith(ayah.arabic));
      }
    }
    final kursi = QuranService.ayah(2, 255);
    expect(kursi.juz, 3);
    expect(kursi.page, 42);
  });

  test('basmalah tidak dobel di ayat 1 (sudah ada di header surah)', () {
    final basmala = quran.getVerse(1, 1);
    expect(QuranService.arabicOf(1, 1), basmala);
    expect(QuranService.arabicOf(2, 1), 'الم');
    for (var s = 2; s <= 114; s++) {
      expect(
        QuranService.arabicOf(s, 1).startsWith(basmala),
        isFalse,
        reason: '$s:1',
      );
      expect(QuranService.arabicOf(s, 1), isNotEmpty);
    }
    // An-Naml 30 memang memuat basmalah di tengah ayat
    expect(QuranService.arabicOf(27, 30), contains(basmala));
  });

  test('setiap ayat hanya masuk satu juz (data package tumpang tindih)', () {
    expect(QuranService.ayah(9, 92).juz, 10);
    expect(QuranService.ayah(9, 93).juz, 11);
    expect(QuranService.juz(10).last.endVerse, 92);
    expect(QuranService.juz(11).first.startVerse, 93);

    final seen = <String>{};
    for (final juz in QuranService.juzList) {
      for (final ayah in QuranService.ayahsOfJuz(juz)) {
        expect(seen.add(ayah.key), isTrue, reason: 'dobel ${ayah.key}');
        expect(ayah.juz, juz.number);
      }
    }
    expect(seen.length, QuranService.totalVerse);
  });

  test('terjemahan bersih dari nomor catatan kaki dan soft hyphen', () {
    final footnote = RegExp(r'(?<![(\d])\d{1,4}\)');
    for (var s = 1; s <= 114; s++) {
      for (var v = 1; v <= quran.getVerseCount(s); v++) {
        final text = QuranService.translationOf(s, v);
        expect(text, isNotEmpty);
        expect(footnote.hasMatch(text), isFalse, reason: '$s:$v "$text"');
        expect(text.contains('­'), isFalse, reason: '$s:$v');
      }
    }
    expect(
      QuranService.translationOf(2, 3),
      contains('menginfakkan sebagian rezeki'),
    );
  });

  test('cleanTranslation menghapus berbagai bentuk catatan kaki', () {
    expect(
      QuranService.cleanTranslation('ke surga19) sehingga'),
      'ke surga sehingga',
    );
    expect(
      QuranService.cleanTranslation('maqam Ibrahim 45) itu'),
      'maqam Ibrahim itu',
    );
    expect(QuranService.cleanTranslation('Iblis.16) Ia'), 'Iblis. Ia');
    expect(QuranService.cleanTranslation('angka (12) tetap'), 'angka (12) tetap');
  });

  test('nomor ayat global bolak-balik', () {
    for (var i = 1; i <= QuranService.totalVerse; i++) {
      final (s, v) = QuranService.fromGlobalIndex(i);
      expect(QuranService.globalIndex(s, v), i);
    }
    expect(QuranService.fromGlobalIndex(1), (1, 1));
    expect(QuranService.fromGlobalIndex(8), (2, 1));
    expect(QuranService.fromGlobalIndex(6236), (114, 6));
  });

  test('membuka satu juz tidak lagi lambat', () {
    QuranService.warmUp();
    final watch = Stopwatch()..start();
    final ayahs = QuranService.ayahsOfJuz(QuranService.juz(30));
    watch.stop();
    expect(ayahs.length, 564);
    expect(watch.elapsedMilliseconds, lessThan(300));
  });

  test('URL audio per ayat memakai nomor ayat global', () {
    expect(
      QuranService.verseAudioUrl(2, 255, quran.Reciter.arHusary),
      'https://cdn.islamic.network/quran/audio/128/ar.husary/262.mp3',
    );
  });
}
