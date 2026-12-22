import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../core/constants/app_assets.dart';
import '../core/theme/app_colors.dart';
import '../models/creator_listing.dart';
import 'motion.dart';

/// Fades a picture in if it was not decoded in time for its first frame.
Widget _fadeIn(BuildContext context, Widget child, int? frame, bool ready) =>
    ready
    ? child
    : AnimatedOpacity(
        opacity: frame == null ? 0 : 1,
        duration: AppMotion.reduced(context) ? Duration.zero : AppMotion.swap,
        curve: Curves.easeOut,
        child: child,
      );

/// Shows an illustration decoded near its display size. The source files are
/// over 1000 px, so decoding them in full for every card would waste memory.
class ArtImage extends StatelessWidget {
  const ArtImage(
    this.asset, {
    super.key,
    this.height,
    this.fit = BoxFit.contain,
    this.alignment = Alignment.center,
  });

  final String asset;
  final double? height;
  final BoxFit fit;
  final Alignment alignment;

  /// The image [ArtImage] draws for [asset] in a box [height] tall.
  static ImageProvider provider(
    String asset, {
    required double height,
    required double devicePixelRatio,
  }) {
    final pixels = height.isFinite
        ? (height * devicePixelRatio * 1.2).round()
        : 1000;
    return ResizeImage(
      AssetImage(asset),
      height: pixels.clamp(1, 1400),
      policy: ResizeImagePolicy.fit,
    );
  }

  /// Decodes [asset] before any widget asks for it, so the first frame that
  /// shows it already has it. Gives up after [timeout] rather than hold the
  /// app back.
  static Future<void> precache(
    String asset, {
    required double height,
    required double devicePixelRatio,
    Duration timeout = const Duration(seconds: 1),
  }) {
    final done = Completer<void>();
    final stream = provider(
      asset,
      height: height,
      devicePixelRatio: devicePixelRatio,
    ).resolve(ImageConfiguration(devicePixelRatio: devicePixelRatio));
    late final ImageStreamListener listener;
    void finish() {
      if (done.isCompleted) return;
      done.complete();
      // The image cache keeps the decoded image after the last listener goes.
      stream.removeListener(listener);
    }

    listener = ImageStreamListener(
      (_, _) => finish(),
      onError: (_, _) => finish(),
    );
    stream.addListener(listener);
    return done.future.timeout(timeout, onTimeout: finish);
  }

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) {
      return Image(
        image: provider(
          asset,
          height: height ?? constraints.maxHeight,
          devicePixelRatio: MediaQuery.devicePixelRatioOf(context),
        ),
        height: height,
        fit: fit,
        alignment: alignment,
        frameBuilder: _fadeIn,
        excludeFromSemantics: true,
        filterQuality: FilterQuality.medium,
      );
    },
  );
}

/// Where the face sits in an illustration, as fractions of its size.
class _Crop {
  const _Crop(
    this.asset,
    this.aspect,
    this.x,
    this.y,
    this.span, {
    this.opaque = false,
  });

  final String asset;
  final double aspect;
  final double x;
  final double y;

  /// Share of the image height that fills the avatar.
  final double span;

  /// Artwork with a baked-in white background, blended into the tile colour.
  final bool opaque;
}

const _crops = {
  CreatorAvatar.shades: _Crop(
    AppAssets.creatorFemale,
    1024 / 1536,
    0.5,
    0.17,
    0.36, //
    opaque: true,
  ),
  CreatorAvatar.selfie: _Crop(
    AppAssets.creatorSelfie,
    1199 / 1312,
    0.64,
    0.3,
    0.52, //
  ),
  CreatorAvatar.curls: _Crop(
    AppAssets.bookingEmpty,
    1536 / 1024,
    0.28,
    0.33,
    0.46, //
  ),
  CreatorAvatar.headphones: _Crop(
    AppAssets.creatorMale,
    1024 / 1536,
    0.54,
    0.13,
    0.28, //
  ),
  CreatorAvatar.studio: _Crop(
    AppAssets.creatorStudio,
    1536 / 1024,
    0.53,
    0.36,
    0.64, //
  ),
  CreatorAvatar.camera: _Crop(
    AppAssets.creatorCamera,
    1402 / 1122,
    0.6,
    0.28,
    0.56, //
  ),
  CreatorAvatar.laptop: _Crop(
    AppAssets.creatorLaptop,
    1402 / 1122,
    0.45,
    0.42,
    0.8, //
  ),
  CreatorAvatar.celebration: _Crop(
    AppAssets.creatorCelebration,
    1312 / 1199,
    0.52,
    0.36,
    0.7, //
  ),
};

const _night = Color(0xFF3A2A66);

const _tints = {
  CreatorAvatar.shades: Color(0xFFEBDDFF),
  CreatorAvatar.selfie: Color(0xFFD9E8FF),
  CreatorAvatar.curls: Color(0xFFFFE0EE),
  CreatorAvatar.headphones: Color(0xFFDDF6EA),
  CreatorAvatar.studio: Color(0xFFE6DCFF),
  CreatorAvatar.camera: Color(0xFFFFEBD3),
  CreatorAvatar.laptop: Color(0xFFE6DCFF),
  CreatorAvatar.celebration: Color(0xFFFFE0EE),
};

/// Head-and-shoulders crop of a 3D character. Fills its parent.
class CharacterPortrait extends StatelessWidget {
  const CharacterPortrait(this.avatar, {super.key});

  final CreatorAvatar avatar;

  @override
  Widget build(BuildContext context) {
    final crop = _crops[avatar]!;
    // Pastel in light mode and dusky in dark, so that a page of portraits
    // does not glare. A baked-in background cannot go dark: the tint falls on
    // the character too.
    final tint = Color.lerp(
      _tints[avatar],
      _night,
      crop.opaque ? 0 : 0.72 * context.colors.darkness,
    )!;
    return ColoredBox(
      color: tint,
      child: LayoutBuilder(
        builder: (context, constraints) {
          final boxW = constraints.maxWidth;
          final boxH = constraints.maxHeight;
          final height = math.max(boxH / crop.span, boxW / crop.aspect);
          final width = height * crop.aspect;
          final left = (boxW / 2 - crop.x * width).clamp(boxW - width, 0.0);
          final top = (boxH / 2 - crop.y * height).clamp(boxH - height, 0.0);
          final pixels = height * MediaQuery.devicePixelRatioOf(context);
          return ClipRect(
            child: Stack(
              children: [
                Positioned(
                  left: left,
                  top: top,
                  width: width,
                  height: height,
                  child: Image(
                    image: ResizeImage(
                      AssetImage(crop.asset),
                      height: pixels.round().clamp(1, 1100),
                      policy: ResizeImagePolicy.fit,
                    ),
                    fit: BoxFit.fill,
                    frameBuilder: _fadeIn,
                    color: crop.opaque ? tint : null,
                    colorBlendMode: crop.opaque ? BlendMode.multiply : null,
                    excludeFromSemantics: true,
                    filterQuality: FilterQuality.medium,
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}

class CharacterAvatar extends StatelessWidget {
  const CharacterAvatar(this.avatar, {super.key, this.size = 44});

  final CreatorAvatar avatar;
  final double size;

  @override
  Widget build(BuildContext context) => Container(
    width: size,
    height: size,
    decoration: BoxDecoration(
      shape: BoxShape.circle,
      border: Border.all(color: context.colors.frame, width: 2),
      boxShadow: [
        BoxShadow(
          color: AppColors.primaryDeep.withValues(alpha: 0.16),
          blurRadius: 10,
          offset: const Offset(0, 4),
        ),
      ],
    ),
    child: ClipOval(child: CharacterPortrait(avatar)),
  );
}

/// Carries a creator's picture from their card to the avatar on their
/// profile, and back. The rounded square becomes a circle on the way.
class CreatorPortraitHero extends StatelessWidget {
  const CreatorPortraitHero({
    super.key,
    required this.creatorId,
    required this.avatar,
    required this.child,
    this.radius,
  });

  final String creatorId;
  final CreatorAvatar avatar;
  final Widget child;

  /// Corners of [child], or null when it is a circle.
  final double? radius;

  @override
  Widget build(BuildContext context) => Hero(
    tag: ('creator', creatorId),
    transitionOnUserGestures: true,
    flightShuttleBuilder: (_, animation, direction, from, to) {
      final card = direction == HeroFlightDirection.push ? from : to;
      // Drawn at the card's size and scaled, so that the picture is not
      // decoded again for every size on the way.
      final size = (card.findRenderObject()! as RenderBox).size;
      final corner =
          (card.findAncestorWidgetOfExactType<CreatorPortraitHero>()?.radius ??
          18);
      final picture = FittedBox(
        fit: BoxFit.cover,
        clipBehavior: Clip.hardEdge,
        child: SizedBox.fromSize(size: size, child: CharacterPortrait(avatar)),
      );
      return AnimatedBuilder(
        animation: animation,
        builder: (context, child) => LayoutBuilder(
          builder: (context, constraints) => ClipRRect(
            borderRadius: BorderRadius.circular(
              corner +
                  (constraints.biggest.shortestSide / 2 - corner) *
                      animation.value,
            ),
            child: child,
          ),
        ),
        child: picture,
      );
    },
    child: child,
  );
}
