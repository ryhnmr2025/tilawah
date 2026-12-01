// Generator ikon aplikasi (Android + web) dari desain AppLogo:
// kotak hijau dengan ikon buku emas.
//
// Jalankan dari folder proyek:
//   flutter test tool/generate_icons_test.dart
//
// Dibuat sebagai "test" karena butuh mesin render Flutter, tapi letaknya
// di tool/ supaya tidak ikut berjalan saat `flutter test` biasa.
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tilawah/core/app_colors.dart';

const _glyph = Icons.auto_stories_rounded;
const _gradientEnd = Color(0xFF138A74);

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('generate app icons', () async {
    final font = File(
      '${Platform.environment['FLUTTER_ROOT'] ?? _flutterRoot()}'
      '/bin/cache/artifacts/material_fonts/materialicons-regular.otf',
    );
    final loader = FontLoader('MaterialIcons')
      ..addFont(Future.value(ByteData.sublistView(font.readAsBytesSync())));
    await loader.load();

    const res = 'android/app/src/main/res';
    const densities = {
      'mdpi': 1.0,
      'hdpi': 1.5,
      'xhdpi': 2.0,
      'xxhdpi': 3.0,
      'xxxhdpi': 4.0,
    };

    for (final MapEntry(key: name, value: scale) in densities.entries) {
      // ikon lama (sebelum Android 8): 48dp, kotak membulat
      await _write(
        '$res/mipmap-$name/ic_launcher.png',
        (48 * scale).round(),
        (canvas, size) => _paintRounded(canvas, size),
      );
      // ikon adaptif: lapisan depan 108dp, ikon di area aman tengah
      await _write(
        '$res/drawable-$name/ic_launcher_foreground.png',
        (108 * scale).round(),
        (canvas, size) => _paintGlyph(canvas, size, 0.50, AppColors.gold),
      );
      await _write(
        '$res/drawable-$name/ic_launcher_monochrome.png',
        (108 * scale).round(),
        (canvas, size) => _paintGlyph(canvas, size, 0.50, Colors.white),
      );
    }

    await _write('web/favicon.png', 32, _paintRounded);
    await _write('web/icons/Icon-192.png', 192, _paintRounded);
    await _write('web/icons/Icon-512.png', 512, _paintRounded);
    await _write('web/icons/Icon-maskable-192.png', 192, _paintMaskable);
    await _write('web/icons/Icon-maskable-512.png', 512, _paintMaskable);
  });
}

String _flutterRoot() {
  // .../flutter/bin/cache/dart-sdk/bin/dart -> .../flutter
  return File(Platform.resolvedExecutable).parent.parent.parent.parent.parent
      .path;
}

Paint _background(double size) => Paint()
  ..shader = ui.Gradient.linear(
    Offset.zero,
    Offset(size, size),
    const [AppColors.primary, _gradientEnd],
  );

void _paintRounded(Canvas canvas, double size) {
  final rect = Rect.fromLTWH(0, 0, size, size);
  canvas.drawRRect(
    RRect.fromRectAndRadius(rect, Radius.circular(size * 0.24)),
    _background(size),
  );
  _paintGlyph(canvas, size, 0.62, AppColors.gold);
}

void _paintMaskable(Canvas canvas, double size) {
  canvas.drawRect(Rect.fromLTWH(0, 0, size, size), _background(size));
  _paintGlyph(canvas, size, 0.48, AppColors.gold);
}

void _paintGlyph(Canvas canvas, double size, double fraction, Color color) {
  final painter = TextPainter(
    textDirection: TextDirection.ltr,
    text: TextSpan(
      text: String.fromCharCode(_glyph.codePoint),
      style: TextStyle(
        fontFamily: 'MaterialIcons',
        fontSize: size * fraction,
        color: color,
        height: 1,
      ),
    ),
  )..layout();
  painter.paint(
    canvas,
    Offset((size - painter.width) / 2, (size - painter.height) / 2),
  );
  painter.dispose();
}

Future<void> _write(
  String path,
  int size,
  void Function(Canvas canvas, double size) paint,
) async {
  final recorder = ui.PictureRecorder();
  paint(Canvas(recorder), size.toDouble());
  final picture = recorder.endRecording();
  final image = await picture.toImage(size, size);
  final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
  picture.dispose();
  image.dispose();

  final file = File(path)..createSync(recursive: true);
  file.writeAsBytesSync(bytes!.buffer.asUint8List());
}
