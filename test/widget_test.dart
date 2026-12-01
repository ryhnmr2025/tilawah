import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:tilawah/core/app_info.dart';
import 'package:tilawah/main.dart';
import 'package:tilawah/pages/search_page.dart';
import 'package:tilawah/pages/tabs/bookmark_tab.dart';
import 'package:tilawah/services/auth_service.dart';
import 'package:tilawah/services/bookmark_service.dart';
import 'package:tilawah/services/recitation_controller.dart';
import 'package:tilawah/services/settings_controller.dart';

import 'helpers/fake_audio.dart';

void main() {
  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    await settings.load();
    RecitationController.audioFactory = FakeAudio.new;
  });

  test('versi di AppInfo sama dengan pubspec.yaml', () {
    final pubspec = File('pubspec.yaml').readAsStringSync();
    final version =
        RegExp(r'^version:\s*([\d.]+)', multiLine: true).firstMatch(pubspec);
    expect(version?.group(1), AppInfo.version);
  });

  testWidgets('splash lalu masuk ke halaman login', (tester) async {
    await tester.pumpWidget(const TilawahApp());
    expect(find.text('Tilawah'), findsOneWidget);

    await tester.pump(const Duration(seconds: 3));
    await tester.pumpAndSettle();
    expect(find.text('Masuk'), findsOneWidget);
  });

  testWidgets('sesi tersimpan langsung masuk beranda dengan bookmark akun',
      (tester) async {
    await tester.runAsync(() async {
      await AuthService.instance.register(
        name: 'Rayhan Tester',
        email: 'rayhan@mail.com',
        password: 'rahasia123',
      );
      await AuthService.instance.login(
        email: 'rayhan@mail.com',
        password: 'rahasia123',
      );
      await BookmarkService.instance.insert('2:255');
    });

    await tester.pumpWidget(const TilawahApp());
    await tester.pump(const Duration(seconds: 3));
    await tester.pumpAndSettle();

    expect(find.text('Rayhan Tester'), findsOneWidget);
    expect(BookmarkService.instance.bookmarks, ['2:255']);

    await tester.runAsync(AuthService.instance.logout);
    expect(BookmarkService.instance.bookmarks, isEmpty);
  });

  testWidgets('pencarian menampilkan semua hasil dan menandai kata kunci',
      (tester) async {
    await tester.pumpWidget(const MaterialApp(home: SearchPage()));
    await tester.enterText(find.byType(TextField), 'sholat');
    await tester.pump(const Duration(milliseconds: 400));
    await tester.pumpAndSettle();

    expect(find.textContaining('ayat memuat "sholat"'), findsOneWidget);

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
  });

  testWidgets('pencarian rujukan menawarkan buka ayat langsung',
      (tester) async {
    await tester.pumpWidget(const MaterialApp(home: SearchPage()));
    await tester.enterText(find.byType(TextField), 'baqarah 255');
    await tester.testTextInput.receiveAction(TextInputAction.search);
    await tester.pumpAndSettle();

    expect(find.text('Buka QS. Al-Baqarah: 255'), findsOneWidget);
    expect(find.text('Al-Baqarah'), findsOneWidget);
  });

  testWidgets('hapus bookmark bisa diurungkan', (tester) async {
    await tester.runAsync(() async {
      await BookmarkService.instance.loadFor('tester@mail.com');
      await BookmarkService.instance.insert('1:1');
      await BookmarkService.instance.insert('2:255');
    });

    await tester.pumpWidget(MaterialApp(
      home: Scaffold(body: BookmarkTab(onOpenSurahTab: () {})),
    ));
    expect(find.text('QS. Al-Baqarah: 255'), findsOneWidget);

    await tester.drag(find.text('QS. Al-Baqarah: 255'), const Offset(-600, 0));
    await tester.pumpAndSettle();
    expect(BookmarkService.instance.bookmarks, ['1:1']);
    expect(find.text('Urungkan'), findsOneWidget);

    await tester.tap(find.text('Urungkan'));
    await tester.pumpAndSettle();
    expect(BookmarkService.instance.bookmarks, ['2:255', '1:1']);
    expect(find.text('QS. Al-Baqarah: 255'), findsOneWidget);
  });
}
