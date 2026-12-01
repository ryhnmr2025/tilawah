import 'dart:async';

import 'package:tilawah/services/recitation_controller.dart';

/// Pengganti pemutar audio untuk test: tidak memanggil plugin,
/// dan "selesai diputar" dipicu manual lewat [finish].
class FakeAudio implements RecitationAudio {
  final played = <String>[];
  final calls = <String>[];

  /// Kalau true, panggilan [play] berikutnya gagal (mensimulasikan offline).
  bool failNext = false;

  /// Kalau diisi, [play] menunggu completer ini (mensimulasikan loading).
  Completer<void>? hold;

  final _complete = StreamController<void>.broadcast();
  final _playing = StreamController<bool>.broadcast();

  @override
  Future<void> play(String url) async {
    played.add(url);
    calls.add('play');
    if (failNext) {
      failNext = false;
      throw Exception('network');
    }
    final wait = hold;
    if (wait != null) await wait.future;
  }

  @override
  Future<void> pause() async => calls.add('pause');

  @override
  Future<void> resume() async => calls.add('resume');

  @override
  Future<void> stop() async => calls.add('stop');

  @override
  Future<void> dispose() async {
    calls.add('dispose');
    await _complete.close();
    await _playing.close();
  }

  @override
  Stream<void> get onComplete => _complete.stream;

  @override
  Stream<bool> get onPlayingChanged => _playing.stream;

  /// Audio yang sedang diputar selesai.
  void finish() => _complete.add(null);

  /// Pemutar dijeda/dilanjutkan dari luar aplikasi.
  void externalPlaying(bool playing) => _playing.add(playing);
}

/// Menunggu semua future/microtask yang tertunda selesai.
Future<void> settle() async {
  for (var i = 0; i < 10; i++) {
    await Future<void>.delayed(Duration.zero);
  }
}
