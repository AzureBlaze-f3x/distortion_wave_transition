import 'dart:math' as math;
import 'dart:ui' show Canvas, Color, Offset, Paint, Rect;

import 'wave_front.dart';
import 'wave_style.dart';

/// Draws the tiny white sparks: during the anticipation they hop toward the
/// source, and at launch they are thrown out with the front.
void paintWaveParticles(
  Canvas canvas,
  WaveFront front,
  Rect source,
  WaveStyle style,
) {
  final paint = Paint();
  for (var index = 0; index < style.particleCount; index++) {
    final particle = _Particle(index, style);
    final opacity = particle.opacity(front);
    if (opacity <= 0) continue;
    paint.color = Color.fromRGBO(255, 255, 255, math.min(opacity, 1));
    canvas.drawCircle(particle.point(front, source), particle.size / 2, paint);
  }
}

class _Particle {
  _Particle(int index, this.style) : id = index + 1.0;

  final WaveStyle style;
  final double id;

  // Low-discrepancy sequences: evenly scattered, the same on every run.
  double _scatter(double step) => (id * step) % 1.0;

  late final column = (_scatter(0.7548776662) * 2 - 1) * 0.92;
  late final heading = _scatter(0.7548776662) * 2 * math.pi;
  late final pace = 0.35 + 0.72 * math.sqrt(_scatter(0.8191725134));
  late final drift = 15 + 50 * _scatter(0.6710436067);
  late final sway = 3 + 11 * _scatter(0.4142135624);
  late final swayRate = 2.5 + 3.5 * _scatter(0.7320508076);
  late final twinkleRate = 8 + 12 * _scatter(0.2360679775);
  late final phase = _scatter(0.6180339887) * 2 * math.pi;
  late final life = style.particleLife * (0.4 + 0.6 * _scatter(0.6457513111));
  late final size =
      style.particleSize * (0.55 + 0.45 * math.pow(_scatter(0.5497004779), 2));
  late final brightness = 0.3 + 0.7 * _scatter(0.6055512755);
  late final hop = 0.16 + 0.14 * _scatter(0.1231056256);
  late final hopOffset = _scatter(0.4721359550);
  late final spread = style.particleSpread.clamp(0.0, 1.0);

  (double count, double along) _hopAt(double time) {
    final hops = time / hop + hopOffset;
    final count = hops.floorToDouble();
    return (count, hops - count);
  }

  double opacity(WaveFront front) {
    final twinkle = 0.5 + 0.5 * math.sin(front.time * twinkleRate + phase);
    final glint = brightness * (0.7 + 0.3 * twinkle);
    if (!front.launched) {
      final along = _hopAt(front.time).$2;
      final hopping = smooth(0, 0.25, along) * (1 - smooth(0.55, 1, along));
      final a = style.anticipation;
      final ending = 1 - smooth(a * 0.75, a, front.time);
      return front.sparkle * hopping * ending * glint * style.gatherDots;
    }
    return (1 - smooth(life * 0.55, life, front.flying)) * glint;
  }

  Offset point(WaveFront front, Rect source) {
    if (!front.launched) return _inflow(front, source);
    return front.ring ? _ringOutflow(front, source) : _outflow(front, source);
  }

  static double _hash(double i, double n, double salt) {
    final x = math.sin(i * 12.9898 + n * 78.233 + salt * 37.719) * 43758.5453;
    return x - x.floorToDouble();
  }

  Offset _inflow(WaveFront front, Rect source) {
    final (count, along) = _hopAt(front.time);
    final reach = style.particleReach;
    final flight = style.particleFlight;
    final corner = math.min(source.width, source.height) / 2;

    if (front.ring) {
      final angle = _hash(id, count, 1) * 2 * math.pi;
      final nearest = corner + style.particleGap + flight;
      final away = nearest + math.max(reach - nearest, 0) * _hash(id, count, 2);
      final distance = away - flight * along * along;
      return source.center + Offset.fromDirection(angle, distance);
    }

    final half = (front.sideways ? source.height : source.width) / 2;
    final face = (front.sideways ? source.width : source.height) / 2;
    final x = (_hash(id, count, 1) * 2 - 1) * (half + 24);
    final nearest = style.particleGap + flight;
    final away = nearest + math.max(reach - nearest, 0) * _hash(id, count, 2);

    // In the source's frame: along its long side, out the way the wave goes.
    Offset onSource(double a, double out) => front.sideways
        ? source.center + Offset(out, a)
        : source.center + Offset(a, -out);

    final start = onSource(x, face + away);
    final target = onSource(
      math.min(math.max(x, -half + corner), half - corner),
      face,
    );
    final delta = target - start;
    final length = math.max(delta.distance, 1);
    return start + delta * (flight * along * along / length);
  }

  double _swaying(WaveFront front) =>
      sway *
      math.sin(swayRate * front.flying + phase) *
      math.min(front.flying / 0.25, 1);

  Offset _outflow(WaveFront front, Rect source) {
    final start = math.min(source.width, source.height) / 2;
    final widening = 1 + 0.22 * front.moved * pace * spread;
    final x =
        column *
            (front.sideways ? source.height : source.width) /
            2 *
            widening +
        _swaying(front);
    final height =
        (start + (front.radius - start) * pace * spread) *
            (1 - 0.3 * column * column) +
        drift * front.flying * spread;
    final cs = math.cos(front.tilt), sn = math.sin(front.tilt);
    return front.origin + Offset(cs * x + sn * height, sn * x - cs * height);
  }

  Offset _ringOutflow(WaveFront front, Rect source) {
    final edge = math.min(source.width, source.height) / 2;
    final distance =
        edge + ((front.radius - edge) * pace + drift * front.flying) * spread;
    final s = _swaying(front);
    final dx = math.cos(heading), dy = math.sin(heading);
    return front.origin +
        Offset(dx * distance - dy * s, dy * distance + dx * s);
  }
}
