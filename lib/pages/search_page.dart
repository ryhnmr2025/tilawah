import 'dart:async';

import 'package:flutter/material.dart';

import '../core/app_theme.dart';
import '../core/validators.dart';
import '../services/quran_service.dart';
import '../services/search_service.dart';
import '../widgets/highlighted_text.dart';
import '../widgets/surah_tile.dart';
import 'surah_detail_page.dart';

class SearchPage extends StatefulWidget {
  const SearchPage({super.key});

  @override
  State<SearchPage> createState() => _SearchPageState();
}

class _SearchPageState extends State<SearchPage> {
  final _controller = TextEditingController();
  Timer? _debounce;
  SearchResult? _result;
  bool _wholeWordOnly = false;

  static const _examples = [
    'sabar',
    'orang tua',
    'sholat',
    'Yasin',
    '2:255',
    'الرحمن',
  ];

  @override
  void dispose() {
    _debounce?.cancel();
    _controller.dispose();
    super.dispose();
  }

  void _onChanged(String value) {
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 350), () => _search(value));
    setState(() {}); // tombol hapus ikut muncul/hilang
  }

  void _search(String input) {
    _debounce?.cancel();
    final text = input.trim();
    setState(() {
      _result = text.isEmpty ? null : SearchService.instance.search(text);
    });
  }

  void _useExample(String word) {
    _controller.text = word;
    _search(word);
  }

  void _clear() {
    _controller.clear();
    _search('');
  }

  void _openVerse(int surah, int? verse, {SearchQuery? query}) {
    FocusScope.of(context).unfocus();
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => SurahDetailPage(
          surahNumber: surah,
          initialVerse: verse,
          query: query,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final result = _result;

    return Scaffold(
      appBar: AppBar(title: const Text('Cari')),
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 4, 20, 8),
            child: TextField(
              controller: _controller,
              autofocus: true,
              textInputAction: TextInputAction.search,
              onChanged: _onChanged,
              onSubmitted: _search,
              decoration: InputDecoration(
                hintText: 'Kata, teks Arab, nama surah, atau 2:255',
                prefixIcon: const Icon(Icons.search),
                suffixIcon: _controller.text.isEmpty
                    ? null
                    : IconButton(
                        tooltip: 'Hapus',
                        icon: const Icon(Icons.close),
                        onPressed: _clear,
                      ),
              ),
            ),
          ),
          Expanded(
            child: result == null
                ? _Intro(onExample: _useExample)
                : _Results(
                    result: result,
                    wholeWordOnly: _wholeWordOnly,
                    onWholeWordChanged: (value) =>
                        setState(() => _wholeWordOnly = value),
                    onOpen: _openVerse,
                  ),
          ),
        ],
      ),
    );
  }
}

class _Intro extends StatelessWidget {
  final ValueChanged<String> onExample;

  const _Intro({required this.onExample});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final muted = theme.textTheme.bodySmall?.copyWith(
      color: theme.colorScheme.onSurfaceVariant,
    );

    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 4, 20, 24),
      children: [
        Text(
          'Pencarian mencakup seluruh ${formatNumber(QuranService.totalVerse)} '
          'ayat: terjemahan Indonesia, teks Arab (tanpa harakat juga bisa), '
          'nama surah, dan rujukan seperti "2:255" atau "baqarah 255". '
          'Ejaan seperti "sholat" atau "Al-Quran" ikut dikenali.',
          style: muted,
        ),
        const SizedBox(height: 14),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            for (final word in _SearchPageState._examples)
              ActionChip(label: Text(word), onPressed: () => onExample(word)),
          ],
        ),
      ],
    );
  }
}

class _Results extends StatelessWidget {
  final SearchResult result;
  final bool wholeWordOnly;
  final ValueChanged<bool> onWholeWordChanged;
  final void Function(int surah, int? verse, {SearchQuery? query}) onOpen;

  const _Results({
    required this.result,
    required this.wholeWordOnly,
    required this.onWholeWordChanged,
    required this.onOpen,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final reference = result.reference;
    final query = result.query;
    final hits = wholeWordOnly
        ? result.hits.where((h) => h.isWholeWord).toList()
        : result.hits;
    final wholeWordCount = result.wholeWordCount;

    if (result.isEmpty) {
      return Padding(
        padding: const EdgeInsets.all(32),
        child: Text(
          'Tidak ada hasil untuk "${query.raw}". Coba kata lain atau '
          'periksa ejaannya.',
          textAlign: TextAlign.center,
          style: theme.textTheme.bodyMedium?.copyWith(
            color: colors.onSurfaceVariant,
          ),
        ),
      );
    }

    return CustomScrollView(
      slivers: [
        if (reference != null)
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 4, 20, 12),
              child: Card(
                clipBehavior: Clip.antiAlias,
                color: colors.primary.withValues(alpha: 0.08),
                child: ListTile(
                  leading: Icon(Icons.near_me_outlined, color: colors.primary),
                  title: Text(_referenceLabel(reference)),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () => onOpen(reference.surah, reference.verse),
                ),
              ),
            ),
          ),
        if (result.surahs.isNotEmpty) ...[
          _sectionTitle(context, 'Surah'),
          SliverList.list(
            children: [
              for (final surah in result.surahs.take(6))
                SurahTile(
                  surah: surah,
                  onTap: () => onOpen(surah.number, null),
                ),
            ],
          ),
        ],
        if (result.hits.isNotEmpty) ...[
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 12, 20, 8),
              child: Wrap(
                crossAxisAlignment: WrapCrossAlignment.center,
                spacing: 12,
                runSpacing: 8,
                children: [
                  Text(
                    '${formatNumber(result.hits.length)} ayat memuat '
                    '"${query.raw}"',
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: colors.onSurfaceVariant,
                    ),
                  ),
                  if (wholeWordCount < result.hits.length)
                    FilterChip(
                      label: Text('Kata utuh saja ($wholeWordCount)'),
                      selected: wholeWordOnly,
                      onSelected: onWholeWordChanged,
                    ),
                ],
              ),
            ),
          ),
          SliverPadding(
            padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
            sliver: SliverList.separated(
              itemCount: hits.length,
              separatorBuilder: (context, index) => const SizedBox(height: 10),
              itemBuilder: (context, index) => _HitCard(
                hit: hits[index],
                query: query,
                onTap: () =>
                    onOpen(hits[index].surah, hits[index].verse, query: query),
              ),
            ),
          ),
        ],
      ],
    );
  }

  String _referenceLabel(VerseReference reference) {
    final surah = QuranService.surah(reference.surah);
    final verse = reference.verse;
    return verse == null
        ? 'Buka surah ${surah.name}'
        : 'Buka QS. ${surah.name}: $verse';
  }

  Widget _sectionTitle(BuildContext context, String text) {
    return SliverToBoxAdapter(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 4, 20, 4),
        child: Text(text, style: Theme.of(context).textTheme.titleSmall),
      ),
    );
  }
}

class _HitCard extends StatelessWidget {
  final SearchHit hit;
  final SearchQuery query;
  final VoidCallback onTap;

  const _HitCard({
    required this.hit,
    required this.query,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final translation = QuranService.translationOf(hit.surah, hit.verse);

    return Card(
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                'QS. ${QuranService.surah(hit.surah).name}: ${hit.verse}',
                style: theme.textTheme.titleSmall?.copyWith(
                  color: colors.primary,
                ),
              ),
              const SizedBox(height: 6),
              if (query.arabic) ...[
                HighlightedText(
                  QuranService.arabicOf(hit.surah, hit.verse),
                  query: query,
                  textAlign: TextAlign.right,
                  textDirection: TextDirection.rtl,
                  style: TextStyle(
                    fontFamily: AppTheme.arabicFont,
                    fontSize: 22,
                    height: 2,
                    color: colors.onSurface,
                  ),
                ),
                Text(
                  translation,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: colors.onSurfaceVariant,
                  ),
                ),
              ] else
                HighlightedText(
                  translation,
                  query: query,
                  style: theme.textTheme.bodyMedium,
                ),
            ],
          ),
        ),
      ),
    );
  }
}
