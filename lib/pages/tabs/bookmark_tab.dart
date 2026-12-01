import 'package:flutter/material.dart';

import '../../services/bookmark_service.dart';
import '../../services/quran_service.dart';
import '../surah_detail_page.dart';

class BookmarkTab extends StatelessWidget {
  final VoidCallback onOpenSurahTab;

  const BookmarkTab({super.key, required this.onOpenSurahTab});

  Future<void> _remove(BuildContext context, String key) async {
    final service = BookmarkService.instance;
    final messenger = ScaffoldMessenger.of(context);
    final index = await service.remove(key);
    if (index < 0) return;

    final (surah, verse) = BookmarkService.parse(key);
    messenger
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(
        content: Text('QS. ${QuranService.surah(surah).name}: $verse dihapus'),
        action: SnackBarAction(
          label: 'Urungkan',
          onPressed: () => service.insert(key, index),
        ),
      ));
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final service = BookmarkService.instance;

    return ListenableBuilder(
      listenable: service,
      builder: (context, _) {
        final keys = service.bookmarks;

        if (keys.isEmpty) {
          return Center(
            child: Padding(
              padding: const EdgeInsets.all(32),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(Icons.bookmark_border, size: 56, color: colors.outline),
                  const SizedBox(height: 12),
                  Text('Belum ada bookmark', style: theme.textTheme.titleMedium),
                  const SizedBox(height: 4),
                  Text(
                    'Tekan ikon bookmark di samping ayat untuk menyimpannya.',
                    textAlign: TextAlign.center,
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: colors.onSurfaceVariant,
                    ),
                  ),
                  const SizedBox(height: 16),
                  OutlinedButton(
                    onPressed: onOpenSurahTab,
                    child: const Text('Buka daftar surah'),
                  ),
                ],
              ),
            ),
          );
        }

        return ListView.separated(
          padding: const EdgeInsets.fromLTRB(20, 4, 20, 20),
          itemCount: keys.length,
          separatorBuilder: (context, index) => const SizedBox(height: 10),
          itemBuilder: (context, index) {
            final key = keys[index];
            final (surah, verse) = BookmarkService.parse(key);
            final translation = QuranService.translationOf(surah, verse);

            return Dismissible(
              key: ValueKey(key),
              direction: DismissDirection.endToStart,
              onDismissed: (_) => _remove(context, key),
              background: Container(
                alignment: Alignment.centerRight,
                padding: const EdgeInsets.only(right: 20),
                decoration: BoxDecoration(
                  color: colors.errorContainer,
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Icon(Icons.delete_outline, color: colors.error),
              ),
              child: Card(
                clipBehavior: Clip.antiAlias,
                child: ListTile(
                  contentPadding:
                      const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
                  title: Text(
                    'QS. ${QuranService.surah(surah).name}: $verse',
                    style: theme.textTheme.titleSmall,
                  ),
                  subtitle: Padding(
                    padding: const EdgeInsets.only(top: 4),
                    child: Text(
                      translation,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () => Navigator.of(context).push(
                    MaterialPageRoute(
                      builder: (_) =>
                          SurahDetailPage(surahNumber: surah, initialVerse: verse),
                    ),
                  ),
                ),
              ),
            );
          },
        );
      },
    );
  }
}
