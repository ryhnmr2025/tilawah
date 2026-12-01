import 'package:flutter/material.dart';

import '../core/app_colors.dart';
import '../services/search_service.dart';

/// Teks dengan kata kunci pencarian ditandai warna emas.
class HighlightedText extends StatelessWidget {
  final String text;
  final SearchQuery? query;
  final TextStyle? style;
  final TextAlign? textAlign;
  final TextDirection? textDirection;
  final int? maxLines;

  /// Teks tambahan di depan yang tidak ikut dicocokkan, misalnya "12. ".
  final String prefix;

  const HighlightedText(
    this.text, {
    super.key,
    this.query,
    this.style,
    this.textAlign,
    this.textDirection,
    this.maxLines,
    this.prefix = '',
  });

  @override
  Widget build(BuildContext context) {
    final ranges = query?.rangesIn(text) ?? const [];
    final overflow = maxLines == null ? null : TextOverflow.ellipsis;

    if (ranges.isEmpty) {
      return Text(
        '$prefix$text',
        style: style,
        textAlign: textAlign,
        textDirection: textDirection,
        maxLines: maxLines,
        overflow: overflow,
      );
    }

    final isDark = Theme.of(context).brightness == Brightness.dark;
    final mark = TextStyle(
      backgroundColor: AppColors.gold.withValues(alpha: isDark ? 0.45 : 0.32),
      color: style?.color,
    );

    final spans = <TextSpan>[if (prefix.isNotEmpty) TextSpan(text: prefix)];
    var cursor = 0;
    for (final range in ranges) {
      if (range.start > cursor) {
        spans.add(TextSpan(text: text.substring(cursor, range.start)));
      }
      spans.add(TextSpan(
        text: text.substring(range.start, range.end),
        style: mark,
      ));
      cursor = range.end;
    }
    if (cursor < text.length) spans.add(TextSpan(text: text.substring(cursor)));

    return Text.rich(
      TextSpan(style: style, children: spans),
      textAlign: textAlign,
      textDirection: textDirection,
      maxLines: maxLines,
      overflow: overflow,
    );
  }
}
