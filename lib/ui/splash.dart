import 'dart:async';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/widgets.dart';

import 'theme.dart';

const splashBackground = brandNavy;

const _icon = AssetImage('assets/branding/icon.png');
const _art = AssetImage('assets/branding/splash.png');

// Measured from splash.png (940 x 1672 px).
const _artSize = Size(940, 1672);
// Where icon.png lines up exactly with the logo painted into splash.png.
const _iconInArt = Rect.fromLTWH(171.8, 305.2, 586.1, 586.1);
// Logo plus the "VOLLEYBALL STATISTICS" wordmark, which must always be on screen.
const _brandInArt = Rect.fromLTRB(150, 416, 790, 992);

// Android 12+ draws the adaptive launcher icon at 240 dp, masked to a 160 dp
// circle; our icon artwork is inset 8% inside it (see pubspec.yaml).
const _systemIconSize = 240 * 0.84;
const _systemMaskRadius = 80 / _systemIconSize;

/// Decodes the icon before the first frame so the hand-off from the system
/// splash has no blank frame. The artwork decodes alongside.
Future<void> precacheSplash() {
  unawaited(_decode(_art));
  return _decode(_icon);
}

Future<void> _decode(ImageProvider provider) {
  final done = Completer<void>();
  final stream = provider.resolve(ImageConfiguration.empty);
  late final ImageStreamListener listener;
  void finish() {
    if (done.isCompleted) return;
    done.complete();
    stream.removeListener(listener);
  }

  listener = ImageStreamListener((_, _) => finish(), onError: (_, _) => finish());
  stream.addListener(listener);
  return done.future;
}

/// Covers the screen where possible, but scales down on landscape and tablet
/// screens so the logo and wordmark always fit.
({double scale, Offset origin}) _layout(Size screen) {
  final cover = math.max(screen.width / _artSize.width, screen.height / _artSize.height);
  final fit = math.min(
    screen.width * 0.92 / _brandInArt.width,
    screen.height * 0.6 / _brandInArt.height,
  );
  final scale = math.min(cover, fit);
  final margin = screen.height * 0.08;
  final top = ((screen.height - _artSize.height * scale) / 2).clamp(
    margin - _brandInArt.top * scale,
    screen.height - margin - _brandInArt.bottom * scale,
  );
  return (scale: scale, origin: Offset((screen.width - _artSize.width * scale) / 2, top));
}

/// Shown while data loads. Picks up the launcher icon exactly where the system
/// splash leaves it, carries it onto the logo in the splash artwork, and opens
/// the artwork outwards from there.
class SplashView extends StatefulWidget {
  const SplashView({super.key});

  @override
  State<SplashView> createState() => _SplashViewState();
}

class _SplashViewState extends State<SplashView> with SingleTickerProviderStateMixin {
  static const _move = Interval(0.08, 0.55, curve: Curves.easeInOutCubic);
  static const _reveal = Interval(0.35, 1, curve: Curves.easeOutCubic);
  static const _fade = Interval(0.6, 0.85, curve: Curves.easeOut);

  late final _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1400),
  );

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_controller.status != AnimationStatus.dismissed) return;
    if (MediaQuery.maybeDisableAnimationsOf(context) ?? false) {
      _controller.value = 1;
    } else {
      _controller.forward();
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ColoredBox(
      color: splashBackground,
      child: LayoutBuilder(builder: (context, constraints) {
        final screen = constraints.biggest;
        final (:scale, :origin) = _layout(screen);
        final artRect = origin & _artSize * scale;
        final iconStart = Rect.fromCenter(
          center: screen.center(Offset.zero),
          width: _systemIconSize,
          height: _systemIconSize,
        );
        final iconEnd = Rect.fromLTWH(
          origin.dx + _iconInArt.left * scale,
          origin.dy + _iconInArt.top * scale,
          _iconInArt.width * scale,
          _iconInArt.height * scale,
        );
        return AnimatedBuilder(
          animation: _controller,
          child: _Artwork(rect: artRect, screen: screen),
          builder: (context, artwork) {
            final t = _controller.value;
            final move = _move.transform(t);
            final reveal = _reveal.transform(t);
            final opacity = 1 - _fade.transform(t);
            final badge = Rect.lerp(iconStart, iconEnd, move)!;
            // The hard circular mask of the system splash softens into a vignette.
            final inner = ui.lerpDouble(_systemMaskRadius, 0.3, move)!;
            final outer = ui.lerpDouble(_systemMaskRadius + 0.003, 0.48, move)!;
            return Stack(
              children: [
                if (reveal > 0)
                  Positioned.fill(
                    child: reveal == 1
                        ? artwork!
                        : _RevealMask(center: badge.center, progress: reveal, child: artwork!),
                  ),
                if (opacity > 0)
                  Positioned.fromRect(
                    rect: badge,
                    child: Opacity(
                      opacity: opacity,
                      child: ShaderMask(
                        blendMode: BlendMode.dstIn,
                        shaderCallback: (bounds) => ui.Gradient.radial(
                          bounds.center,
                          bounds.width,
                          const [Color(0xFFFFFFFF), Color(0xFFFFFFFF), Color(0x00FFFFFF)],
                          [0, inner, outer],
                        ),
                        child: const Image(image: _icon, fit: BoxFit.fill, gaplessPlayback: true),
                      ),
                    ),
                  ),
              ],
            );
          },
        );
      }),
    );
  }
}

/// Reveals [child] through a soft-edged circle growing from [center] until it
/// covers the screen.
class _RevealMask extends StatelessWidget {
  const _RevealMask({required this.center, required this.progress, required this.child});

  final Offset center;
  final double progress;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return ShaderMask(
      blendMode: BlendMode.dstIn,
      shaderCallback: (bounds) {
        final reach = [
          bounds.topLeft,
          bounds.topRight,
          bounds.bottomLeft,
          bounds.bottomRight,
        ].map((corner) => (corner - center).distance).reduce(math.max);
        final edge = bounds.shortestSide * 0.35;
        final radius = math.max((reach + edge) * progress, 1.0);
        return ui.Gradient.radial(
          center,
          radius,
          const [Color(0xFFFFFFFF), Color(0xFFFFFFFF), Color(0x00FFFFFF)],
          [0, math.max(0.0, 1 - edge / radius), 1],
        );
      },
      child: child,
    );
  }
}

/// The splash artwork placed at [rect]. Where it doesn't reach the screen edges
/// (landscape, tablets) a blurred copy fills in and the artwork's sides fade
/// into it.
class _Artwork extends StatelessWidget {
  const _Artwork({required this.rect, required this.screen});

  final Rect rect;
  final Size screen;

  @override
  Widget build(BuildContext context) {
    final covers = rect.left <= 0.5 &&
        rect.top <= 0.5 &&
        rect.right >= screen.width - 0.5 &&
        rect.bottom >= screen.height - 0.5;
    const art = Image(image: _art, fit: BoxFit.fill, gaplessPlayback: true);
    return Stack(
      children: [
        if (!covers) ...[
          Positioned.fill(
            child: ImageFiltered(
              imageFilter: ui.ImageFilter.blur(sigmaX: 32, sigmaY: 32, tileMode: TileMode.mirror),
              child: const Image(image: _art, fit: BoxFit.cover, gaplessPlayback: true),
            ),
          ),
          Positioned.fill(child: ColoredBox(color: splashBackground.withValues(alpha: 0.45))),
        ],
        Positioned.fromRect(
          rect: rect,
          child: covers
              ? art
              : ShaderMask(
                  blendMode: BlendMode.dstIn,
                  shaderCallback: (bounds) => const LinearGradient(
                    colors: [
                      Color(0x00FFFFFF),
                      Color(0xFFFFFFFF),
                      Color(0xFFFFFFFF),
                      Color(0x00FFFFFF),
                    ],
                    stops: [0, 0.14, 0.86, 1],
                  ).createShader(bounds),
                  child: art,
                ),
        ),
      ],
    );
  }
}
