import 'package:flutter/material.dart';

import '../../core/app_colors.dart';
import '../../core/app_theme.dart';
import '../../core/validators.dart';
import '../../services/auth_service.dart';
import '../../services/bookmark_service.dart';
import '../../services/quran_service.dart';
import '../../services/settings_controller.dart';
import '../surah_detail_page.dart';

class HomeTab extends StatelessWidget {
  final ValueChanged<int> onOpenTab;

  const HomeTab({super.key, required this.onOpenTab});

  // surah yang biasa dibaca rutin
  static const _favoriteSurahs = [18, 36, 55, 56, 67];

  void _openSurah(BuildContext context, int surah, {int? verse}) {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => SurahDetailPage(surahNumber: surah, initialVerse: verse),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final user = AuthService.instance.currentUser;
    final todayAyah = QuranService.ayahOfTheDay(DateTime.now());

    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
      children: [
        Text(
          "Assalamu'alaikum,",
          style: theme.textTheme.bodyMedium?.copyWith(
            color: colors.onSurfaceVariant,
          ),
        ),
        Text(user?.name ?? 'Sahabat', style: theme.textTheme.headlineSmall),
        const SizedBox(height: 20),

        ListenableBuilder(
          listenable: Listenable.merge([BookmarkService.instance, settings]),
          builder: (context, _) {
            final lastRead = BookmarkService.instance.lastRead;
            if (lastRead == null) {
              return _LastReadCard(
                title: 'Belum ada bacaan',
                subtitle: settings.autoLastRead
                    ? 'Pilih surah untuk mulai. Posisi baca tersimpan otomatis.'
                    : 'Pilih surah dan tandai ayat terakhir yang kamu baca.',
                buttonLabel: 'Pilih surah',
                onPressed: () => onOpenTab(1),
              );
            }
            final (surah, verse) = BookmarkService.parse(lastRead);
            return _LastReadCard(
              title: QuranService.surah(surah).name,
              subtitle: 'Ayat $verse',
              buttonLabel: 'Lanjutkan',
              onPressed: () => _openSurah(context, surah, verse: verse),
            );
          },
        ),
        const SizedBox(height: 16),

        Row(
          children: [
            _StatBox(value: '${QuranService.totalSurah}', label: 'Surah'),
            const SizedBox(width: 12),
            _StatBox(value: formatNumber(QuranService.totalVerse), label: 'Ayat'),
            const SizedBox(width: 12),
            _StatBox(value: '${QuranService.totalJuz}', label: 'Juz'),
          ],
        ),
        const SizedBox(height: 24),

        Text('Ayat hari ini', style: theme.textTheme.titleMedium),
        const SizedBox(height: 10),
        Card(
          child: InkWell(
            borderRadius: BorderRadius.circular(16),
            onTap: () =>
                _openSurah(context, todayAyah.surah, verse: todayAyah.number),
            child: Padding(
              padding: const EdgeInsets.all(18),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    todayAyah.arabic,
                    textAlign: TextAlign.right,
                    textDirection: TextDirection.rtl,
                    style: TextStyle(
                      fontFamily: AppTheme.arabicFont,
                      fontSize: 24,
                      height: 2,
                      color: colors.onSurface,
                    ),
                  ),
                  const SizedBox(height: 12),
                  Text(
                    todayAyah.translation,
                    style: theme.textTheme.bodyMedium,
                  ),
                  const SizedBox(height: 10),
                  Text(
                    'QS. ${QuranService.surah(todayAyah.surah).name}: '
                    '${todayAyah.number}',
                    style: theme.textTheme.labelMedium?.copyWith(
                      color: colors.primary,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
        const SizedBox(height: 24),

        Text('Surah pilihan', style: theme.textTheme.titleMedium),
        const SizedBox(height: 10),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            for (final number in _favoriteSurahs)
              ActionChip(
                avatar: Icon(Icons.menu_book, size: 18, color: colors.primary),
                label: Text(QuranService.surah(number).name),
                onPressed: () => _openSurah(context, number),
              ),
          ],
        ),
      ],
    );
  }
}

class _LastReadCard extends StatelessWidget {
  final String title;
  final String subtitle;
  final String buttonLabel;
  final VoidCallback onPressed;

  const _LastReadCard({
    required this.title,
    required this.subtitle,
    required this.buttonLabel,
    required this.onPressed,
  });

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(20),
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [AppColors.primary, Color(0xFF138A74)],
        ),
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    const Icon(Icons.history, size: 16, color: AppColors.gold),
                    const SizedBox(width: 6),
                    Text(
                      'Terakhir dibaca',
                      style: textTheme.labelMedium?.copyWith(
                        color: Colors.white.withValues(alpha: 0.85),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                Text(
                  title,
                  style: textTheme.titleLarge?.copyWith(color: Colors.white),
                ),
                Text(
                  subtitle,
                  style: textTheme.bodySmall?.copyWith(
                    color: Colors.white.withValues(alpha: 0.85),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 12),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: Colors.white,
              foregroundColor: AppColors.primary,
              minimumSize: const Size(64, 44),
            ),
            onPressed: onPressed,
            child: Text(buttonLabel),
          ),
        ],
      ),
    );
  }
}

class _StatBox extends StatelessWidget {
  final String value;
  final String label;

  const _StatBox({required this.value, required this.label});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Expanded(
      child: Card(
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 14),
          child: Column(
            children: [
              Text(
                value,
                style: theme.textTheme.titleLarge?.copyWith(
                  color: theme.colorScheme.primary,
                ),
              ),
              Text(
                label,
                style: theme.textTheme.bodySmall?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
