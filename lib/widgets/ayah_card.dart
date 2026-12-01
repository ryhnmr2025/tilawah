import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../core/app_colors.dart';
import '../core/app_theme.dart';
import '../models/ayah.dart';
import '../services/bookmark_service.dart';
import '../services/quran_service.dart';
import '../services/recitation_controller.dart';
import '../services/search_service.dart';
import '../services/settings_controller.dart';
import 'highlighted_text.dart';

class AyahCard extends StatelessWidget {
  final Ayah ayah;

  /// Status murottal untuk ayat ini.
  final RecitationStatus playback;
  final VoidCallback onPlay;

  /// Putar berurutan mulai ayat ini. Null kalau tidak tersedia.
  final VoidCallback? onPlayFromHere;

  /// Dipanggil setelah pengguna menandai ayat ini sebagai terakhir dibaca.
  final VoidCallback? onMarkedLastRead;

  final bool showSurahName;

  /// Ayat tujuan (dari lompat ayat, pencarian, atau bookmark).
  final bool highlighted;

  /// Kata kunci pencarian yang ditandai di teks.
  final SearchQuery? query;

  const AyahCard({
    super.key,
    required this.ayah,
    required this.onPlay,
    this.playback = RecitationStatus.idle,
    this.onPlayFromHere,
    this.onMarkedLastRead,
    this.showSurahName = false,
    this.highlighted = false,
    this.query,
  });

  String get _reference =>
      'QS. ${QuranService.surah(ayah.surah).name}: ${ayah.number}';

  void _message(BuildContext context, String text, {SnackBarAction? action}) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(text), action: action));
  }

  Future<void> _toggleBookmark(BuildContext context) async {
    final service = BookmarkService.instance;
    if (!service.isBookmarked(ayah.key)) {
      await service.insert(ayah.key);
      if (!context.mounted) return;
      _message(context, 'Ayat disimpan ke bookmark');
      return;
    }

    final index = await service.remove(ayah.key);
    if (!context.mounted) return;
    _message(
      context,
      'Bookmark dihapus',
      action: SnackBarAction(
        label: 'Urungkan',
        onPressed: () => service.insert(ayah.key, index),
      ),
    );
  }

  Future<void> _markLastRead(BuildContext context) async {
    await BookmarkService.instance.setLastRead(ayah.key);
    onMarkedLastRead?.call();
    if (!context.mounted) return;
    _message(context, 'Ditandai sebagai terakhir dibaca');
  }

  Future<void> _copy(BuildContext context) async {
    await Clipboard.setData(ClipboardData(
      text: '${ayah.arabic}\n\n${ayah.translation}\n($_reference)',
    ));
    if (!context.mounted) return;
    _message(context, 'Ayat disalin');
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final isDark = theme.brightness == Brightness.dark;
    final isActive = playback != RecitationStatus.idle;

    return ListenableBuilder(
      listenable: Listenable.merge([settings, BookmarkService.instance]),
      builder: (context, _) {
        final bookmarked = BookmarkService.instance.isBookmarked(ayah.key);

        final background = highlighted
            ? Color.alphaBlend(
                AppColors.gold.withValues(alpha: isDark ? 0.16 : 0.12),
                colors.surface,
              )
            : isActive
                ? Color.alphaBlend(
                    colors.primary.withValues(alpha: 0.06),
                    colors.surface,
                  )
                : colors.surface;
        final border = isActive
            ? colors.primary
            : highlighted
                ? AppColors.gold
                : colors.outlineVariant.withValues(alpha: isDark ? 0.4 : 0.8);

        return AnimatedContainer(
          duration: const Duration(milliseconds: 450),
          curve: Curves.easeOut,
          decoration: BoxDecoration(
            color: background,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: border, width: isActive ? 1.6 : 1),
          ),
          padding: const EdgeInsets.fromLTRB(16, 10, 8, 18),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  _NumberBadge(number: ayah.number),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      showSurahName
                          ? _reference
                          : 'Juz ${ayah.juz} · Hal. ${ayah.page}',
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: colors.onSurfaceVariant,
                      ),
                    ),
                  ),
                  if (ayah.isSajdah) const _SajdahBadge(),
                  _PlayButton(status: playback, onPressed: onPlay),
                  IconButton(
                    tooltip: bookmarked ? 'Hapus bookmark' : 'Bookmark',
                    onPressed: () => _toggleBookmark(context),
                    icon: Icon(
                      bookmarked
                          ? Icons.bookmark
                          : Icons.bookmark_border_outlined,
                      color: bookmarked ? AppColors.gold : null,
                    ),
                  ),
                  PopupMenuButton<String>(
                    tooltip: 'Lainnya',
                    onSelected: (value) {
                      switch (value) {
                        case 'from':
                          onPlayFromHere?.call();
                        case 'last':
                          _markLastRead(context);
                        case 'copy':
                          _copy(context);
                      }
                    },
                    itemBuilder: (context) => [
                      if (onPlayFromHere != null)
                        const PopupMenuItem(
                          value: 'from',
                          child: Text('Putar mulai ayat ini'),
                        ),
                      const PopupMenuItem(
                        value: 'last',
                        child: Text('Tandai terakhir dibaca'),
                      ),
                      const PopupMenuItem(
                        value: 'copy',
                        child: Text('Salin ayat'),
                      ),
                    ],
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Padding(
                padding: const EdgeInsets.only(right: 8),
                child: HighlightedText(
                  ayah.arabic,
                  query: query != null && query!.arabic ? query : null,
                  textAlign: TextAlign.right,
                  textDirection: TextDirection.rtl,
                  style: TextStyle(
                    fontFamily: AppTheme.arabicFont,
                    fontSize: settings.arabicFontSize,
                    height: 2.1,
                    color: colors.onSurface,
                  ),
                ),
              ),
              if (settings.showTranslation) ...[
                const SizedBox(height: 12),
                Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: HighlightedText(
                    ayah.translation,
                    prefix: '${ayah.number}. ',
                    query: query != null && !query!.arabic ? query : null,
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: colors.onSurface.withValues(alpha: 0.8),
                    ),
                  ),
                ),
              ],
            ],
          ),
        );
      },
    );
  }
}

class _PlayButton extends StatelessWidget {
  final RecitationStatus status;
  final VoidCallback onPressed;

  const _PlayButton({required this.status, required this.onPressed});

  @override
  Widget build(BuildContext context) {
    final color = Theme.of(context).colorScheme.primary;

    if (status == RecitationStatus.loading) {
      return IconButton(
        tooltip: 'Batalkan',
        onPressed: onPressed,
        icon: SizedBox.square(
          dimension: 20,
          child: CircularProgressIndicator(strokeWidth: 2.2, color: color),
        ),
      );
    }

    final playing = status == RecitationStatus.playing;
    return IconButton(
      tooltip: playing
          ? 'Jeda'
          : status == RecitationStatus.paused
              ? 'Lanjutkan'
              : 'Putar ayat',
      onPressed: onPressed,
      icon: Icon(
        playing ? Icons.pause_circle_outline : Icons.play_circle_outline,
        color: color,
      ),
    );
  }
}

class _SajdahBadge extends StatelessWidget {
  const _SajdahBadge();

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(right: 4),
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
      decoration: BoxDecoration(
        color: AppColors.gold.withValues(alpha: 0.18),
        borderRadius: BorderRadius.circular(6),
      ),
      child: Text(
        'Sajdah',
        style: Theme.of(context).textTheme.labelSmall?.copyWith(
              color: AppColors.gold,
              fontWeight: FontWeight.w600,
            ),
      ),
    );
  }
}

class _NumberBadge extends StatelessWidget {
  final int number;
  const _NumberBadge({required this.number});

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Container(
      width: 34,
      height: 34,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: colors.primary.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(10),
      ),
      child: Text(
        '$number',
        style: TextStyle(
          color: colors.primary,
          fontWeight: FontWeight.w600,
          fontSize: 13,
        ),
      ),
    );
  }
}
