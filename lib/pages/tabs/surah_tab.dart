import 'package:flutter/material.dart';

import '../../core/search_text.dart';
import '../../models/surah.dart';
import '../../services/quran_service.dart';
import '../../widgets/surah_tile.dart';
import '../surah_detail_page.dart';

enum _PlaceFilter { all, makkiyah, madaniyah }

class SurahTab extends StatefulWidget {
  const SurahTab({super.key});

  @override
  State<SurahTab> createState() => _SurahTabState();
}

class _SurahTabState extends State<SurahTab> {
  final _search = TextEditingController();
  String _query = '';
  _PlaceFilter _filter = _PlaceFilter.all;

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  /// Nama dibandingkan dalam bentuk ringkas (tanpa spasi, tanda baca,
  /// huruf dobel), jadi "al-baqarah", "albaqarah", dan "Yaasiin" tetap cocok.
  /// Arti nama (bahasa Inggris) dan nomor surah juga bisa dipakai.
  List<Surah> get _surahs {
    final query = SearchText.compactName(_query);
    final meaning = SearchText.fold(_query);
    return QuranService.surahs.where((s) {
      final placeOk = switch (_filter) {
        _PlaceFilter.all => true,
        _PlaceFilter.makkiyah => s.isMakkiyah,
        _PlaceFilter.madaniyah => !s.isMakkiyah,
      };
      if (!placeOk) return false;
      if (query.isEmpty) return true;
      return '${s.number}' == _query.trim() ||
          s.searchNames.any((n) => SearchText.compactName(n).contains(query)) ||
          SearchText.fold(s.nameEnglish).contains(meaning);
    }).toList();
  }

  @override
  Widget build(BuildContext context) {
    final surahs = _surahs;

    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 4, 20, 12),
          child: TextField(
            controller: _search,
            onChanged: (value) => setState(() => _query = value),
            decoration: InputDecoration(
              hintText: 'Cari nama atau nomor surah',
              prefixIcon: const Icon(Icons.search),
              suffixIcon: _query.isEmpty
                  ? null
                  : IconButton(
                      tooltip: 'Hapus',
                      icon: const Icon(Icons.close),
                      onPressed: () {
                        _search.clear();
                        setState(() => _query = '');
                      },
                    ),
            ),
          ),
        ),
        SizedBox(
          height: 40,
          child: ListView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 20),
            children: [
              _chip('Semua', _PlaceFilter.all),
              _chip('Makkiyah', _PlaceFilter.makkiyah),
              _chip('Madaniyah', _PlaceFilter.madaniyah),
            ],
          ),
        ),
        const SizedBox(height: 8),
        Expanded(
          child: surahs.isEmpty
              ? const Center(child: Text('Surah tidak ditemukan'))
              : ListView.separated(
                  padding: const EdgeInsets.only(bottom: 16),
                  itemCount: surahs.length,
                  separatorBuilder: (context, index) =>
                      const Divider(indent: 76, endIndent: 20),
                  itemBuilder: (context, index) => SurahTile(
                    surah: surahs[index],
                    onTap: () => Navigator.of(context).push(
                      MaterialPageRoute(
                        builder: (_) => SurahDetailPage(
                          surahNumber: surahs[index].number,
                        ),
                      ),
                    ),
                  ),
                ),
        ),
      ],
    );
  }

  Widget _chip(String label, _PlaceFilter value) {
    return Padding(
      padding: const EdgeInsets.only(right: 8),
      child: ChoiceChip(
        label: Text(label),
        selected: _filter == value,
        showCheckmark: false,
        onSelected: (_) => setState(() => _filter = value),
      ),
    );
  }
}
