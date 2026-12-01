import 'package:flutter/material.dart';
import 'package:quran/quran.dart' as quran;

import '../core/app_theme.dart';
import '../services/quran_service.dart';
import '../services/settings_controller.dart';

class SettingsPage extends StatelessWidget {
  const SettingsPage({super.key});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(title: const Text('Pengaturan')),
      body: ListenableBuilder(
        listenable: settings,
        builder: (context, _) => ListView(
          padding: const EdgeInsets.fromLTRB(20, 4, 20, 24),
          children: [
            const _SectionTitle('Tema'),
            SegmentedButton<ThemeMode>(
              segments: const [
                ButtonSegment(
                  value: ThemeMode.system,
                  label: Text('Sistem'),
                  icon: Icon(Icons.brightness_auto_outlined),
                ),
                ButtonSegment(
                  value: ThemeMode.light,
                  label: Text('Terang'),
                  icon: Icon(Icons.light_mode_outlined),
                ),
                ButtonSegment(
                  value: ThemeMode.dark,
                  label: Text('Gelap'),
                  icon: Icon(Icons.dark_mode_outlined),
                ),
              ],
              selected: {settings.themeMode},
              onSelectionChanged: (value) => settings.setThemeMode(value.first),
            ),
            const SizedBox(height: 24),

            const _SectionTitle('Ukuran teks Arab'),
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text(
                      QuranService.basmala,
                      textAlign: TextAlign.center,
                      textDirection: TextDirection.rtl,
                      style: TextStyle(
                        fontFamily: AppTheme.arabicFont,
                        fontSize: settings.arabicFontSize,
                        height: 2,
                      ),
                    ),
                    Slider(
                      value: settings.arabicFontSize,
                      min: SettingsController.minFontSize,
                      max: SettingsController.maxFontSize,
                      divisions: 9,
                      label: settings.arabicFontSize.round().toString(),
                      onChanged: settings.setArabicFontSize,
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 12),
            Card(
              child: SwitchListTile(
                title: const Text('Tampilkan terjemahan'),
                subtitle: const Text('Terjemahan bahasa Indonesia di bawah ayat'),
                value: settings.showTranslation,
                onChanged: settings.setShowTranslation,
              ),
            ),
            const SizedBox(height: 12),
            Card(
              child: SwitchListTile(
                title: const Text('Simpan posisi baca otomatis'),
                subtitle: const Text(
                  'Saat keluar dari halaman surah/juz, ayat teratas yang '
                  'terlihat disimpan sebagai terakhir dibaca.',
                ),
                value: settings.autoLastRead,
                onChanged: settings.setAutoLastRead,
              ),
            ),
            const SizedBox(height: 24),

            const _SectionTitle('Qari murottal'),
            Card(
              clipBehavior: Clip.antiAlias,
              child: Column(
                children: [
                  for (final reciter in quran.Reciter.values)
                    ListTile(
                      title: Text(reciter.englishName),
                      trailing: reciter == settings.reciter
                          ? Icon(Icons.check, color: theme.colorScheme.primary)
                          : null,
                      onTap: () => settings.setReciter(reciter),
                    ),
                ],
              ),
            ),
            const SizedBox(height: 8),
            Text(
              'Murottal diputar per ayat dari CDN islamic.network, jadi butuh '
              'internet. Saat memutar surah atau juz, audio otomatis lanjut '
              'ke ayat berikutnya.',
              style: theme.textTheme.bodySmall?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _SectionTitle extends StatelessWidget {
  final String text;
  const _SectionTitle(this.text);

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Text(text, style: Theme.of(context).textTheme.titleMedium),
    );
  }
}
