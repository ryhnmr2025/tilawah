import 'package:flutter/material.dart';

import '../../models/juz.dart';
import '../../services/quran_service.dart';
import '../juz_detail_page.dart';

class JuzTab extends StatelessWidget {
  const JuzTab({super.key});

  @override
  Widget build(BuildContext context) {
    final juzList = QuranService.juzList;

    return GridView.builder(
      padding: const EdgeInsets.fromLTRB(20, 4, 20, 20),
      gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(
        maxCrossAxisExtent: 240,
        mainAxisExtent: 128,
        mainAxisSpacing: 12,
        crossAxisSpacing: 12,
      ),
      itemCount: juzList.length,
      itemBuilder: (context, index) => _JuzCard(
        juz: juzList[index],
        onTap: () => Navigator.of(context).push(
          MaterialPageRoute(builder: (_) => JuzDetailPage(juz: juzList[index])),
        ),
      ),
    );
  }
}

class _JuzCard extends StatelessWidget {
  final Juz juz;
  final VoidCallback onTap;

  const _JuzCard({required this.juz, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final start = QuranService.surah(juz.first.surah).name;
    final end = QuranService.surah(juz.last.surah).name;

    return Card(
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Juz ${juz.number}',
                style: theme.textTheme.titleMedium?.copyWith(
                  color: colors.primary,
                ),
              ),
              const Spacer(),
              Text(
                '$start ${juz.first.startVerse}',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: theme.textTheme.bodySmall,
              ),
              Text(
                's.d. $end ${juz.last.endVerse}',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: theme.textTheme.bodySmall,
              ),
              const SizedBox(height: 4),
              Text(
                '${juz.verseCount} ayat',
                style: theme.textTheme.labelSmall?.copyWith(
                  color: colors.onSurfaceVariant,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
