import 'package:flutter/material.dart';

import '../core/app_colors.dart';
import '../core/app_theme.dart';
import '../models/surah.dart';
import '../services/quran_service.dart';
import '../services/search_service.dart';
import '../services/settings_controller.dart';
import 'reader/ayah_reader_page.dart';

class SurahDetailPage extends StatelessWidget {
  final int surahNumber;

  /// Kalau diisi, halaman langsung dibuka di ayat ini.
  final int? initialVerse;

  /// Kata kunci pencarian yang ditandai di teks ayat.
  final SearchQuery? query;

  const SurahDetailPage({
    super.key,
    required this.surahNumber,
    this.initialVerse,
    this.query,
  });

  @override
  Widget build(BuildContext context) {
    final surah = QuranService.surah(surahNumber);
    final verse = initialVerse;

    return AyahReaderPage(
      title: surah.name,
      ayahs: QuranService.ayahsOfSurah(surahNumber),
      initialKey: verse == null ? null : '$surahNumber:$verse',
      query: query,
      headerBuilder: (context, ayah, previous, controls) => previous == null
          ? _SurahHeader(
              surah: surah,
              isPlaying: controls.isPlayingAll,
              onPlay: controls.onPlayAll,
            )
          : null,
    );
  }
}

class _SurahHeader extends StatelessWidget {
  final Surah surah;
  final bool isPlaying;
  final VoidCallback onPlay;

  const _SurahHeader({
    required this.surah,
    required this.isPlaying,
    required this.onPlay,
  });

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    const white = Colors.white;

    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      padding: const EdgeInsets.fromLTRB(20, 22, 20, 20),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(20),
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [AppColors.primary, Color(0xFF138A74)],
        ),
      ),
      child: Column(
        children: [
          Text(
            surah.nameArabic,
            textDirection: TextDirection.rtl,
            style: const TextStyle(
              fontFamily: 'Amiri',
              fontSize: 34,
              color: white,
            ),
          ),
          Text(
            surah.name,
            style: textTheme.titleLarge?.copyWith(color: white),
          ),
          Text(
            surah.nameEnglish,
            style: textTheme.bodySmall?.copyWith(
              color: white.withValues(alpha: 0.8),
            ),
          ),
          const SizedBox(height: 10),
          Text(
            '${surah.placeLabel} · ${surah.verseCount} ayat',
            style: textTheme.labelMedium?.copyWith(color: AppColors.gold),
          ),
          if (QuranService.showBasmala(surah.number)) ...[
            const SizedBox(height: 8),
            Divider(color: white.withValues(alpha: 0.25)),
            Text(
              QuranService.basmala,
              textDirection: TextDirection.rtl,
              style: const TextStyle(
                fontFamily: AppTheme.arabicFont,
                fontSize: 24,
                height: 2,
                color: white,
              ),
            ),
          ],
          const SizedBox(height: 12),
          FilledButton.icon(
            style: FilledButton.styleFrom(
              backgroundColor: white,
              foregroundColor: AppColors.primary,
              minimumSize: const Size(64, 44),
            ),
            onPressed: onPlay,
            icon: Icon(isPlaying ? Icons.stop_rounded : Icons.play_arrow_rounded),
            label: Text(
              isPlaying
                  ? 'Hentikan murottal'
                  : 'Putar murottal · ${settings.reciter.englishName}',
            ),
          ),
        ],
      ),
    );
  }
}
