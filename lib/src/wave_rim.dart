import 'dart:math' as math;
import 'dart:ui' show Size;

/// Seven lumps that make the edge colour uneven, drifting and breathing.
/// Returns (centre, length, depth) for each, flattened.
List<double> waveRimLumps({
  required double time,
  required Size size,
  required double cornerRadius,
  required double pulse,
}) {
  const count = 7;
  final ex = math.max(size.width / 2 - cornerRadius, 0.0);
  final ey = math.max(size.height / 2 - cornerRadius, 0.0);
  final perimeter = 4 * (ex + ey + 0.5 * math.pi * cornerRadius);

  double hash(double i, double a, double b) {
    final x = math.sin(i * a + b) * 43758.5453;
    return x - x.floorToDouble();
  }

  final out = <double>[];
  for (var i = 0; i < count; i++) {
    final fi = i.toDouble();
    final a = hash(fi, 12.9898, 1.3);
    final b = hash(fi, 78.233, 4.1);
    final c = hash(fi, 39.425, 2.7);
    final centre =
        perimeter * (fi + 0.35 * a) / count +
        time * (-22 + 44 * b) * (1 + 2 * pulse);
    final length = perimeter / count * (0.2 + 0.25 * c);
    final breath =
        (0.25 + 0.3 * pulse) *
        math.sin(time * (1.1 + 1.2 * a) * (1 + pulse) + fi * 2.4);
    final depth = (0.2 + 2.6 * b) * (1 + breath);
    out.addAll([centre, length, depth]);
  }
  return out;
}
