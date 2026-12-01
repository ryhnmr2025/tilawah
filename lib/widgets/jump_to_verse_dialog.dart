import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../models/verse_range.dart';
import '../services/quran_service.dart';

/// Dialog lompat ke ayat. Kalau [ranges] berisi lebih dari satu surah
/// (halaman juz), pengguna memilih surahnya dulu.
///
/// Mengembalikan (surah, ayat) atau null kalau dibatalkan.
Future<(int surah, int verse)?> showJumpToVerseDialog(
  BuildContext context, {
  required List<VerseRange> ranges,
}) {
  return showDialog<(int, int)>(
    context: context,
    builder: (_) => JumpToVerseDialog(ranges: ranges),
  );
}

/// Controller teks dimiliki dan dibuang oleh State dialog ini sendiri.
/// Membuang controller dari luar tepat setelah dialog ditutup membuat
/// error "A TextEditingController was used after being disposed", karena
/// animasi tutup dialog masih memakai TextField-nya.
class JumpToVerseDialog extends StatefulWidget {
  final List<VerseRange> ranges;

  const JumpToVerseDialog({super.key, required this.ranges});

  @override
  State<JumpToVerseDialog> createState() => _JumpToVerseDialogState();
}

class _JumpToVerseDialogState extends State<JumpToVerseDialog> {
  final _controller = TextEditingController();
  late VerseRange _range = widget.ranges.first;
  String? _error;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  String get _hint => '${_range.startVerse} - ${_range.endVerse}';

  void _submit() {
    final verse = int.tryParse(_controller.text.trim());
    if (verse == null || !_range.contains(verse)) {
      setState(() => _error = 'Masukkan nomor ayat $_hint');
      return;
    }
    Navigator.of(context).pop((_range.surah, verse));
  }

  @override
  Widget build(BuildContext context) {
    final multiSurah = widget.ranges.length > 1;

    return AlertDialog(
      title: const Text('Lompat ke ayat'),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (multiSurah) ...[
            DropdownButtonFormField<VerseRange>(
              initialValue: _range,
              isExpanded: true,
              decoration: const InputDecoration(labelText: 'Surah'),
              items: [
                for (final range in widget.ranges)
                  DropdownMenuItem(
                    value: range,
                    child: Text(
                      '${QuranService.surah(range.surah).name} '
                      '(${range.startVerse}-${range.endVerse})',
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
              ],
              onChanged: (value) => setState(() {
                _range = value ?? _range;
                _error = null;
              }),
            ),
            const SizedBox(height: 16),
          ],
          TextField(
            controller: _controller,
            autofocus: true,
            keyboardType: TextInputType.number,
            textInputAction: TextInputAction.go,
            inputFormatters: [
              FilteringTextInputFormatter.digitsOnly,
              LengthLimitingTextInputFormatter(3),
            ],
            decoration: InputDecoration(
              labelText: 'Nomor ayat',
              hintText: _hint,
              errorText: _error,
            ),
            onChanged: (_) {
              if (_error != null) setState(() => _error = null);
            },
            onSubmitted: (_) => _submit(),
          ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Batal'),
        ),
        FilledButton(onPressed: _submit, child: const Text('Lompat')),
      ],
    );
  }
}
