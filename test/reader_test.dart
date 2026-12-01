import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:quran/quran.dart' as quran;
import 'package:shared_preferences/shared_preferences.dart';
import 'package:tilawah/pages/juz_detail_page.dart';
import 'package:tilawah/pages/surah_detail_page.dart';
import 'package:tilawah/services/bookmark_service.dart';
import 'package:tilawah/services/quran_service.dart';
import 'package:tilawah/services/recitation_controller.dart';
import 'package:tilawah/services/search_service.dart';
import 'package:tilawah/services/settings_controller.dart';

import 'helpers/fake_audio.dart';

void main() {
  late FakeAudio audio;

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    await settings.load();
    await BookmarkService.instance.loadFor('tester@mail.com');
    audio = FakeAudio();
    RecitationController.audioFactory = () => audio;
  });

  Future<void> pumpPage(WidgetTester tester, Widget page) async {
    await tester.pumpWidget(MaterialApp(home: page));
    await tester.pumpAndSettle();
  }

  Future<void> openJumpDialog(WidgetTester tester) async {
    await tester.tap(find.byTooltip('Lompat ke ayat'));
    await tester.pumpAndSettle();
  }

  group('lompat ayat', () {
    testWidgets('lewat tombol Lompat', (tester) async {
      await pumpPage(tester, const SurahDetailPage(surahNumber: 2));
      expect(find.text('255'), findsNothing);

      await openJumpDialog(tester);
      await tester.enterText(find.byType(TextField), '255');
      await tester.tap(find.text('Lompat'));
      await tester.pumpAndSettle();

      expect(tester.takeException(), isNull);
      expect(find.byType(AlertDialog), findsNothing);
      expect(find.text('255'), findsOneWidget);
    });

    testWidgets('lewat tombol enter di keyboard', (tester) async {
      await pumpPage(tester, const SurahDetailPage(surahNumber: 2));
      await openJumpDialog(tester);
      await tester.enterText(find.byType(TextField), '100');
      await tester.testTextInput.receiveAction(TextInputAction.go);
      await tester.pumpAndSettle();

      expect(tester.takeException(), isNull);
      expect(find.text('100'), findsOneWidget);
    });

    testWidgets('nomor di luar rentang ditolak dengan pesan', (tester) async {
      await pumpPage(tester, const SurahDetailPage(surahNumber: 1));
      await openJumpDialog(tester);
      await tester.enterText(find.byType(TextField), '9');
      await tester.tap(find.text('Lompat'));
      await tester.pumpAndSettle();

      expect(find.byType(AlertDialog), findsOneWidget);
      expect(find.text('Masukkan nomor ayat 1 - 7'), findsOneWidget);

      await tester.tap(find.text('Batal'));
      await tester.pumpAndSettle();
      expect(find.byType(AlertDialog), findsNothing);
    });

    testWidgets('di halaman juz bisa pilih surah dulu', (tester) async {
      await pumpPage(tester, JuzDetailPage(juz: QuranService.juz(30)));
      await openJumpDialog(tester);

      // dropdown awalnya berisi surah pertama di juz 30
      await tester.tap(find.text("An-Naba' (1-40)"));
      await tester.pumpAndSettle();
      await tester.tap(find.text("'Abasa (1-42)").last);
      await tester.pumpAndSettle();

      await tester.enterText(find.byType(TextField), '24');
      await tester.tap(find.text('Lompat'));
      await tester.pumpAndSettle();

      expect(tester.takeException(), isNull);
      final target = '24. ${QuranService.translationOf(80, 24)}';
      expect(find.text(target), findsOneWidget);
    });
  });

  group('murottal', () {
    testWidgets('putar surah memutar ayat berurutan dengan mini player',
        (tester) async {
      await pumpPage(tester, const SurahDetailPage(surahNumber: 1));
      await tester.tap(find.textContaining('Putar murottal'));
      await tester.pumpAndSettle();

      expect(find.text('Al-Fatihah · Ayat 1'), findsOneWidget);
      expect(find.textContaining('1 dari 7 ayat'), findsOneWidget);
      expect(find.text('Hentikan murottal'), findsOneWidget);

      audio.finish();
      await tester.pumpAndSettle();
      expect(find.text('Al-Fatihah · Ayat 2'), findsOneWidget);

      await tester.tap(find.byTooltip('Hentikan'));
      await tester.pumpAndSettle();
      expect(find.textContaining('Al-Fatihah · Ayat'), findsNothing);
    });

    testWidgets('semua qari dipakai lewat audio per ayat', (tester) async {
      await pumpPage(tester, const SurahDetailPage(surahNumber: 1));
      await tester.tap(find.byTooltip('Pilih qari'));
      await tester.pumpAndSettle();
      await tester.tap(find.byWidgetPredicate(
        (w) => w is CheckedPopupMenuItem && w.value == quran.Reciter.arMinshawi,
      ));
      await tester.pumpAndSettle();

      await tester.tap(find.textContaining('Putar murottal'));
      await tester.pumpAndSettle();
      expect(
        audio.played.last,
        'https://cdn.islamic.network/quran/audio/128/ar.minshawi/1.mp3',
      );
    });

    testWidgets('pesan error saat audio gagal dimuat', (tester) async {
      audio.failNext = true;
      await pumpPage(tester, const SurahDetailPage(surahNumber: 1));
      await tester.tap(find.byTooltip('Putar ayat').first);
      await tester.pumpAndSettle();

      expect(find.text(RecitationController.errorMessage), findsOneWidget);
    });
  });

  testWidgets('kata kunci dari pencarian ditandai di halaman surah',
      (tester) async {
    await pumpPage(
      tester,
      SurahDetailPage(
        surahNumber: 2,
        initialVerse: 153,
        query: SearchQuery.parse('sabar'),
      ),
    );

    final highlighted = find.byWidgetPredicate((widget) {
      if (widget is! RichText) return false;
      var found = false;
      widget.text.visitChildren((span) {
        if (span is TextSpan && span.style?.backgroundColor != null) {
          found = true;
          return false;
        }
        return true;
      });
      return found;
    });
    expect(highlighted, findsWidgets);
    expect(find.text('Menandai "sabar"'), findsOneWidget);

    await tester.tap(find.text('Hapus tanda'));
    await tester.pumpAndSettle();
    expect(highlighted, findsNothing);

    // lewati penanda ayat tujuan (3 detik)
    await tester.pump(const Duration(seconds: 4));
  });

  testWidgets('posisi baca tersimpan otomatis setelah menggulir',
      (tester) async {
    await pumpPage(tester, const SurahDetailPage(surahNumber: 2));
    await tester.drag(find.byType(Scrollable).first, const Offset(0, -1500));
    await tester.pumpAndSettle();

    await tester.pumpWidget(const SizedBox());
    final lastRead = BookmarkService.instance.lastRead;
    expect(lastRead, isNotNull);
    expect(lastRead, startsWith('2:'));
    expect(lastRead, isNot('2:1'));
  });

  testWidgets('tidak menimpa posisi baca kalau hanya dibuka sekilas',
      (tester) async {
    await BookmarkService.instance.setLastRead('18:10');
    await pumpPage(tester, const SurahDetailPage(surahNumber: 2));
    await tester.pumpWidget(const SizedBox());
    expect(BookmarkService.instance.lastRead, '18:10');
  });
}
