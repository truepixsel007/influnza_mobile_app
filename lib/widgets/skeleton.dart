import 'package:flutter/material.dart';

import '../core/theme/app_colors.dart';
import 'motion.dart';
import 'soft_card.dart';

/// Stands in for content while it loads: [Bone]s in the shape of what is
/// coming, with one band of light passing over all of them together.
class Skeleton extends StatefulWidget {
  const Skeleton({super.key, required this.child});

  final Widget child;

  @override
  State<Skeleton> createState() => _SkeletonState();
}

class _SkeletonState extends State<Skeleton>
    with SingleTickerProviderStateMixin {
  late final _sweep = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1500),
  );

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (AppMotion.reduced(context)) {
      _sweep.value = 0;
    } else if (!_sweep.isAnimating) {
      _sweep.repeat();
    }
  }

  @override
  void dispose() {
    _sweep.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Semantics(
    container: true,
    label: 'Loading',
    child: ExcludeSemantics(
      child: IgnorePointer(
        child: _SkeletonScope(sweep: _sweep, state: this, child: widget.child),
      ),
    ),
  );
}

class _SkeletonScope extends InheritedWidget {
  const _SkeletonScope({
    required this.sweep,
    required this.state,
    required super.child,
  });

  final Animation<double> sweep;
  final _SkeletonState state;

  @override
  bool updateShouldNotify(_SkeletonScope oldWidget) => false;
}

/// One rounded shape of a [Skeleton]. Fills the width it is given unless it
/// has a [width], or a [share] of the width there is.
class Bone extends StatelessWidget {
  const Bone({
    super.key,
    this.width,
    this.height = 12,
    this.radius,
    this.share,
  });

  const Bone.circle(double size, {super.key})
    : width = size,
      height = size,
      radius = size / 2,
      share = null;

  final double? width;

  /// Null fills the height it is given.
  final double? height;

  /// Half the height when null, up to 8.
  final double? radius;
  final double? share;

  @override
  Widget build(BuildContext context) {
    final scope = context.dependOnInheritedWidgetOfExactType<_SkeletonScope>()!;
    final bone = SizedBox(
      width: width ?? double.infinity,
      height: height,
      child: CustomPaint(
        painter: _BonePainter(
          sweep: scope.sweep,
          bone: context,
          skeleton: scope.state,
          radius: radius ?? ((height ?? 16) / 2).clamp(0, 8),
          color: context.colors.bone,
          glow: context.colors.boneGlow,
        ),
      ),
    );
    final share = this.share;
    return share == null
        ? bone
        : FractionallySizedBox(
            widthFactor: share,
            alignment: Alignment.centerLeft,
            child: bone,
          );
  }
}

class _BonePainter extends CustomPainter {
  _BonePainter({
    required this.sweep,
    required this.bone,
    required this.skeleton,
    required this.radius,
    required this.color,
    required this.glow,
  }) : super(repaint: sweep);

  final Animation<double> sweep;
  final BuildContext bone;
  final _SkeletonState skeleton;
  final double radius;
  final Color color;
  final Color glow;

  @override
  void paint(Canvas canvas, Size size) {
    final page = skeleton.context.findRenderObject()! as RenderBox;
    final box = bone.findRenderObject()! as RenderBox;
    // Where the page starts, seen from this bone, so that the light lies
    // across the page and not across each bone on its own.
    final origin = page.globalToLocal(box.localToGlobal(Offset.zero));
    final width = page.size.width;
    final light = Rect.fromLTWH(
      -origin.dx + width * (sweep.value * 2.4 - 1.2),
      -origin.dy,
      width,
      width,
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(Offset.zero & size, Radius.circular(radius)),
      Paint()
        ..shader = LinearGradient(
          begin: const Alignment(-1, -0.3),
          end: const Alignment(1, 0.3),
          stops: const [0.25, 0.5, 0.75],
          colors: [color, glow, color],
        ).createShader(light),
    );
  }

  @override
  bool shouldRepaint(_BonePainter old) =>
      old.radius != radius || old.color != color || old.glow != glow;
}

/// A whole page of bones, padded like the page it stands in for. It is cut
/// off at the bottom of the screen and does not scroll.
class SkeletonPage extends StatelessWidget {
  const SkeletonPage({
    super.key,
    required this.children,
    this.padding = const EdgeInsets.fromLTRB(16, 4, 16, 0),
  });

  final List<Widget> children;
  final EdgeInsets padding;

  @override
  Widget build(BuildContext context) => Skeleton(
    child: SingleChildScrollView(
      physics: const NeverScrollableScrollPhysics(),
      padding: padding,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: children,
      ),
    ),
  );
}

/// Icon, two lines and a value: the shape of most rows in the app.
class BoneRow extends StatelessWidget {
  const BoneRow({super.key, this.icon = 38, this.trailing = 52});

  final double icon;

  /// Width of the shape at the end, or 0 for none.
  final double trailing;

  @override
  Widget build(BuildContext context) => Row(
    children: [
      Bone(width: icon, height: icon, radius: icon * 0.34),
      const SizedBox(width: 12),
      const Expanded(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Bone(share: 0.7, height: 13),
            SizedBox(height: 8),
            Bone(share: 0.45, height: 10),
          ],
        ),
      ),
      if (trailing > 0) ...[
        const SizedBox(width: 12),
        Bone(width: trailing, height: 24, radius: 12),
      ],
    ],
  );
}

/// Rows in one card, such as services or earnings.
class BoneRowsCard extends StatelessWidget {
  const BoneRowsCard({super.key, this.count = 3, this.trailing = 52});

  final int count;
  final double trailing;

  @override
  Widget build(BuildContext context) => SoftCard(
    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
    child: Column(
      children: [
        for (var i = 0; i < count; i++) ...[
          if (i > 0) const Divider(),
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 12),
            child: BoneRow(trailing: trailing),
          ),
        ],
      ],
    ),
  );
}

/// The headline numbers of a `StatsCard`.
class BoneStatsCard extends StatelessWidget {
  const BoneStatsCard({super.key});

  @override
  Widget build(BuildContext context) => SoftCard(
    padding: const EdgeInsets.symmetric(vertical: 13, horizontal: 10),
    child: Row(
      children: [
        for (var i = 0; i < 3; i++)
          const Expanded(
            child: Padding(
              padding: EdgeInsets.symmetric(horizontal: 14),
              child: Column(
                children: [
                  Bone(height: 20),
                  SizedBox(height: 8),
                  Bone(height: 9),
                ],
              ),
            ),
          ),
      ],
    ),
  );
}

/// A campaign, order or booking card.
class BoneCard extends StatelessWidget {
  const BoneCard({super.key, this.lines = 2});

  /// Lines of text under the heading.
  final int lines;

  @override
  Widget build(BuildContext context) => SoftCard(
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const BoneRow(icon: 40),
        const SizedBox(height: 16),
        for (var i = 0; i < lines; i++) ...[
          Bone(share: i.isEven ? 0.94 : 0.68, height: 11),
          const SizedBox(height: 9),
        ],
        const SizedBox(height: 5),
        const Row(
          children: [
            Expanded(flex: 3, child: Bone(height: 26, radius: 13)),
            SizedBox(width: 8),
            Expanded(flex: 2, child: Bone(height: 26, radius: 13)),
            Spacer(flex: 3),
          ],
        ),
      ],
    ),
  );
}

/// A list of cards that is still loading, for use inside a page.
class SkeletonCards extends StatelessWidget {
  const SkeletonCards({super.key, this.count = 3});

  final int count;

  @override
  Widget build(BuildContext context) => Skeleton(
    child: Column(
      children: [
        for (var i = 0; i < count; i++)
          const Padding(
            padding: EdgeInsets.only(bottom: 12),
            child: BoneCard(),
          ),
      ],
    ),
  );
}
