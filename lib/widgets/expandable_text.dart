import 'package:flutter/material.dart';

import '../core/theme/app_colors.dart';
import '../core/theme/app_typography.dart';

/// Shows the first [lines] lines, ending in "See more" when there are more.
/// Tapping the text opens and closes it.
class ExpandableText extends StatefulWidget {
  const ExpandableText(
    this.text, {
    super.key,
    required this.style,
    this.lines = 2,
  });

  final String text;
  final TextStyle style;
  final int lines;

  @override
  State<ExpandableText> createState() => _ExpandableTextState();
}

class _ExpandableTextState extends State<ExpandableText> {
  static const _more = '… See more';
  bool _open = false;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) {
      final style = DefaultTextStyle.of(context).style.merge(widget.style);
      final link = style
          .copyWith(color: AppColors.primaryDeep)
          .weight(FontWeight.w700);
      TextPainter layout(TextSpan span) => TextPainter(
        text: span,
        textDirection: Directionality.of(context),
        textScaler: MediaQuery.textScalerOf(context),
        maxLines: widget.lines,
      )..layout(maxWidth: constraints.maxWidth);

      final full = layout(TextSpan(text: widget.text, style: style));
      if (!full.didExceedMaxLines) {
        full.dispose();
        return Text(widget.text, style: style);
      }
      final more = layout(TextSpan(text: _more, style: link));
      final cut = full
          .getPositionForOffset(
            Offset(constraints.maxWidth - more.width - 6, full.height - 1),
          )
          .offset;
      full.dispose();
      more.dispose();
      final shown = widget.text.substring(0, cut);
      // Ends on a whole word.
      final space = shown.lastIndexOf(' ');
      return Semantics(
        button: true,
        label: _open ? '${widget.text} See less' : '$shown$_more',
        excludeSemantics: true,
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: () => setState(() => _open = !_open),
          child: Text.rich(
            TextSpan(
              style: style,
              children: [
                TextSpan(
                  text: _open
                      ? '${widget.text} '
                      : shown.substring(0, space > 0 ? space : cut),
                ),
                TextSpan(text: _open ? 'See less' : _more, style: link),
              ],
            ),
          ),
        ),
      );
    },
  );
}
