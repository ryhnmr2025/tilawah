import 'package:flutter/material.dart';

import '../services/quran_service.dart';
import '../services/recitation_controller.dart';
import '../services/settings_controller.dart';

/// Pemutar kecil di bawah layar saat murottal berjalan.
class RecitationBar extends StatelessWidget {
  final RecitationController controller;

  const RecitationBar({super.key, required this.controller});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;

    return ValueListenableBuilder<RecitationState>(
      valueListenable: controller,
      builder: (context, state, _) {
        final ayah = state.current;
        if (ayah == null) return const SizedBox.shrink();

        final surah = QuranService.surah(ayah.surah);
        final subtitle = state.continuous
            ? '${settings.reciter.englishName} · ${state.index + 1} dari '
                '${state.queue.length} ayat'
            : '${settings.reciter.englishName} · satu ayat';

        return Material(
          color: colors.surface,
          elevation: 8,
          shadowColor: Colors.black26,
          child: SafeArea(
            top: false,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                LinearProgressIndicator(
                  minHeight: 3,
                  value: state.isLoading
                      ? null
                      : state.continuous
                          ? (state.index + 1) / state.queue.length
                          : 1,
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 6, 4, 6),
                  child: Row(
                    children: [
                      Icon(Icons.graphic_eq_rounded, color: colors.primary),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              '${surah.name} · Ayat ${ayah.number}',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: theme.textTheme.titleSmall,
                            ),
                            Text(
                              state.isLoading ? 'Memuat audio...' : subtitle,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: theme.textTheme.bodySmall?.copyWith(
                                color: colors.onSurfaceVariant,
                              ),
                            ),
                          ],
                        ),
                      ),
                      if (state.continuous)
                        IconButton(
                          tooltip: 'Ayat sebelumnya',
                          onPressed:
                              state.hasPrevious ? controller.previous : null,
                          icon: const Icon(Icons.skip_previous_rounded),
                        ),
                      _MainButton(state: state, controller: controller),
                      if (state.continuous)
                        IconButton(
                          tooltip: 'Ayat berikutnya',
                          onPressed: state.hasNext ? controller.next : null,
                          icon: const Icon(Icons.skip_next_rounded),
                        ),
                      IconButton(
                        tooltip: 'Hentikan',
                        onPressed: controller.stop,
                        icon: const Icon(Icons.close_rounded),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

class _MainButton extends StatelessWidget {
  final RecitationState state;
  final RecitationController controller;

  const _MainButton({required this.state, required this.controller});

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;

    if (state.isLoading) {
      return IconButton.filledTonal(
        tooltip: 'Memuat',
        onPressed: null,
        icon: SizedBox.square(
          dimension: 20,
          child: CircularProgressIndicator(
            strokeWidth: 2.2,
            color: colors.primary,
          ),
        ),
      );
    }
    return IconButton.filled(
      tooltip: state.isPlaying ? 'Jeda' : 'Lanjutkan',
      onPressed: state.isPlaying ? controller.pause : controller.resume,
      icon: Icon(
        state.isPlaying ? Icons.pause_rounded : Icons.play_arrow_rounded,
      ),
    );
  }
}
