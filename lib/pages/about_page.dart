import 'package:flutter/material.dart';

import '../core/app_info.dart';
import '../widgets/app_logo.dart';

class AboutPage extends StatelessWidget {
  const AboutPage({super.key});

  static const _features = [
    'Daftar 114 surah (nama Latin Kemenag) dengan pencarian dan filter '
        'Makkiyah/Madaniyah',
    'Teks Arab, terjemahan Indonesia, info juz, halaman, dan ayat sajdah',
    'Daftar 30 juz dalam bentuk grid',
    'Lompat ke nomor ayat di halaman surah maupun juz',
    'Murottal 9 qari: per ayat, satu surah, atau satu juz berurutan '
        'dengan mini player dan layar yang ikut bergulir',
    'Pencarian di terjemahan, teks Arab, nama surah, dan rujukan ayat, '
        'dengan kata kunci yang ditandai',
    'Bookmark per akun (bisa diurungkan saat dihapus) dan posisi '
        'terakhir dibaca yang tersimpan otomatis',
    'Pengaturan tema, ukuran teks Arab, terjemahan, dan qari',
  ];

  static const _libraries = [
    ('quran', 'Teks Al-Quran, terjemahan, data juz/halaman, URL audio'),
    ('audioplayers', 'Memutar murottal'),
    ('shared_preferences', 'Menyimpan akun, bookmark, dan pengaturan'),
    ('crypto', 'Hash SHA-256 untuk password'),
    ('scrollable_positioned_list', 'Lompat ke ayat dan gulir ikut murottal'),
  ];

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final muted = theme.textTheme.bodyMedium?.copyWith(
      color: colors.onSurfaceVariant,
    );

    return Scaffold(
      appBar: AppBar(title: const Text('Tentang Aplikasi')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
        children: [
          const Center(child: AppLogo(size: 84)),
          const SizedBox(height: 14),
          Text(
            AppInfo.name,
            textAlign: TextAlign.center,
            style: theme.textTheme.headlineSmall,
          ),
          Text(
            'Versi ${AppInfo.version}',
            textAlign: TextAlign.center,
            style: muted,
          ),
          const SizedBox(height: 20),
          Text(
            '${AppInfo.name} adalah aplikasi Al-Quran digital yang bisa dipakai '
            'tanpa internet untuk membaca ayat dan terjemahan. Internet hanya '
            'dibutuhkan saat memutar murottal. Aplikasi ini dibuat sebagai '
            'tugas UTS mata kuliah ${AppInfo.course}.',
            style: theme.textTheme.bodyMedium,
          ),
          const SizedBox(height: 20),

          _Section(
            title: 'Fitur',
            children: [
              for (final feature in _features)
                Padding(
                  padding: const EdgeInsets.only(bottom: 6),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Padding(
                        padding: const EdgeInsets.only(top: 3),
                        child: Icon(Icons.check_circle,
                            size: 16, color: colors.primary),
                      ),
                      const SizedBox(width: 8),
                      Expanded(child: Text(feature)),
                    ],
                  ),
                ),
            ],
          ),
          _Section(
            title: 'Library',
            children: [
              for (final (name, use) in _libraries)
                Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(name, style: theme.textTheme.titleSmall),
                      Text(use, style: muted),
                    ],
                  ),
                ),
            ],
          ),
          _Section(
            title: 'Pengembang',
            children: [
              const _InfoRow(label: 'Nama', value: AppInfo.developer),
              const _InfoRow(label: 'NPM', value: AppInfo.npm),
              const _InfoRow(label: 'Kelas', value: AppInfo.className),
              const _InfoRow(label: 'Mata kuliah', value: AppInfo.course),
              const _InfoRow(label: 'Dosen', value: AppInfo.lecturer),
              const _InfoRow(label: 'Kampus', value: AppInfo.campus),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            AppInfo.copyright,
            textAlign: TextAlign.center,
            style: theme.textTheme.labelMedium?.copyWith(
              color: colors.primary,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}

class _Section extends StatelessWidget {
  final String title;
  final List<Widget> children;

  const _Section({required this.title, required this.children});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: Card(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(title, style: Theme.of(context).textTheme.titleMedium),
              const SizedBox(height: 12),
              ...children,
            ],
          ),
        ),
      ),
    );
  }
}

class _InfoRow extends StatelessWidget {
  final String label;
  final String value;

  const _InfoRow({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 100,
            child: Text(
              label,
              style: theme.textTheme.bodyMedium?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
          ),
          Expanded(child: Text(value)),
        ],
      ),
    );
  }
}
