import 'dart:async';

import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/foundation.dart';

import '../models/ayah.dart';
import 'quran_service.dart';
import 'settings_controller.dart';

/// Lapisan tipis di atas pemutar audio supaya [RecitationController]
/// bisa diuji tanpa plugin audio sungguhan.
abstract class RecitationAudio {
  /// Memutar [url] dari awal. Selesai setelah audio siap dan mulai berbunyi.
  Future<void> play(String url);
  Future<void> pause();
  Future<void> resume();
  Future<void> stop();
  Future<void> dispose();

  /// Berbunyi saat audio selesai diputar sampai habis.
  Stream<void> get onComplete;

  /// True saat pemutar berjalan, false saat dijeda dari luar aplikasi
  /// (misalnya ada telepon masuk).
  Stream<bool> get onPlayingChanged;
}

class _AudioPlayersBackend implements RecitationAudio {
  final AudioPlayer _player = AudioPlayer()..setReleaseMode(ReleaseMode.stop);

  @override
  Future<void> play(String url) => _player.play(UrlSource(url));

  @override
  Future<void> pause() => _player.pause();

  @override
  Future<void> resume() => _player.resume();

  @override
  Future<void> stop() => _player.stop();

  @override
  Future<void> dispose() => _player.dispose();

  @override
  Stream<void> get onComplete => _player.onPlayerComplete;

  @override
  Stream<bool> get onPlayingChanged => _player.onPlayerStateChanged
      .where((s) => s == PlayerState.playing || s == PlayerState.paused)
      .map((s) => s == PlayerState.playing);
}

enum RecitationStatus { idle, loading, playing, paused }

@immutable
class RecitationState {
  /// Daftar ayat yang diputar berurutan. Untuk putar satu ayat isinya satu.
  final List<Ayah> queue;
  final int index;
  final RecitationStatus status;

  /// True kalau sedang memutar surah/juz/"mulai ayat ini" secara berurutan.
  final bool continuous;

  const RecitationState({
    required this.queue,
    required this.index,
    required this.status,
    required this.continuous,
  });

  static const idle = RecitationState(
    queue: [],
    index: 0,
    status: RecitationStatus.idle,
    continuous: false,
  );

  bool get isActive => status != RecitationStatus.idle;
  bool get isLoading => status == RecitationStatus.loading;
  bool get isPlaying => status == RecitationStatus.playing;
  bool get isPaused => status == RecitationStatus.paused;

  Ayah? get current => isActive ? queue[index] : null;

  bool get hasPrevious => isActive && continuous && index > 0;
  bool get hasNext => isActive && continuous && index + 1 < queue.length;

  bool isCurrent(Ayah ayah) => current?.key == ayah.key;

  /// Status untuk satu ayat tertentu (idle kalau bukan ayat itu).
  RecitationStatus statusOf(Ayah ayah) =>
      isCurrent(ayah) ? status : RecitationStatus.idle;

  RecitationState copyWith({RecitationStatus? status, int? index}) =>
      RecitationState(
        queue: queue,
        index: index ?? this.index,
        status: status ?? this.status,
        continuous: continuous,
      );
}

/// Pemutar murottal per ayat. Bisa memutar satu ayat, atau daftar ayat
/// berurutan (lanjut otomatis ke ayat berikutnya).
///
/// Audio satu surah utuh hanya tersedia untuk sebagian qari, sedangkan
/// audio per ayat tersedia untuk semua qari, jadi semua mode memakai
/// audio per ayat.
class RecitationController extends ValueNotifier<RecitationState> {
  RecitationController({RecitationAudio? audio})
      : _audio = audio ?? audioFactory(),
        super(RecitationState.idle) {
    // Kesalahan dari plugin sudah ditangani lewat Future play(),
    // jadi di stream cukup diabaikan agar tidak jadi error tak tertangani.
    _subscriptions = [
      _audio.onComplete.listen(
        (_) => _handleComplete(),
        onError: (Object _) {},
      ),
      _audio.onPlayingChanged.listen(
        _handlePlayingChanged,
        onError: (Object _) {},
      ),
    ];
  }

  /// Bisa diganti di test supaya tidak memanggil plugin audio.
  static RecitationAudio Function() audioFactory = _AudioPlayersBackend.new;

  static const errorMessage =
      'Audio gagal dimuat. Periksa koneksi internet lalu coba lagi.';

  final RecitationAudio _audio;
  late final List<StreamSubscription<Object?>> _subscriptions;
  final _errors = StreamController<String>.broadcast();

  /// Naik setiap ada permintaan baru, supaya hasil permintaan lama
  /// (misalnya audio yang telat dimuat) diabaikan.
  int _request = 0;
  bool _disposed = false;

  /// Pesan kesalahan untuk ditampilkan sebagai SnackBar.
  Stream<String> get errors => _errors.stream;

  /// Putar satu ayat saja.
  Future<void> playSingle(Ayah ayah) => _start([ayah], 0, continuous: false);

  /// Putar [queue] berurutan mulai dari [start].
  Future<void> playQueue(List<Ayah> queue, {int start = 0}) {
    if (queue.isEmpty) return Future.value();
    return _start(queue, start.clamp(0, queue.length - 1), continuous: true);
  }

  /// Aksi tombol putar di kartu ayat:
  /// - ayat yang sama: jeda / lanjut / batal memuat
  /// - sedang putar berurutan: pindah ke ayat itu dan lanjut berurutan
  /// - selain itu: putar ayat itu saja
  Future<void> toggleAyah(Ayah ayah) {
    final state = value;
    if (state.isCurrent(ayah)) {
      return switch (state.status) {
        RecitationStatus.playing => pause(),
        RecitationStatus.paused => resume(),
        _ => stop(),
      };
    }
    if (state.isActive && state.continuous) {
      final index = state.queue.indexWhere((a) => a.key == ayah.key);
      if (index >= 0) return _start(state.queue, index, continuous: true);
    }
    return playSingle(ayah);
  }

  Future<void> pause() async {
    if (!value.isPlaying) return;
    await _audio.pause();
    if (!_disposed && value.isPlaying) {
      value = value.copyWith(status: RecitationStatus.paused);
    }
  }

  Future<void> resume() async {
    if (!value.isPaused) return;
    await _audio.resume();
    if (!_disposed && value.isPaused) {
      value = value.copyWith(status: RecitationStatus.playing);
    }
  }

  Future<void> next() async {
    final state = value;
    if (state.hasNext) {
      await _start(state.queue, state.index + 1, continuous: true);
    }
  }

  Future<void> previous() async {
    final state = value;
    if (state.hasPrevious) {
      await _start(state.queue, state.index - 1, continuous: true);
    }
  }

  Future<void> stop() async {
    _request++;
    if (_disposed || !value.isActive) return;
    value = RecitationState.idle;
    await _audio.stop();
  }

  Future<void> _start(
    List<Ayah> queue,
    int index, {
    required bool continuous,
  }) async {
    final request = ++_request;
    value = RecitationState(
      queue: queue,
      index: index,
      status: RecitationStatus.loading,
      continuous: continuous,
    );

    final ayah = queue[index];
    final url =
        QuranService.verseAudioUrl(ayah.surah, ayah.number, settings.reciter);
    try {
      await _audio.stop();
      if (request != _request) return;
      await _audio.play(url);
      if (request != _request) return;
      value = value.copyWith(status: RecitationStatus.playing);
    } catch (_) {
      if (request != _request) return;
      value = RecitationState.idle;
      _errors.add(errorMessage);
    }
  }

  void _handleComplete() {
    final state = value;
    if (_disposed || !state.isActive) return;
    if (state.hasNext) {
      _start(state.queue, state.index + 1, continuous: true);
    } else {
      _request++;
      value = RecitationState.idle;
    }
  }

  void _handlePlayingChanged(bool playing) {
    final state = value;
    if (_disposed) return;
    if (!playing && state.isPlaying) {
      value = state.copyWith(status: RecitationStatus.paused);
    } else if (playing && state.isPaused) {
      value = state.copyWith(status: RecitationStatus.playing);
    }
  }

  @override
  void dispose() {
    _disposed = true;
    _request++;
    for (final sub in _subscriptions) {
      sub.cancel();
    }
    _errors.close();
    _audio.dispose();
    super.dispose();
  }
}
