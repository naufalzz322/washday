import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';

import '../app/theme.dart';
import 'brand.dart';

/// One clock drives the whole intro; [t] below is seconds since it started.
const _clockPeriod = Duration(hours: 1);

/// Safety net for environments that never report a first-frame timing.
const _firstFrameFallback = Duration(seconds: 6);

const _tileSize = 128.0;

/// Animated launch screen for Washday.
///
/// Timeline (seconds):
///   0.00 – 0.80  ink tile pops in
///   0.55 – 1.45  droplet falls into the tile and squashes on landing
///   1.30 – 2.00  wordmark slides up
///   1.80 – 2.40  spark spins in, then twinkles forever
///   1.40 – …     ripples, bubbles and loading dots loop
///
/// [onFinished] fires once [minDuration] has passed. Navigate from there
/// (ideally after your app init is also done).
///
/// Honors the OS "reduce motion" setting by showing the finished logo.
class WashdaySplashScreen extends StatefulWidget {
  const WashdaySplashScreen({
    super.key,
    this.onFinished,
    this.minDuration = const Duration(milliseconds: 2800),
    this.waitForFirstFrame = true,
  });

  final VoidCallback? onFinished;
  final Duration minDuration;

  /// Whether the intro waits for the engine to confirm the first frame is on
  /// screen. Tests turn this off so their clock is not tied to real timing.
  final bool waitForFirstFrame;

  @override
  State<WashdaySplashScreen> createState() => _WashdaySplashScreenState();
}

class _WashdaySplashScreenState extends State<WashdaySplashScreen>
    with SingleTickerProviderStateMixin {
  late final AnimationController _clock;
  Timer? _handOff;
  Timer? _fallback;
  bool _reduceMotion = false;
  bool _started = false;
  bool _watchingFirstFrame = true;

  @override
  void initState() {
    super.initState();
    _clock = AnimationController(vsync: this, duration: _clockPeriod);
    if (!widget.waitForFirstFrame) {
      _watchingFirstFrame = false;
      _start();
      return;
    }
    // The intro starts when the first frame is actually on screen, not when it
    // is built. A cold start can spend seconds rasterising that first frame
    // (GPU shader warm-up), and an intro started at build time would be over
    // before anyone saw it.
    SchedulerBinding.instance.addTimingsCallback(_onFirstFrameTimings);
    // If no timing ever arrives, start anyway rather than sit on a still frame.
    _fallback = Timer(_firstFrameFallback, _start);
  }

  void _onFirstFrameTimings(List<FrameTiming> timings) => _start();

  void _stopWatchingFirstFrame() {
    if (!_watchingFirstFrame) return;
    _watchingFirstFrame = false;
    SchedulerBinding.instance.removeTimingsCallback(_onFirstFrameTimings);
  }

  /// Begins the intro and the hand-off timer. Runs once.
  void _start() {
    if (_started || !mounted) return;
    _started = true;
    _stopWatchingFirstFrame();
    _fallback?.cancel();
    _fallback = null;
    if (!_reduceMotion && !_clock.isAnimating) _clock.repeat();
    _scheduleHandOff();
  }

  void _scheduleHandOff() {
    _handOff?.cancel();
    _handOff = Timer(widget.minDuration, () {
      if (mounted) widget.onFinished?.call();
    });
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final reduceMotion = MediaQuery.of(context).disableAnimations;
    if (reduceMotion == _reduceMotion) return;
    _reduceMotion = reduceMotion;
    if (_reduceMotion) {
      _clock.stop();
    } else if (_started && !_clock.isAnimating) {
      _clock.repeat();
    }
  }

  @override
  void dispose() {
    _handOff?.cancel();
    _fallback?.cancel();
    _stopWatchingFirstFrame();
    _clock.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final bottomInset = MediaQuery.of(context).padding.bottom;
    return Scaffold(
      backgroundColor: WashdayColors.launch,
      body: AnimatedBuilder(
        animation: _clock,
        builder: (context, _) {
          final t = _reduceMotion
              ? 2.5
              : _clock.value * _clockPeriod.inSeconds.toDouble();
          return Stack(
            children: [
              if (!_reduceMotion)
                Positioned.fill(
                  child: CustomPaint(
                    painter: _BubblesPainter(t, WashdayColors.teal600),
                  ),
                ),
              Align(
                alignment: const Alignment(0, -0.1),
                child: Semantics(
                  label: 'Washday',
                  excludeSemantics: true,
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      _buildMark(t),
                      const SizedBox(height: 40),
                      _buildWordmark(t),
                    ],
                  ),
                ),
              ),
              Positioned(
                left: 0,
                right: 0,
                bottom: 72 + bottomInset,
                child: ExcludeSemantics(child: _buildDots(t)),
              ),
            ],
          );
        },
      ),
    );
  }

  // ── Tile + droplet + ripples ──────────────────────────────────────────────

  Widget _buildMark(double t) {
    final pop = _seg(t, 0, 0.8, Curves.easeOutBack);
    final popOpacity = _seg(t, 0, 0.3);
    return SizedBox(
      width: _tileSize,
      height: _tileSize,
      child: Stack(
        clipBehavior: Clip.none,
        alignment: Alignment.center,
        children: [
          if (!_reduceMotion)
            for (var i = 0; i < 3; i++) _buildRing(t, i),
          Opacity(
            opacity: popOpacity,
            child: Transform.scale(
              scale: 0.6 + 0.4 * pop,
              child: Container(
                width: _tileSize,
                height: _tileSize,
                decoration: BoxDecoration(
                  color: WashdayColors.ink,
                  borderRadius: BorderRadius.circular(_tileSize * 0.32),
                  boxShadow: const [
                    BoxShadow(
                      color: Color(0x140C1A23),
                      blurRadius: 30,
                      offset: Offset(0, 12),
                    ),
                  ],
                ),
              ),
            ),
          ),
          // The droplet is a sibling of the tile, not a child, so it can fall
          // in from above the tile instead of being clipped by its edges.
          _buildDrop(t),
        ],
      ),
    );
  }

  Widget _buildDrop(double t) {
    final p = _seg(t, 0.55, 1.45);
    if (p == 0) return const SizedBox.shrink();

    double dy, sx, sy;
    if (p < 0.65) {
      final k = Curves.easeIn.transform(p / 0.65);
      dy = _lerp(-110, 5, k);
      sx = _lerp(0.8, 1.12, k);
      sy = _lerp(1.2, 0.88, k);
    } else {
      final k = Curves.easeOut.transform((p - 0.65) / 0.35);
      dy = _lerp(5, 0, k);
      sx = _lerp(1.12, 1, k);
      sy = _lerp(0.88, 1, k);
    }

    return Opacity(
      opacity: (p / 0.15).clamp(0.0, 1.0),
      child: Transform.translate(
        offset: Offset(0, dy),
        child: Transform.scale(
          scaleX: sx,
          scaleY: sy,
          child: const WashdayDroplet(size: _tileSize * 0.58),
        ),
      ),
    );
  }

  Widget _buildRing(double t, int i) {
    // Ring i starts at 1.4s + i seconds and repeats every 3s.
    final p = (t - 1.4 - i) / 3.0;
    if (p < 0) return const SizedBox.shrink();
    final phase = p % 1.0;
    return Positioned.fill(
      child: Opacity(
        opacity: 0.55 * (1 - phase),
        child: Transform.scale(
          scale: 1 + 1.5 * Curves.easeOut.transform(phase),
          child: DecoratedBox(
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(_tileSize * 0.32),
              border: Border.all(color: WashdayColors.teal600, width: 2),
            ),
          ),
        ),
      ),
    );
  }

  // ── Wordmark + spark ──────────────────────────────────────────────────────

  Widget _buildWordmark(double t) {
    final up = _seg(t, 1.3, 2.0, Curves.easeOutCubic);
    final sparkIn = _seg(t, 1.8, 2.4, Curves.easeOutBack);

    var sparkScale = sparkIn;
    var sparkAngle = (1 - sparkIn) * -math.pi / 2;
    if (t > 2.5) {
      // Gentle twinkle, 2.4s period.
      final w = (1 - math.cos((t - 2.5) / 2.4 * 2 * math.pi)) / 2;
      sparkScale = 1 + 0.25 * w;
      sparkAngle = w * 25 * math.pi / 180;
    }

    return Opacity(
      opacity: up,
      child: Transform.translate(
        offset: Offset(0, 20 * (1 - up)),
        // Same structure as WashdayWordmark, scaled ~2.3x (20 → 46 px).
        child: Row(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Washday',
              style: WashdayType.style(
                size: 46,
                weight: 650,
                color: WashdayColors.ink,
                height: 1,
                letterSpacing: -2.3,
              ),
            ),
            Transform.translate(
              offset: const Offset(2, -7),
              child: Transform.rotate(
                angle: sparkAngle,
                child: Transform.scale(
                  scale: sparkScale,
                  child: Opacity(
                    opacity: sparkIn.clamp(0.0, 1.0),
                    child: const WashdaySpark(size: 28),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ── Loading dots ──────────────────────────────────────────────────────────

  Widget _buildDots(double t) {
    return Opacity(
      // The dots only appear once the logo has landed.
      opacity: _seg(t, 1.2, 1.6),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          for (var i = 0; i < 3; i++)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 5),
              child: _buildDot(t - 0.15 * i),
            ),
        ],
      ),
    );
  }

  Widget _buildDot(double t) {
    final x = t < 0 ? 0.0 : (t / 1.2) % 1.0;
    final double v = x < 0.4
        ? x / 0.4
        : x < 0.8
        ? 1 - (x - 0.4) / 0.4
        : 0.0;
    return Opacity(
      opacity: 0.35 + 0.65 * v,
      child: Transform.scale(
        scale: 0.6 + 0.4 * v,
        child: Container(
          width: 8,
          height: 8,
          decoration: const BoxDecoration(
            color: WashdayColors.teal600,
            shape: BoxShape.circle,
          ),
        ),
      ),
    );
  }
}

// ── Bubbles ─────────────────────────────────────────────────────────────────

class _Bubble {
  const _Bubble(this.left, this.size, this.period, this.delay);
  final double left, size, period, delay;
}

// Positions are for a 390 x 844 reference screen and scale to the real one.
const _bubbles = [
  _Bubble(40, 26, 7, 0),
  _Bubble(110, 14, 6, 1.5),
  _Bubble(300, 30, 8, 0.8),
  _Bubble(340, 16, 6.5, 2.8),
  _Bubble(220, 12, 5.5, 3.5),
  _Bubble(70, 18, 7.5, 4),
];

class _BubblesPainter extends CustomPainter {
  const _BubblesPainter(this.t, this.color);

  final double t;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final sx = size.width / 390;
    final sy = size.height / 844;
    for (final b in _bubbles) {
      if (t < b.delay) continue;
      final p = ((t - b.delay) / b.period) % 1.0;

      final dx = p < 0.5
          ? _lerp(0, 14, p / 0.5)
          : _lerp(14, -10, (p - 0.5) / 0.5);
      final dy = p < 0.5
          ? _lerp(0, -420, p / 0.5)
          : _lerp(-420, -880, (p - 0.5) / 0.5);
      final opacity = p < 0.1
          ? _lerp(0, 0.5, p / 0.1)
          : p < 0.9
          ? _lerp(0.5, 0.4, (p - 0.1) / 0.8)
          : _lerp(0.4, 0, (p - 0.9) / 0.1);

      final center = Offset(
        b.left * sx + b.size / 2 + dx,
        size.height + 40 - b.size / 2 + dy * sy,
      );
      canvas.drawCircle(
        center,
        b.size / 2,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2
          ..color = color.withAlpha((opacity * 255).round()),
      );
    }
  }

  @override
  bool shouldRepaint(covariant _BubblesPainter oldDelegate) =>
      oldDelegate.t != t;
}

// ── Helpers ─────────────────────────────────────────────────────────────────

double _lerp(double a, double b, double t) => a + (b - a) * t;

/// Progress (0–1) of [t] between [start] and [end], eased by [curve].
double _seg(
  double t,
  double start,
  double end, [
  Curve curve = Curves.linear,
]) => curve.transform(((t - start) / (end - start)).clamp(0.0, 1.0));
