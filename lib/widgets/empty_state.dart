import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../core/constants/app_assets.dart';
import '../core/theme/app_colors.dart';
import '../core/theme/app_theme.dart';
import 'app_art.dart';
import 'glossy_icon.dart';
import 'gradient_button.dart';
import 'motion.dart';
import 'soft_card.dart';

/// The illustration of an [EmptyState].
enum EmptyScene {
  campaigns(
    AppAssets.creatorCelebration,
    Icons.campaign_rounded,
    IconTone.orange,
  ),
  applications(
    AppAssets.creatorLaptop,
    Icons.send_rounded,
    IconTone.pink,
    fade: Alignment.bottomCenter,
  ),
  bookings(
    AppAssets.bookingEmpty,
    Icons.calendar_month_rounded,
    IconTone.purple,
    visibleWidth: 0.67,
    fade: Alignment.centerRight,
  ),
  orders(
    AppAssets.bookingEmpty,
    Icons.shopping_bag_rounded,
    IconTone.blue,
    visibleWidth: 0.67,
    fade: Alignment.centerRight,
  ),
  cart(
    AppAssets.creatorLaptop,
    Icons.shopping_cart_rounded,
    IconTone.pink,
    fade: Alignment.bottomCenter,
  ),
  search(
    AppAssets.creatorCamera,
    Icons.search_rounded,
    IconTone.blue,
    fade: Alignment.bottomCenter,
  ),
  setup(
    AppAssets.creatorSelfie,
    Icons.verified_user_rounded,
    IconTone.green,
    fade: Alignment.bottomCenter,
  ),

  /// A bell over two notes, with no character.
  notifications(null, Icons.notifications_rounded, IconTone.purple);

  const EmptyScene(
    this.asset,
    this.icon,
    this.tone, {
    this.visibleWidth = 1,
    this.fade,
  });

  final String? asset;
  final IconData icon;
  final IconTone tone;

  /// Share of the artwork's width to show, from the left. Used to leave out
  /// the text and button painted into some of the source images.
  final double visibleWidth;

  /// The side where the artwork is cut off straight, which melts away.
  final Alignment? fade;
}

/// Shown where a list has nothing in it yet: a picture, what will appear
/// here, and the way to get started.
class EmptyState extends StatelessWidget {
  const EmptyState({
    super.key,
    required this.scene,
    required this.title,
    required this.message,
    this.actionLabel,
    this.onAction,
  });

  final EmptyScene scene;
  final String title;
  final String message;
  final String? actionLabel;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 12),
    child: Column(
      children: [
        _Illustration(scene, key: ValueKey(scene)),
        const SizedBox(height: 14),
        Text(
          title,
          textAlign: TextAlign.center,
          style: context.text.titleLarge,
        ),
        const SizedBox(height: 6),
        ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 300),
          child: Text(
            message,
            textAlign: TextAlign.center,
            style: context.text.bodyMedium.muted(context),
          ),
        ),
        if (actionLabel != null) ...[
          const SizedBox(height: 16),
          GradientButton(
            label: actionLabel!,
            onPressed: onAction,
            compact: true,
          ),
        ],
      ],
    ),
  );
}

/// A smaller empty state, for one section of a page.
class EmptyNote extends StatelessWidget {
  const EmptyNote(
    this.message, {
    super.key,
    required this.icon,
    this.tone = IconTone.purple,
    this.onTap,
  });

  final String message;
  final IconData icon;
  final IconTone tone;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) => SoftCard(
    onTap: onTap,
    child: Row(
      children: [
        GlossyIcon(icon, tone: tone, size: 40),
        const SizedBox(width: 14),
        Expanded(
          child: Text(message, style: context.text.bodyMedium.muted(context)),
        ),
        if (onTap != null) ...[
          const SizedBox(width: 8),
          Icon(Icons.chevron_right_rounded, color: context.colors.muted),
        ],
      ],
    ),
  );
}

/// The picture on a soft disc of light. It comes together once, when it is
/// first shown.
class _Illustration extends StatefulWidget {
  const _Illustration(this.scene, {super.key});

  final EmptyScene scene;

  @override
  State<_Illustration> createState() => _IllustrationState();
}

class _IllustrationState extends State<_Illustration>
    with SingleTickerProviderStateMixin {
  static const _height = 196.0;
  static const _width = 280.0;

  late final _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 950),
  );
  late final _disc = _part(0, 0.5, Curves.easeOutCubic);
  late final _art = _part(0.1, 0.65, Curves.easeOutBack);
  late final _badge = _part(0.45, 1, Curves.elasticOut);
  late final _dots = _part(0.3, 0.9, Curves.easeOutCubic);
  bool _started = false;

  CurvedAnimation _part(double from, double to, Curve curve) => CurvedAnimation(
    parent: _controller,
    curve: Interval(from, to, curve: curve),
  );

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_started) return;
    _started = true;
    if (AppMotion.reduced(context)) {
      _controller.value = 1;
    } else {
      afterThisFrame(this, _controller.forward);
    }
  }

  @override
  void dispose() {
    for (final part in [_disc, _art, _badge, _dots]) {
      part.dispose();
    }
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final scene = widget.scene;
    final asset = scene.asset;
    return ExcludeSemantics(
      child: SizedBox(
        width: _width,
        height: _height,
        child: Stack(
          alignment: Alignment.center,
          children: [
            Positioned.fill(
              child: ScaleTransition(
                scale: _disc,
                child: CustomPaint(painter: _DiscPainter(context.colors)),
              ),
            ),
            Positioned.fill(
              child: CustomPaint(painter: _DotsPainter(_dots, context.colors)),
            ),
            if (asset != null) ...[
              Positioned(
                bottom: 4,
                child: ScaleTransition(
                  scale: Tween(begin: 0.86, end: 1.0).animate(_art),
                  alignment: Alignment.bottomCenter,
                  child: _Faded(
                    toward: scene.fade,
                    child: ClipRect(
                      child: Align(
                        alignment: Alignment.centerLeft,
                        widthFactor: scene.visibleWidth,
                        child: ArtImage(asset, height: 172),
                      ),
                    ),
                  ),
                ),
              ),
              Positioned(
                right: 22,
                bottom: 6,
                child: ScaleTransition(
                  scale: _badge,
                  child: _Badge(scene.icon, scene.tone),
                ),
              ),
            ] else
              _Bell(notes: _art, bell: _badge, icon: scene.icon),
          ],
        ),
      ),
    );
  }
}

/// Melts one side of [child] away.
class _Faded extends StatelessWidget {
  const _Faded({required this.toward, required this.child});

  final Alignment? toward;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final toward = this.toward;
    if (toward == null) return child;
    return ShaderMask(
      blendMode: BlendMode.dstIn,
      shaderCallback: (bounds) => LinearGradient(
        begin: -toward,
        end: toward,
        stops: const [0.8, 1],
        colors: const [Colors.white, Color(0x00FFFFFF)],
      ).createShader(bounds),
      child: child,
    );
  }
}

/// Glossy icon with a rim, so that it stands clear of the picture behind it.
class _Badge extends StatelessWidget {
  const _Badge(this.icon, this.tone);

  final IconData icon;
  final IconTone tone;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(4),
    decoration: BoxDecoration(
      color: context.colors.surface,
      borderRadius: BorderRadius.circular(20),
    ),
    child: GlossyIcon(icon, tone: tone, size: 44),
  );
}

/// Two read notes fanned out behind a large bell, which swings once.
class _Bell extends StatelessWidget {
  const _Bell({required this.notes, required this.bell, required this.icon});

  final Animation<double> notes;
  final Animation<double> bell;
  final IconData icon;

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
    animation: notes,
    builder: (context, child) {
      final open = notes.value;
      return Stack(
        alignment: Alignment.center,
        children: [
          Transform.translate(
            offset: Offset(-34 * open, -44 * open),
            child: Transform.rotate(
              angle: -0.13 * open,
              child: const _Note(IconTone.pink, Icons.favorite_rounded),
            ),
          ),
          Transform.translate(
            offset: Offset(34 * open, 50 * open),
            child: Transform.rotate(
              angle: 0.1 * open,
              child: const _Note(IconTone.green, Icons.check_rounded),
            ),
          ),
          child!,
        ],
      );
    },
    child: AnimatedBuilder(
      animation: bell,
      builder: (context, child) => Transform.rotate(
        angle: 0.5 * (1 - bell.value),
        alignment: Alignment.topCenter,
        child: child,
      ),
      child: GlossyIcon(icon, tone: IconTone.purple, size: 92),
    ),
  );
}

class _Note extends StatelessWidget {
  const _Note(this.tone, this.icon);

  final IconTone tone;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    Widget line(double width, Color color) => Container(
      width: width,
      height: 7,
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(4),
      ),
    );
    return Container(
      width: 166,
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: colors.surface,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: colors.outline),
        boxShadow: [
          BoxShadow(
            color: colors.shadow,
            blurRadius: 16,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Row(
        children: [
          GlossyIcon(icon, tone: tone, size: 30),
          const SizedBox(width: 10),
          Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              line(74, colors.pageDot),
              const SizedBox(height: 7),
              line(50, colors.bone),
            ],
          ),
        ],
      ),
    );
  }
}

/// Soft light behind the picture, inside a thin ring.
class _DiscPainter extends CustomPainter {
  const _DiscPainter(this.colors);

  final AppPalette colors;

  @override
  void paint(Canvas canvas, Size size) {
    final centre = size.center(Offset.zero);
    final radius = size.height / 2;
    final disc = Rect.fromCircle(center: centre, radius: radius);
    canvas
      ..drawCircle(
        centre,
        radius,
        Paint()
          ..shader = RadialGradient(
            stops: const [0, 0.7, 1],
            colors: [
              colors.accent.withValues(alpha: 0.22),
              colors.accentPink.withValues(alpha: 0.12),
              colors.accentPink.withValues(alpha: 0),
            ],
          ).createShader(disc),
      )
      ..drawCircle(
        centre,
        radius * 0.88,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.2
          ..color = colors.accent.withValues(alpha: 0.16),
      );
  }

  @override
  bool shouldRepaint(_DiscPainter old) => old.colors != colors;
}

/// Confetti that drifts out from the middle and settles around the disc.
class _DotsPainter extends CustomPainter {
  _DotsPainter(this.progress, this.colors) : super(repaint: progress);

  final Animation<double> progress;
  final AppPalette colors;

  /// Angle in turns, distance as a share of the disc, and size.
  static const _dots = [
    (0.56, 1.22, 4.5),
    (0.63, 1.02, 3.0),
    (0.88, 1.12, 4.0),
    (0.95, 1.28, 3.0),
    (0.47, 1.26, 3.0),
    (0.80, 0.92, 2.5),
  ];

  @override
  void paint(Canvas canvas, Size size) {
    final centre = size.center(Offset.zero);
    final shown = progress.value;
    final tints = [colors.accent, colors.accentPink, colors.warning];
    for (final (i, (turn, distance, radius)) in _dots.indexed) {
      final angle = turn * 2 * math.pi;
      final reach = size.height / 2 * distance * (0.5 + 0.5 * shown);
      canvas.drawCircle(
        centre + Offset(math.cos(angle), math.sin(angle)) * reach,
        radius * shown,
        Paint()..color = tints[i % 3].withValues(alpha: 0.6 * shown),
      );
    }
  }

  @override
  bool shouldRepaint(_DotsPainter old) => old.colors != colors;
}
