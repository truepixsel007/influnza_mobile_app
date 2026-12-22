import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../core/constants/app_assets.dart';
import '../../core/navigation/app_navigation.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_theme.dart';
import '../../core/theme/app_typography.dart';
import '../../widgets/app_art.dart';
import '../../widgets/app_background.dart';
import '../../core/app_scope.dart';
import '../../models/app_user.dart';
import '../../widgets/glossy_icon.dart';
import '../auth/after_sign_in.dart';
import '../onboarding/onboarding_screen.dart';

class SplashScreen extends StatefulWidget {
  const SplashScreen({
    super.key,
    this.transitionDuration = const Duration(seconds: 3),
  });

  final Duration transitionDuration;

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen>
    with TickerProviderStateMixin {
  late final _intro = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 2200),
  );
  late final _ambient = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 3600),
  );
  Timer? _timer;
  bool _started = false;

  /// Signs back in with the session saved by an earlier launch, while the
  /// animation plays.
  late final Future<AppUser?> _restoring = AppScope.of(
    context,
  ).auth.restoreSession().catchError((Object _) => null);

  Animation<double> _phase(double begin, double end, Curve curve) =>
      CurvedAnimation(
        parent: _intro,
        curve: Interval(begin, end, curve: curve),
      );

  late final _turn = _phase(0, 0.6, Curves.easeOutCubic);
  late final _pop = _phase(0, 0.5, Curves.easeOutBack);
  late final _orbit = _phase(0.35, 0.75, Curves.easeOutBack);
  late final _word = _phase(0.4, 0.8, Curves.easeOutCubic);
  late final _shine = _phase(0.5, 0.95, Curves.easeInOut);
  late final _tagline = _phase(0.6, 1, Curves.easeOut);

  @override
  void initState() {
    super.initState();
    // Count from the first frame the user actually sees, not from when this
    // state was made: on a slow first frame (a debug build on a device) a
    // timer started here can run out before the splash is ever drawn.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      unawaited(_restoring);
      _timer = Timer(widget.transitionDuration, _leave);
    });
  }

  Future<void> _leave() async {
    final user = await _restoring;
    if (!mounted) return;
    if (user == null) return context.replaceWith(const OnboardingScreen());
    AppScope.of(context).session.signIn(user);
    context.replaceWith(homeFor(user));
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_started) return;
    _started = true;
    if (MediaQuery.disableAnimationsOf(context)) {
      _intro.value = 1;
    } else {
      _intro.forward();
      _ambient.repeat();
    }
  }

  @override
  void dispose() {
    _timer?.cancel();
    _intro.dispose();
    _ambient.dispose();
    super.dispose();
  }

  /// Always light: it continues the native launch screen, which is a picture
  /// of this screen's first frame.
  @override
  Widget build(BuildContext context) => Theme(
    data: AppTheme.light,
    child: AnnotatedRegion<SystemUiOverlayStyle>(
      value: AppTheme.lightOverlay,
      child: Builder(builder: _buildPage),
    ),
  );

  Widget _buildPage(BuildContext context) => Scaffold(
    body: AppBackground(
      plain: true,
      child: SafeArea(
        child: Center(
          child: FittedBox(
            fit: BoxFit.scaleDown,
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: AnimatedBuilder(
                animation: Listenable.merge([_intro, _ambient]),
                builder: (context, _) => Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    _buildLogo(),
                    const SizedBox(height: 34),
                    _buildWordmark(context),
                    const SizedBox(height: 10),
                    Opacity(
                      opacity: _tagline.value,
                      child: Transform.translate(
                        offset: Offset(0, 12 * (1 - _tagline.value)),
                        child: Text(
                          AppStrings.tagline,
                          style: context.text.bodyLarge
                              .muted(context)
                              .copyWith(fontSize: 17)
                              .weight(FontWeight.w500),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    ),
  );

  Widget _buildLogo() {
    final wave = math.sin(_ambient.value * 2 * math.pi);
    final sway = math.cos(_ambient.value * 2 * math.pi);
    return SizedBox(
      width: 310,
      height: 300,
      child: Stack(
        alignment: Alignment.center,
        children: [
          Transform.scale(
            scale: 0.6 + 0.4 * _pop.value,
            child: Transform.translate(
              offset: Offset(0, 5 * wave),
              child: LogoBadge3D(
                rotationY: -1.0 * (1 - _turn.value) - 0.34 + 0.14 * sway,
                rotationX: 0.4 * (1 - _turn.value) + 0.14 + 0.05 * wave,
                shine: _shine.value,
              ),
            ),
          ),
          _satellite(
            const Offset(-126, -86),
            Icons.favorite_rounded,
            IconTone.pink,
            46,
            wave,
          ),
          _satellite(
            const Offset(128, -62),
            Icons.photo_camera_rounded,
            IconTone.orange,
            42,
            sway,
          ),
          _satellite(
            const Offset(-120, 92),
            Icons.currency_rupee_rounded,
            IconTone.green,
            40,
            -sway,
          ),
          _satellite(
            const Offset(122, 98),
            Icons.handshake_rounded,
            IconTone.blue,
            46,
            -wave,
          ),
        ],
      ),
    );
  }

  Widget _satellite(
    Offset position,
    IconData icon,
    IconTone tone,
    double size,
    double drift,
  ) => Transform.translate(
    offset: position * _orbit.value + Offset(0, 5 * drift),
    child: Opacity(
      opacity: _orbit.value.clamp(0, 1),
      child: Transform.rotate(
        angle: 0.12 * drift,
        child: GlossyIcon(icon, tone: tone, size: size),
      ),
    ),
  );

  Widget _buildWordmark(BuildContext context) => Opacity(
    opacity: _word.value,
    child: Transform.translate(
      offset: Offset(0, 22 * (1 - _word.value)),
      child: ShaderMask(
        blendMode: BlendMode.srcIn,
        shaderCallback: (bounds) => const LinearGradient(
          colors: [
            Color(0xFF27104F),
            AppColors.primaryDeep,
            AppColors.pinkDeep,
          ],
          stops: [0, 0.6, 1],
        ).createShader(bounds),
        child: Text(
          AppStrings.brand,
          style: context.text.displaySmall?.copyWith(
            color: Colors.white,
            fontSize: 44,
            letterSpacing: 2 + 10 * (1 - _word.value),
          ),
        ),
      ),
    ),
  );
}

/// The logo glyph extruded into 3D above a glass tile. Depth comes from
/// stacking tinted copies along the z axis inside a perspective transform.
class LogoBadge3D extends StatelessWidget {
  const LogoBadge3D({
    super.key,
    required this.rotationX,
    required this.rotationY,
    required this.shine,
  });

  final double rotationX;
  final double rotationY;

  /// Position of the light sweep, from 0 to 1.
  final double shine;

  static const _size = 188.0;
  static const _layers = 14;
  static const _layerGap = 2.0;

  /// Decodes the logo ahead of time. The native launch screen already shows
  /// it, so the splash screen's first frame must not draw the tile without it.
  static Future<void> precache(double devicePixelRatio) => ArtImage.precache(
    AppAssets.logo,
    height: _size,
    devicePixelRatio: devicePixelRatio,
  );

  @override
  Widget build(BuildContext context) => SizedBox.square(
    dimension: _size,
    child: Stack(
      clipBehavior: Clip.none,
      children: [
        _atDepth(
          26,
          Container(
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(54),
              gradient: const LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [Colors.white, Color(0xFFEFE2FF), Color(0xFFFFDDEE)],
              ),
              border: Border.all(color: Colors.white, width: 2),
              boxShadow: [
                BoxShadow(
                  color: AppColors.primaryDeep.withValues(alpha: 0.24),
                  blurRadius: 44,
                  offset: const Offset(0, 24),
                ),
              ],
            ),
          ),
        ),
        for (var i = _layers; i > 0; i--)
          _atDepth(
            i * _layerGap - 14,
            ColorFiltered(
              colorFilter: ColorFilter.mode(
                Color.lerp(
                  const Color(0xFF4C1D95),
                  const Color(0xFF3B0F7A),
                  i / _layers,
                )!,
                BlendMode.srcIn,
              ),
              child: _glyph(),
            ),
          ),
        _atDepth(
          -14,
          ShaderMask(
            blendMode: BlendMode.srcATop,
            shaderCallback: (bounds) {
              final x = -2 + 4 * shine;
              return LinearGradient(
                begin: Alignment(x - 0.5, -0.6),
                end: Alignment(x + 0.5, 0.6),
                colors: [
                  Colors.white.withValues(alpha: 0),
                  Colors.white.withValues(alpha: 0.75),
                  Colors.white.withValues(alpha: 0),
                ],
              ).createShader(bounds);
            },
            child: _glyph(semanticLabel: '${AppStrings.brand} logo'),
          ),
        ),
      ],
    ),
  );

  /// Each layer gets the whole matrix. With nested transforms the engine
  /// flattens the z offset and the glyph loses its thickness.
  Widget _atDepth(double z, Widget child) => Positioned.fill(
    child: Transform(
      alignment: Alignment.center,
      transform: Matrix4.identity()
        ..setEntry(3, 2, 0.0014)
        ..rotateX(rotationX)
        ..rotateY(rotationY)
        ..multiply(Matrix4.translationValues(0, 0, z)),
      child: child,
    ),
  );

  Widget _glyph({String? semanticLabel}) => Semantics(
    image: semanticLabel != null,
    label: semanticLabel,
    child: Transform.scale(
      scale: 1.3,
      child: const ArtImage(AppAssets.logo, height: _size),
    ),
  );
}
