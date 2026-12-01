import 'package:flutter_test/flutter_test.dart';
import 'package:tilawah/core/search_text.dart';
import 'package:tilawah/services/quran_service.dart';
import 'package:tilawah/services/search_service.dart';

void main() {
  final search = SearchService.instance;

  group('normalisasi teks', () {
    test('diakritik, apostrof, dan tanda baca disamakan', () {
      expect(SearchText.fold("Alif Lām Mīm"), 'alif lam mim');
      expect(SearchText.fold("Qur'an, (Ka'bah)!"), 'quran kabah');
      expect(SearchText.fold('orang-orang'), 'orang orang');
    });

    test('variasi ejaan diganti ejaan baku', () {
      expect(SearchText.terms('Sholat'), ['salat']);
      expect(SearchText.terms('Al-Quran'), ['alquran']);
      expect(SearchText.terms('taqwa dan sabar'), ['takwa', 'dan', 'sabar']);
    });

    test('harakat Arab dibuang', () {
      expect(
        SearchText.fold('الرَّحْمَـٰنِ', arabic: true),
        SearchText.fold('الرحمن', arabic: true),
      );
    });

    test('nama surah ringkas', () {
      expect(SearchText.compactName('Yaasiin'), SearchText.compactName('Yasin'));
      expect(
        SearchText.compactName('Adz-Dzariyat'),
        SearchText.compactName('Az-Zariyat'),
      );
    });

    test('posisi penanda dipetakan ke teks asli', () {
      const text = 'Alif Lām Mīm';
      final ranges = SearchText.matchRanges(text, ['lam']);
      expect(ranges, [const MatchRange(5, 8)]);
      expect(text.substring(5, 8), 'Lām');
    });

    test('penanda yang tumpang tindih digabung', () {
      final ranges = SearchText.matchRanges('kesabaran', ['sabar', 'bara']);
      expect(ranges, [const MatchRange(2, 8)]);
    });
  });

  group('pencarian ayat', () {
    test('tidak dibatasi 100 hasil', () {
      final result = search.search('dan');
      expect(result.hits.length, greaterThan(4000));
    });

    test('"sholat" dan "salat" memberi hasil yang sama', () {
      final sholat = search.search('sholat').hits.map((h) => h.key).toList();
      final salat = search.search('salat').hits.map((h) => h.key).toList();
      expect(sholat, isNotEmpty);
      expect(sholat, salat);
    });

    test('"Al-Quran" menemukan ayat yang memuat "Alquran"', () {
      expect(search.search('Al-Quran').hits, isNotEmpty);
    });

    test('semua kata harus ada, frasa persis di urutan atas', () {
      final result = search.search('orang tua');
      expect(result.hits, isNotEmpty);
      expect(result.hits.first.level, MatchLevel.exact);
      for (final hit in result.hits) {
        final text = SearchText.fold(
          QuranService.translationOf(hit.surah, hit.verse),
        );
        expect(text, contains('orang'));
        expect(text, contains('tua'));
      }
      // urutan level tidak boleh mundur
      for (var i = 1; i < result.hits.length; i++) {
        expect(
          result.hits[i].level.index,
          greaterThanOrEqualTo(result.hits[i - 1].level.index),
        );
      }
    });

    test('kata utuh dipisahkan dari potongan kata', () {
      final result = search.search('lam');
      expect(result.wholeWordCount, lessThan(result.hits.length));
      expect(
        result.hits.where((h) => h.isWholeWord).map((h) => h.key),
        contains('2:1'),
      );
    });

    test('teks Arab bisa dicari tanpa harakat', () {
      final result = search.search('الرحمن');
      expect(result.query.arabic, isTrue);
      expect(result.hits.map((h) => h.key), contains('55:1'));
      final arabic = QuranService.arabicOf(55, 1);
      expect(result.query.rangesIn(arabic), isNotEmpty);
    });
  });

  group('rujukan dan nama surah', () {
    void expectReference(String input, int surah, int? verse) {
      final reference = search.search(input).reference;
      expect(reference, isNotNull, reason: input);
      expect(reference!.surah, surah, reason: input);
      expect(reference.verse, verse, reason: input);
    }

    test('format angka', () {
      expectReference('2:255', 2, 255);
      expectReference('2 255', 2, 255);
      expectReference('36', 36, null);
      expect(search.search('2:999').reference, isNull);
      expect(search.search('200').reference, isNull);
    });

    test('format nama surah + ayat', () {
      expectReference('baqarah 255', 2, 255);
      expectReference('QS. Al-Baqarah: 255', 2, 255);
      expectReference('surah yasin 12', 36, 12);
    });

    test('nama surah dengan berbagai ejaan', () {
      expect(search.search('yasin').surahs.first.number, 36);
      expect(search.search('Yaasiin').surahs.first.number, 36);
      expect(search.search('al kahfi').surahs.first.number, 18);
      expect(search.search('an nas').surahs.first.number, 114);
      expect(search.search('Al Masad').surahs.first.number, 111);
      expect(search.search('sabar').surahs, isEmpty);
    });
  });
}
