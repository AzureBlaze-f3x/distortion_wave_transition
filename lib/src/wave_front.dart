import 'dart:math' as math;
import 'dart:ui' show Offset, Rect, Size;

import 'wave_style.dart';

double smooth(double a, double b, double x) {
  final t = ((x - a) / (b - a)).clamp(0.0, 1.0);
  return t * t * (3 - 2 * t);
}

/// Where the wave is at one moment: a pure function of progress, so it can be
/// scrubbed, reversed and frozen.
///
/// Gravity pulls everything toward the source; the front launches off the
/// source's outline and crosses the screen; the colour it left on the edges is
/// then wiped away by a second, later front.
class WaveFront {
  factory WaveFront({
    required double progress,
    required Rect source,
    required Size size,
    required WaveStyle style,
    Offset? focus,
  }) {
    final duration = style.duration;
    final t = progress.clamp(0.0, 1.0) * duration;
    final sinceLaunch = t - style.anticipation;
    final anticipation = math.max(style.anticipation, 0.001);
    final gathered = smooth(0, anticipation, t);
    final x = (sinceLaunch / style.travel).clamp(0.0, 1.0);
    final moved = x <= 0 ? 0.0 : (x >= 1 ? 1.0 : style.easing.transform(x));

    final ring = style.type == WaveType.center;
    final sideways = style.type == WaveType.horizontal;
    final fullSquash = ring ? 1.0 : _arcSquash;
    final startRadius = math.min(source.width, source.height) / 2;
    final length = sideways ? source.height : source.width;
    final startSpine = ring ? 0.0 : math.max(0.0, length / 2 - startRadius);
    final turned = sideways ? math.pi / 2 : 0.0;
    final axis = Offset(math.cos(turned), math.sin(turned));

    // Touched off-centre, the wave leans toward the finger.
    var lean = 0.0;
    if (!ring && focus != null) {
      final off = sideways
          ? focus.dy - source.center.dy
          : focus.dx - source.center.dx;
      lean = (off / math.max(length / 2, 1)).clamp(-1.0, 1.0);
    }
    final fullShift = lean * length / 2 * style.orientation;
    final fullLean = lean * style.orientation * _maxTilt;
    final fullTilt = turned + fullLean;
    final opening = smooth(0, 0.45, moved);

    // The radius at which the front has left the farthest corner.
    final cs = math.cos(fullTilt), sn = math.sin(fullTilt);
    var reach = 0.0;
    for (final corner in [
      Offset.zero,
      Offset(size.width, 0),
      Offset(0, size.height),
      Offset(size.width, size.height),
    ]) {
      final d = corner - source.center - axis * fullShift;
      final fx = (cs * d.dx + sn * d.dy) * fullSquash;
      final fy = -sn * d.dx + cs * d.dy;
      reach = math.max(reach, math.sqrt(fx * fx + fy * fy));
    }
    final crossed = reach + (style.swell + _coverZone) * fullSquash;
    final settling = 1 - smooth(_settleStart, _settleEnd, x);

    final facing = smooth(0, 0.1, moved);
    final launchRadius = startRadius + math.max(style.launchGap, 0);
    final radius = sinceLaunch < 0
        ? launchRadius + style.inhale * (1 - gathered)
        : launchRadius + (crossed + _overshoot - launchRadius) * moved;

    final gatheredGlow = math.min(0.5 * math.max(style.gatherGlow, 0), 1.0);

    final clearStart = startRadius - style.rimSoftness;
    final clearEnd = reach + (style.rimSoftness + style.swell) * fullSquash;
    double wipe(double delay, double length) {
      final w = ((sinceLaunch - delay) / math.max(length, 0.01)).clamp(
        0.0,
        1.0,
      );
      final eased = w <= 0
          ? 0.0
          : (w >= 1 ? 1.0 : style.rimEasing.transform(w));
      return clearStart + (clearEnd - clearStart) * eased;
    }

    return WaveFront._(
      origin: source.center + axis * (fullShift * facing),
      tilt: turned + fullLean * facing,
      spine: startSpine * (1 - opening),
      radius: radius,
      moved: moved,
      squash: 1 + (fullSquash - 1) * smooth(0, 0.5, moved),
      time: t,
      energy: smooth(0, 0.05, x) * settling,
      swell: style.swell * smooth(0, 0.3, moved),
      size: size,
      gravity: style.pull * gathered * (1 - smooth(0, _release, sinceLaunch)),
      glow: sinceLaunch < 0
          ? gatheredGlow * gathered
          : (gatheredGlow + (1 - gatheredGlow) * smooth(0, 0.07, x)) * settling,
      clearRadius: wipe(style.linger, style.rimFade),
      hairClearRadius: wipe(
        style.linger + style.hairlineLinger,
        style.hairlineFade,
      ),
      rim:
          style.rimStrength *
          smooth(0, 0.1, x) *
          (1 - smooth(0.9, 1, t / duration)),
      sparkle: smooth(0, anticipation * 0.35, t),
      flying: math.max(sinceLaunch, 0),
      launched: sinceLaunch > 0,
      hasCleared: radius > crossed,
      ring: ring,
      sideways: sideways,
      hold: ring ? startRadius : 0,
    );
  }

  const WaveFront._({
    required this.origin,
    required this.tilt,
    required this.spine,
    required this.radius,
    required this.moved,
    required this.squash,
    required this.time,
    required this.energy,
    required this.swell,
    required this.size,
    required this.gravity,
    required this.glow,
    required this.clearRadius,
    required this.hairClearRadius,
    required this.rim,
    required this.sparkle,
    required this.flying,
    required this.launched,
    required this.hasCleared,
    required this.ring,
    required this.sideways,
    required this.hold,
  });

  static const _coverZone = 60.0;
  static const _arcSquash = 1.4;
  static const _release = 0.22;
  static const _overshoot = 100.0;
  static const _maxTilt = 0.45;
  static const _settleStart = 0.2, _settleEnd = 0.55;

  final Offset origin;
  final double tilt, spine, radius, moved, squash, time, energy, swell;
  final Size size;
  final double gravity, glow, clearRadius, hairClearRadius, rim;
  final double sparkle, flying, hold;
  final bool launched, hasCleared, ring, sideways;

  /// The first 20 float uniforms of both shaders (uA…uE).
  List<double> get uniforms => [
    origin.dx, origin.dy, spine, radius, //
    squash, time, energy, swell, //
    size.width, size.height, gravity, glow, //
    clearRadius, rim, tilt, ring ? 1 : 0, //
    hold, launched ? 1 : 0, hairClearRadius, 0,
  ];
}
