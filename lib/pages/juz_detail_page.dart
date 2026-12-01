import 'package:flutter/material.dart';

import '../core/app_theme.dart';
import '../models/juz.dart';
import '../services/quran_service.dart';
import 'reader/ayah_reader_page.dart';

class JuzDetailPage extends StatelessWidget {
  final Juz juz;

  const JuzDetailPage({super.key, required this.juz});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return AyahReaderPage(
      title: 'Juz ${juz.number}',
      ayahs: QuranService.ayahsOfJuz(juz),
      showPlayAllAction: true,
      headerBuilder: (context, ayah, previous, controls) {
        // judul surah setiap kali berganti surah
        if (previous != null && previous.surah == ayah.surah) return null;

        final surah = QuranService.surah(ayah.surah);
        // basmalah hanya di awal surah, bukan di surah lanjutan juz sebelumnya
        final basmala =
            ayah.number == 1 && QuranService.showBasmala(ayah.surah);

        return Padding(
          padding: EdgeInsets.only(top: previous == null ? 0 : 12, bottom: 12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      surah.name,
                      style: theme.textTheme.titleMedium?.copyWith(
                        color: theme.colorScheme.primary,
                      ),
                    ),
                  ),
                  Text(
                    surah.nameArabic,
                    textDirection: TextDirection.rtl,
                    style: TextStyle(
                      fontFamily: 'Amiri',
                      fontSize: 22,
                      color: theme.colorScheme.primary,
                    ),
                  ),
                ],
              ),
              if (basmala)
                Text(
                  QuranService.basmala,
                  textAlign: TextAlign.center,
                  textDirection: TextDirection.rtl,
                  style: TextStyle(
                    fontFamily: AppTheme.arabicFont,
                    fontSize: 22,
                    height: 2,
                    color: theme.colorScheme.onSurface,
                  ),
                ),
            ],
          ),
        );
      },
    );
  }
}
