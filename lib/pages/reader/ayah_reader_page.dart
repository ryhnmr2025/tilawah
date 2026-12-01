import 'dart:async';

import 'package:flutter/material.dart';
import 'package:quran/quran.dart' as quran;
import 'package:scrollable_positioned_list/scrollable_positioned_list.dart';

import '../../models/ayah.dart';
import '../../models/verse_range.dart';
import '../../services/bookmark_service.dart';
import '../../services/recitation_controller.dart';
import '../../services/search_service.dart';
import '../../services/settings_controller.dart';
import '../../widgets/ayah_card.dart';
import '../../widgets/jump_to_verse_dialog.dart';
import '../../widgets/recitation_bar.dart';

/// Info untuk header di atas ayat (misalnya kartu judul surah).
class ReaderControls {
  /// True saat murottal berurutan (surah/juz) sedang berjalan.
  final bool isPlayingAll;
  final VoidCallback onPlayAll;

  const ReaderControls({required this.isPlayingAll, required this.onPlayAll});
}

/// Header yang ditampilkan di atas [ayah], atau null kalau tidak ada.
/// [previous] adalah ayat sebelumnya di daftar (null untuk ayat pertama).
typedef ReaderHeaderBuilder = Widget? Function(
  BuildContext context,
  Ayah ayah,
  Ayah? previous,
  ReaderControls controls,
);

/// Halaman baca yang dipakai bersama oleh halaman surah dan juz:
/// daftar ayat, lompat ayat, murottal berurutan dengan mini player,
/// penanda kata kunci, dan simpan otomatis posisi terakhir dibaca.
class AyahReaderPage extends StatefulWidget {
  final String title;
  final List<Ayah> ayahs;

  /// Kunci ayat ("2:255") tempat halaman dibuka. Ayat ini ditandai sebentar.
  final String? initialKey;

  /// Kata kunci pencarian yang ditandai di teks ayat.
  final SearchQuery? query;

  /// Tampilkan tombol putar semua di AppBar (untuk juz yang tidak
  /// punya kartu header dengan tombol putar).
  final bool showPlayAllAction;

  final ReaderHeaderBuilder? headerBuilder;

  const AyahReaderPage({
    super.key,
    required this.title,
    required this.ayahs,
    this.initialKey,
    this.query,
    this.showPlayAllAction = false,
    this.headerBuilder,
  });

  @override
  State<AyahReaderPage> createState() => _AyahReaderPageState();
}

class _AyahReaderPageState extends State<AyahReaderPage> {
  static const _markDuration = Duration(seconds: 3);

  late final List<Ayah> _ayahs = widget.ayahs;
  late final Map<String, int> _indexOf = {
    for (var i = 0; i < _ayahs.length; i++) _ayahs[i].key: i,
  };
  late final List<VerseRange> _ranges = _buildRanges();

  final _scroll = ItemScrollController();
  final _positions = ItemPositionsListener.create();
  final _recitation = RecitationController();
  late final StreamSubscription<String> _errorSub;
  late final AppLifecycleListener _lifecycle;

  late SearchQuery? _query = widget.query;
  String? _markedKey;
  Timer? _markTimer;
  String? _followedKey;

  /// Posisi baca disimpan otomatis hanya kalau pengguna benar-benar
  /// membaca (menggulir, lompat, atau memutar murottal), dan tidak
  /// menandai terakhir dibaca secara manual.
  bool _interacted = false;
  bool _markedManually = false;

  @override
  void initState() {
    super.initState();
    final initialKey = widget.initialKey;
    if (initialKey != null && _indexOf.containsKey(initialKey)) {
      _markedKey = initialKey;
      _startMarkTimer();
    }
    _recitation.addListener(_onRecitationChanged);
    _errorSub = _recitation.errors.listen(_showMessage);
    _lifecycle = AppLifecycleListener(onHide: _saveLastRead);
  }

  @override
  void dispose() {
    _saveLastRead();
    _markTimer?.cancel();
    _lifecycle.dispose();
    _errorSub.cancel();
    _recitation.removeListener(_onRecitationChanged);
    _recitation.dispose();
    super.dispose();
  }

  List<VerseRange> _buildRanges() {
    final ranges = <VerseRange>[];
    var start = 0;
    for (var i = 1; i <= _ayahs.length; i++) {
      if (i == _ayahs.length || _ayahs[i].surah != _ayahs[start].surah) {
        ranges.add(VerseRange(
          surah: _ayahs[start].surah,
          startVerse: _ayahs[start].number,
          endVerse: _ayahs[i - 1].number,
        ));
        start = i;
      }
    }
    return ranges;
  }

  int get _initialIndex => _indexOf[widget.initialKey] ?? 0;

  void _showMessage(String text) {
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(text)));
  }

  /// Tandai ayat tujuan sebentar, lalu kembali normal.
  void _mark(String key) {
    setState(() => _markedKey = key);
    _startMarkTimer();
  }

  void _startMarkTimer() {
    _markTimer?.cancel();
    _markTimer = Timer(_markDuration, () {
      if (mounted) setState(() => _markedKey = null);
    });
  }

  // ------------------------------------------------------------- gulir

  void _scrollToIndex(int index) {
    if (!_scroll.isAttached) return;
    _scroll.scrollTo(
      index: index,
      duration: const Duration(milliseconds: 450),
      curve: Curves.easeInOut,
    );
  }

  bool _isVisible(int index) => _positions.itemPositions.value.any(
        (p) =>
            p.index == index &&
            p.itemLeadingEdge >= 0 &&
            p.itemLeadingEdge <= 0.8,
      );

  /// Ayat paling atas yang masih terlihat di layar.
  Ayah? _topVisibleAyah() {
    final visible = _positions.itemPositions.value
        .where((p) => p.itemTrailingEdge > 0.1 && p.itemLeadingEdge < 1);
    if (visible.isEmpty) return null;
    final index = visible
        .map((p) => p.index)
        .reduce((a, b) => a < b ? a : b);
    return index < _ayahs.length ? _ayahs[index] : null;
  }

  void _saveLastRead() {
    if (!settings.autoLastRead || _markedManually || !_interacted) return;
    final ayah = _topVisibleAyah();
    if (ayah != null) BookmarkService.instance.setLastRead(ayah.key);
  }

  Future<void> _jumpToVerse() async {
    final result = await showJumpToVerseDialog(context, ranges: _ranges);
    if (result == null || !mounted) return;

    final (surah, verse) = result;
    final key = '$surah:$verse';
    final index = _indexOf[key];
    if (index == null) return;

    _interacted = true;
    _scrollToIndex(index);
    _mark(key);
  }

  // ----------------------------------------------------------- murottal

  void _onRecitationChanged() {
    final state = _recitation.value;
    final current = state.current;
    if (current == null) {
      _followedKey = null;
      return;
    }
    _interacted = true;

    // saat diputar berurutan, layar ikut ke ayat yang sedang dibaca
    if (state.continuous && current.key != _followedKey) {
      _followedKey = current.key;
      final index = _indexOf[current.key];
      if (index != null && !_isVisible(index)) _scrollToIndex(index);
    }
  }

  bool get _isPlayingAll {
    final state = _recitation.value;
    return state.isActive && state.continuous;
  }

  void _togglePlayAll() {
    if (_isPlayingAll) {
      _recitation.stop();
    } else {
      _recitation.playQueue(_ayahs);
    }
  }

  void _changeReciter(quran.Reciter reciter) {
    _recitation.stop();
    settings.setReciter(reciter);
  }

  // -------------------------------------------------------------- build

  @override
  Widget build(BuildContext context) {
    final query = _query;

    return Scaffold(
      appBar: AppBar(
        title: Text(widget.title),
        actions: [
          IconButton(
            tooltip: 'Lompat ke ayat',
            icon: const Icon(Icons.format_list_numbered),
            onPressed: _jumpToVerse,
          ),
          if (widget.showPlayAllAction)
            ValueListenableBuilder<RecitationState>(
              valueListenable: _recitation,
              builder: (context, _, _) => IconButton(
                tooltip: _isPlayingAll ? 'Hentikan murottal' : 'Putar murottal',
                icon: Icon(
                  _isPlayingAll
                      ? Icons.stop_circle_outlined
                      : Icons.play_circle_outline,
                ),
                onPressed: _togglePlayAll,
              ),
            ),
          PopupMenuButton<quran.Reciter>(
            tooltip: 'Pilih qari',
            icon: const Icon(Icons.record_voice_over_outlined),
            onSelected: _changeReciter,
            itemBuilder: (context) => [
              for (final reciter in quran.Reciter.values)
                CheckedPopupMenuItem(
                  value: reciter,
                  checked: reciter == settings.reciter,
                  child: Text(reciter.englishName),
                ),
            ],
          ),
        ],
        bottom: query == null
            ? null
            : _QueryBar(
                query: query,
                onClear: () => setState(() => _query = null),
              ),
      ),
      body: NotificationListener<UserScrollNotification>(
        onNotification: (_) {
          _interacted = true;
          return false;
        },
        child: ListenableBuilder(
          listenable: Listenable.merge([_recitation, settings]),
          builder: (context, _) {
            final state = _recitation.value;
            final controls = ReaderControls(
              isPlayingAll: _isPlayingAll,
              onPlayAll: _togglePlayAll,
            );

            return ScrollablePositionedList.builder(
              itemScrollController: _scroll,
              itemPositionsListener: _positions,
              initialScrollIndex: _initialIndex,
              padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
              itemCount: _ayahs.length,
              itemBuilder: (context, index) {
                final ayah = _ayahs[index];
                final header = widget.headerBuilder?.call(
                  context,
                  ayah,
                  index == 0 ? null : _ayahs[index - 1],
                  controls,
                );
                final card = Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: AyahCard(
                    ayah: ayah,
                    playback: state.statusOf(ayah),
                    onPlay: () => _recitation.toggleAyah(ayah),
                    onPlayFromHere: () =>
                        _recitation.playQueue(_ayahs, start: index),
                    onMarkedLastRead: () => _markedManually = true,
                    highlighted: ayah.key == _markedKey,
                    query: query,
                  ),
                );
                if (header == null) return card;
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [header, card],
                );
              },
            );
          },
        ),
      ),
      bottomNavigationBar: RecitationBar(controller: _recitation),
    );
  }
}

/// Baris kecil di bawah AppBar: kata kunci yang sedang ditandai.
class _QueryBar extends StatelessWidget implements PreferredSizeWidget {
  final SearchQuery query;
  final VoidCallback onClear;

  const _QueryBar({required this.query, required this.onClear});

  @override
  Size get preferredSize => const Size.fromHeight(44);

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 0, 8, 6),
      child: Row(
        children: [
          Icon(Icons.manage_search, size: 20, color: theme.colorScheme.primary),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              'Menandai "${query.raw}"',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: theme.textTheme.bodySmall,
            ),
          ),
          TextButton(onPressed: onClear, child: const Text('Hapus tanda')),
        ],
      ),
    );
  }
}
