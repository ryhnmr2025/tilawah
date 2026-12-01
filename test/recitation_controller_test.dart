import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:tilawah/services/quran_service.dart';
import 'package:tilawah/services/recitation_controller.dart';

import 'helpers/fake_audio.dart';

void main() {
  late FakeAudio audio;
  late RecitationController controller;

  setUp(() {
    audio = FakeAudio();
    controller = RecitationController(audio: audio);
  });

  tearDown(() => controller.dispose());

  final fatihah = QuranService.ayahsOfSurah(1);

  test('putar satu ayat lalu berhenti saat selesai', () async {
    await controller.playSingle(fatihah[0]);
    expect(controller.value.isPlaying, isTrue);
    expect(controller.value.continuous, isFalse);
    expect(audio.played.single, endsWith('/1.mp3'));

    audio.finish();
    await settle();
    expect(controller.value.isActive, isFalse);
  });

  test('putar surah berlanjut otomatis sampai ayat terakhir', () async {
    await controller.playQueue(fatihah);
    for (var i = 1; i < fatihah.length; i++) {
      audio.finish();
      await settle();
      expect(controller.value.index, i);
      expect(controller.value.isPlaying, isTrue);
    }
    audio.finish();
    await settle();
    expect(controller.value.isActive, isFalse);
    expect(audio.played.length, 7);
  });

  test('jeda, lanjut, berikutnya, sebelumnya', () async {
    await controller.playQueue(fatihah, start: 2);
    await controller.toggleAyah(fatihah[2]);
    expect(controller.value.isPaused, isTrue);
    await controller.toggleAyah(fatihah[2]);
    expect(controller.value.isPlaying, isTrue);

    await controller.next();
    expect(controller.value.index, 3);
    await controller.previous();
    await controller.previous();
    expect(controller.value.index, 1);
  });

  test('ketuk ayat lain saat putar berurutan memindah posisi antrean', () async {
    await controller.playQueue(fatihah);
    await controller.toggleAyah(fatihah[4]);
    expect(controller.value.continuous, isTrue);
    expect(controller.value.index, 4);
  });

  test('gagal memuat memberi pesan dan kembali idle', () async {
    final messages = <String>[];
    final sub = controller.errors.listen(messages.add);
    audio.failNext = true;

    await controller.playSingle(fatihah[0]);
    await settle();
    expect(controller.value.isActive, isFalse);
    expect(messages, [RecitationController.errorMessage]);
    await sub.cancel();
  });

  test('audio lama yang telat dimuat tidak menimpa permintaan baru', () async {
    final slow = Completer<void>();
    audio.hold = slow;
    final first = controller.playSingle(fatihah[0]);
    await settle();
    expect(controller.value.isLoading, isTrue);

    audio.hold = null;
    await controller.playSingle(fatihah[3]);
    slow.complete();
    await first;

    expect(controller.value.current?.key, fatihah[3].key);
    expect(controller.value.isPlaying, isTrue);
  });

  test('dijeda dari luar aplikasi ikut tercermin', () async {
    await controller.playSingle(fatihah[0]);
    audio.externalPlaying(false);
    await settle();
    expect(controller.value.isPaused, isTrue);
    audio.externalPlaying(true);
    await settle();
    expect(controller.value.isPlaying, isTrue);
  });

  test('stop mengosongkan status', () async {
    await controller.playQueue(fatihah);
    await controller.stop();
    expect(controller.value.isActive, isFalse);
    audio.finish();
    await settle();
    expect(controller.value.isActive, isFalse);
  });
}
