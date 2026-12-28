import 'package:flutter/material.dart';

import '../core/theme/app_theme.dart';
import '../core/utils/formatters.dart';
import '../models/social_platform.dart';
import 'soft_card.dart';

/// Platform logo in its own colours, drawn so it stays sharp at any size.
class SocialIcon extends StatelessWidget {
  const SocialIcon(this.platform, {super.key, this.size = 18});

  final SocialPlatform platform;
  final double size;

  @override
  Widget build(BuildContext context) => Semantics(
    label: platform.label,
    image: true,
    child: CustomPaint(
      size: Size.square(size),
      painter: _SocialPainter(platform),
    ),
  );
}

class SocialIconRow extends StatelessWidget {
  const SocialIconRow(this.platforms, {super.key, this.size = 16});

  final Iterable<SocialPlatform> platforms;
  final double size;

  @override
  Widget build(BuildContext context) => Row(
    mainAxisSize: MainAxisSize.min,
    children: [
      for (final (i, platform) in platforms.indexed) ...[
        if (i > 0) SizedBox(width: size * 0.35),
        SocialIcon(platform, size: size),
      ],
    ],
  );
}

/// Audience on each platform. The layout follows how many accounts there
/// are, so one or two never sit in a card sized for four:
///
/// * none: nothing at all;
/// * one: a single row, logo and label on the left, count on the right;
/// * two: two compact tiles side by side;
/// * three or more: one column per platform.
class SocialStatsCard extends StatelessWidget {
  const SocialStatsCard(this.followers, {super.key});

  final Map<SocialPlatform, int> followers;

  /// Whether the card draws anything, so a parent can drop the spacing
  /// around it as well.
  static bool showsFor(Map<SocialPlatform, int> followers) =>
      followers.isNotEmpty;

  @override
  Widget build(BuildContext context) {
    final entries = followers.entries.toList();
    return switch (entries.length) {
      0 => const SizedBox.shrink(),
      1 => SoftCard(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        child: _SingleStat(entries.single),
      ),
      2 => SoftCard(
        padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 12),
        child: IntrinsicHeight(
          child: Row(
            children: [
              for (final (i, entry) in entries.indexed) ...[
                if (i > 0)
                  const VerticalDivider(width: 1, indent: 4, endIndent: 4),
                Expanded(child: _CompactStat(entry)),
              ],
            ],
          ),
        ),
      ),
      _ => SoftCard(
        padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 4),
        child: IntrinsicHeight(
          child: Row(
            children: [
              for (final (i, entry) in entries.indexed) ...[
                if (i > 0)
                  const VerticalDivider(width: 1, indent: 6, endIndent: 6),
                Expanded(child: _StackedStat(entry)),
              ],
            ],
          ),
        ),
      ),
    };
  }
}

/// One platform across the whole card: "[logo] Instagram   52K followers".
class _SingleStat extends StatelessWidget {
  const _SingleStat(this.entry);

  final MapEntry<SocialPlatform, int> entry;

  @override
  Widget build(BuildContext context) => MergeSemantics(
    child: Row(
      children: [
        SocialIcon(entry.key, size: 28),
        const SizedBox(width: 12),
        Expanded(
          child: ExcludeSemantics(
            child: FittedBox(
              fit: BoxFit.scaleDown,
              alignment: AlignmentDirectional.centerStart,
              child: Text(entry.key.label, style: context.text.titleSmall),
            ),
          ),
        ),
        const SizedBox(width: 12),
        Text.rich(
          TextSpan(
            children: [
              TextSpan(
                text: compactCount(entry.value),
                style: context.text.titleMedium,
              ),
              TextSpan(text: ' followers', style: context.text.bodySmall.muted(context)),
            ],
          ),
        ),
      ],
    ),
  );
}

/// Logo on the left, count over the platform name on the right.
class _CompactStat extends StatelessWidget {
  const _CompactStat(this.entry);

  final MapEntry<SocialPlatform, int> entry;

  @override
  Widget build(BuildContext context) => MergeSemantics(
    child: Padding(
      padding: const EdgeInsets.symmetric(horizontal: 10),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          SocialIcon(entry.key, size: 28),
          const SizedBox(width: 10),
          Flexible(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  compactCount(entry.value),
                  style: context.text.titleMedium,
                ),
                ExcludeSemantics(
                  child: Text(
                    entry.key.label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: context.text.labelSmall.muted(context),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    ),
  );
}

/// Logo over count over platform name, for three or more platforms.
class _StackedStat extends StatelessWidget {
  const _StackedStat(this.entry);

  final MapEntry<SocialPlatform, int> entry;

  @override
  Widget build(BuildContext context) => MergeSemantics(
    child: Column(
      children: [
        SocialIcon(entry.key, size: 24),
        const SizedBox(height: 5),
        Text(compactCount(entry.value), style: context.text.titleMedium),
        FittedBox(
          fit: BoxFit.scaleDown,
          child: ExcludeSemantics(
            child: Text(entry.key.label, style: context.text.labelSmall.muted(context)),
          ),
        ),
      ],
    ),
  );
}

class _SocialPainter extends CustomPainter {
  const _SocialPainter(this.platform);

  final SocialPlatform platform;

  /// Every logo is drawn on a 24 x 24 grid.
  @override
  void paint(Canvas canvas, Size size) {
    canvas
      ..save()
      ..scale(size.width / 24);
    switch (platform) {
      case SocialPlatform.instagram:
        _instagram(canvas);
      case SocialPlatform.facebook:
        _facebook(canvas);
      case SocialPlatform.youtube:
        _youtube(canvas);
      case SocialPlatform.x:
        _x(canvas);
    }
    canvas.restore();
  }

  static final _white = Paint()..color = Colors.white;

  void _instagram(Canvas canvas) {
    const tile = Rect.fromLTWH(0, 0, 24, 24);
    canvas.drawRRect(
      RRect.fromRectAndRadius(tile, const Radius.circular(6.5)),
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.bottomLeft,
          end: Alignment.topRight,
          colors: [
            Color(0xFFFEDA75),
            Color(0xFFFA7E1E),
            Color(0xFFD62976),
            Color(0xFF962FBF),
            Color(0xFF4F5BD5),
          ],
        ).createShader(tile),
    );
    final line = Paint()
      ..color = Colors.white
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.9;
    canvas
      ..drawRRect(
        RRect.fromRectAndRadius(
          const Rect.fromLTWH(4.5, 4.5, 15, 15),
          const Radius.circular(4.6),
        ),
        line,
      )
      ..drawCircle(const Offset(12, 12), 3.5, line)
      ..drawCircle(const Offset(16.4, 7.6), 1.1, _white);
  }

  void _facebook(Canvas canvas) {
    const circle = Rect.fromLTWH(0, 0, 24, 24);
    final letter = Path()
      ..moveTo(10.1, 24)
      ..lineTo(10.1, 15.6)
      ..lineTo(7.1, 15.6)
      ..lineTo(7.1, 12.1)
      ..lineTo(10.1, 12.1)
      ..lineTo(10.1, 9.5)
      ..cubicTo(10.1, 6.5, 11.9, 4.8, 14.6, 4.8)
      ..cubicTo(15.9, 4.8, 17.3, 5.1, 17.3, 5.1)
      ..lineTo(17.3, 8)
      ..lineTo(15.8, 8)
      ..cubicTo(14.3, 8, 13.8, 8.9, 13.8, 9.9)
      ..lineTo(13.8, 12.1)
      ..lineTo(17.1, 12.1)
      ..lineTo(16.6, 15.6)
      ..lineTo(13.8, 15.6)
      ..lineTo(13.8, 24)
      ..close();
    canvas
      ..clipPath(Path()..addOval(circle))
      ..drawRect(circle, Paint()..color = const Color(0xFF1877F2))
      ..drawPath(letter, _white);
  }

  void _youtube(Canvas canvas) {
    final play = Path()
      ..moveTo(9.7, 8.4)
      ..lineTo(16, 12)
      ..lineTo(9.7, 15.6)
      ..close();
    canvas
      ..drawRRect(
        RRect.fromRectAndRadius(
          const Rect.fromLTWH(0, 3.5, 24, 17),
          const Radius.circular(5),
        ),
        Paint()..color = const Color(0xFFFF0000),
      )
      ..drawPath(play, _white);
  }

  void _x(Canvas canvas) {
    final mark = Path()
      ..fillType = PathFillType.evenOdd
      ..addPolygon(const [
        Offset(18.901, 1.153),
        Offset(22.581, 1.153),
        Offset(14.541, 10.343),
        Offset(24, 22.846),
        Offset(16.594, 22.846),
        Offset(10.794, 15.262),
        Offset(4.156, 22.846),
        Offset(0.474, 22.846),
        Offset(9.074, 13.016),
        Offset(0, 1.154),
        Offset(7.594, 1.154),
        Offset(12.837, 8.086),
      ], true)
      ..addPolygon(const [
        Offset(17.61, 20.644),
        Offset(19.649, 20.644),
        Offset(6.486, 3.24),
        Offset(4.298, 3.24),
      ], true);
    canvas
      ..drawRRect(
        RRect.fromRectAndRadius(
          const Rect.fromLTWH(0, 0, 24, 24),
          const Radius.circular(6.5),
        ),
        Paint()..color = const Color(0xFF0F1419),
      )
      ..translate(5.4, 5.4)
      ..scale(0.55)
      ..drawPath(mark, _white);
  }

  @override
  bool shouldRepaint(_SocialPainter oldDelegate) =>
      oldDelegate.platform != platform;
}
