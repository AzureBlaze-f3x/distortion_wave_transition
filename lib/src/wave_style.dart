import 'dart:math' as math;
import 'dart:ui' show Color;

import 'package:flutter/animation.dart' show Cubic;
import 'package:flutter/foundation.dart' show listEquals;

/// Which way the wave travels.
enum WaveType {
  /// Up the screen from a source near the bottom, such as a button.
  vertical,

  /// Across the screen from a tall source on the left, such as a side tab.
  horizontal,

  /// Out from the source as a ring, such as an avatar or an icon.
  center,
}

/// Up to seven colours along the front and the edges, plus a fringe ahead of
/// the front and one behind it.
class WavePalette {
  /// A palette of [colors] (1 to 7), with [ahead] leading the front and
  /// [behind] trailing it.
  const WavePalette({
    required this.colors,
    required this.ahead,
    required this.behind,
  });

  /// Builds a palette from [colors].
  ///
  /// [colors] must contain between 1 and 7 colours. [ahead] defaults to the
  /// first colour and [behind] to the last. The list is kept as given; do
  /// not mutate it afterwards.
  factory WavePalette.fromColors(
    List<Color> colors, {
    Color? ahead,
    Color? behind,
  }) {
    assert(
      colors.isNotEmpty && colors.length <= 7,
      'WavePalette takes between 1 and 7 colours.',
    );
    return WavePalette(
      colors: colors,
      ahead: ahead ?? colors.first,
      behind: behind ?? colors.last,
    );
  }

  /// Colours spread along the front. At most seven.
  final List<Color> colors;

  /// Fringe colour ahead of the front.
  final Color ahead;

  /// Fringe colour behind the front.
  final Color behind;

  /// Yellow, blue, violet, pink and peach.
  static const colorful = WavePalette(
    colors: [
      Color(0xFFFFC915),
      Color(0xFF7EC4FF),
      Color(0xFFB428E6),
      Color(0xFFEB64A0),
      Color(0xFFFFB07A),
      Color(0xFF9AA0FF),
      Color(0xFF7FD9EE),
    ],
    ahead: Color(0xFFFF7AB6),
    behind: Color(0xFF5ABEFF),
  );

  /// Greens, from deep to pale.
  static const green = WavePalette(
    colors: [
      Color(0xFF35BA00),
      Color(0xFF8CEB5A),
      Color(0xFF00C46E),
      Color(0xFFBEFA82),
      Color(0xFF28A03C),
      Color(0xFF6EE1A0),
      Color(0xFF5AD228),
    ],
    ahead: Color(0xFFC4FF78),
    behind: Color(0xFF009646),
  );

  /// Orange, coral and red.
  static const sunset = WavePalette(
    colors: [
      Color(0xFFFF5E3A),
      Color(0xFFFF8A3D),
      Color(0xFFFFC15A),
      Color(0xFFFF6B8A),
      Color(0xFFE23E57),
    ],
    ahead: Color(0xFFFFD27A),
    behind: Color(0xFFC81D4A),
  );

  /// Deep blue through cyan.
  static const ocean = WavePalette(
    colors: [
      Color(0xFF0B6E99),
      Color(0xFF1496C4),
      Color(0xFF3EC6E0),
      Color(0xFF7FDBFF),
      Color(0xFF1B4F72),
      Color(0xFF5DADE2),
    ],
    ahead: Color(0xFFD6F6FF),
    behind: Color(0xFF073B5A),
  );

  /// White to grey, for a quiet interface.
  static const mono = WavePalette(
    colors: [Color(0xFFFFFFFF), Color(0xFFD0D0D0), Color(0xFF9A9A9A)],
    ahead: Color(0xFFFFFFFF),
    behind: Color(0xFF6E6E6E),
  );

  /// The shader's colour uniforms: seven colours, then the two fringes.
  ///
  /// Fewer than seven colours are repeated from the last one so the shader
  /// always receives the same layout.
  List<double> toUniforms() {
    assert(colors.isNotEmpty && colors.length <= 7);
    return [
      for (var i = 0; i < 7; i++)
        ..._oklab(colors[math.min(i, colors.length - 1)]),
      ..._oklab(ahead),
      ..._oklab(behind),
    ];
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is WavePalette &&
        other.ahead == ahead &&
        other.behind == behind &&
        listEquals(other.colors, colors);
  }

  @override
  int get hashCode => Object.hash(Object.hashAll(colors), ahead, behind);

  static List<double> _oklab(Color color) {
    double linear(double c) => c <= 0.04045
        ? c / 12.92
        : math.pow((c + 0.055) / 1.055, 2.4).toDouble();
    double cbrt(double x) => math.pow(x, 1 / 3).toDouble();
    final r = linear(color.r), g = linear(color.g), b = linear(color.b);
    final l = cbrt(0.4122214708 * r + 0.5363325363 * g + 0.0514459929 * b);
    final m = cbrt(0.2119034982 * r + 0.6806995451 * g + 0.1073969566 * b);
    final s = cbrt(0.0883024619 * r + 0.2817188376 * g + 0.6299787005 * b);
    return [
      0.2104542553 * l + 0.7936177850 * m - 0.0040720468 * s,
      1.9779984951 * l - 2.4285922050 * m + 0.4505937099 * s,
      0.0259040371 * l + 0.7827717662 * m - 0.8086757660 * s,
    ];
  }
}

/// How a wave looks and moves.
///
/// Lengths are logical pixels and times are seconds. Start from [vertical],
/// [horizontal] or [center], then change what you need with [copyWith].
/// Colours live on [palette].
class WaveStyle {
  /// A wave with the given motion, shape and [palette].
  const WaveStyle({
    this.type = WaveType.vertical,
    this.anticipation = 0.5,
    this.travel = 2.28,
    this.easing = const Cubic(0.22, 1, 0.36, 1),
    this.returnSpeed = 1.45,
    this.launchGap = 0,
    this.linger = -0.35,
    this.rimFade = 3.03,
    this.rimEasing = const Cubic(0.42, 0, 0.58, 1),
    this.pull = 24,
    this.inhale = 56,
    this.gatherGlow = 0.33,
    this.gatherDots = 1,
    this.amplitude = 34,
    this.lensWidth = 150,
    this.aberration = 0.78,
    this.swell = 22,
    this.blur = 18,
    this.blurAhead = 90,
    this.blurBehind = 240,
    this.lead = 130,
    this.tail = 300,
    this.strength = 0.92,
    this.rimWidth = 14,
    this.rimUnevenness = 1,
    this.rimStrength = 0.82,
    this.rimSoftness = 343,
    this.rimPulse = 0.6,
    this.cornerRadius = 62,
    this.hairlineWidth = 1.5,
    this.hairlineOpacity = 0.9,
    this.hairlineWhite = 0.95,
    this.hairlineLinger = 0.47,
    this.hairlineFade = 3,
    this.orientation = 0.5,
    this.particleCount = 64,
    this.particleSize = 1.8,
    this.particleReach = 150,
    this.particleFlight = 30,
    this.particleGap = 24,
    this.particleLife = 2.19,
    this.particleSpread = 1,
    this.palette = WavePalette.colorful,
  });

  /// Across the screen from a tall source at the left.
  static const horizontal = WaveStyle(type: WaveType.horizontal);

  /// Up the screen from a button at the bottom.
  static const vertical = WaveStyle();

  /// A ring out from an avatar or icon, tuned for a sheet about 500 tall.
  static const center = WaveStyle(
    type: WaveType.center,
    anticipation: 0.25,
    travel: 3.43,
    rimFade: 2.51,
    pull: 14.4,
    inhale: 33.6,
    gatherGlow: 0,
    gatherDots: 0,
    amplitude: 20.4,
    lensWidth: 90,
    aberration: 0,
    swell: 13.2,
    blur: 10.8,
    blurAhead: 54,
    blurBehind: 144,
    lead: 78,
    tail: 180,
    strength: 0.6,
    rimStrength: 0.6,
    rimSoftness: 205.8,
    cornerRadius: 48,
    hairlineLinger: 0.96,
    particleCount: 89,
    particleReach: 90,
    particleFlight: 18,
    particleGap: 11,
    particleLife: 3.93,
    particleSpread: 0.64,
    palette: WavePalette.green,
  );

  /// Which way the wave travels.
  final WaveType type;

  /// Seconds content is pulled toward the source before launch.
  final double anticipation;

  /// Seconds for the front to cross and settle.
  final double travel;

  /// How the front covers its way.
  final Cubic easing;

  /// How much faster the wave collapses than it opened.
  final double returnSpeed;

  /// How far outside the source the front starts, in logical pixels.
  final double launchGap;

  /// Seconds after launch that the edge colour starts to wipe away.
  ///
  /// Negative values start the wipe before launch.
  final double linger;

  /// Seconds that the edge-colour wipe takes.
  final double rimFade;

  /// How the edge colour wipes away.
  final Cubic rimEasing;

  /// How hard content is pulled toward the source during anticipation.
  final double pull;

  /// How far the front draws in before it launches.
  final double inhale;

  /// Strength of the glow that gathers at the source before launch.
  final double gatherGlow;

  /// Strength of the sparks that hop toward the source before launch.
  final double gatherDots;

  /// How far the swell lifts content, in logical pixels.
  final double amplitude;

  /// Width of the lens that bends content along the front.
  final double lensWidth;

  /// Red and blue separation where content is bent.
  final double aberration;

  /// How far the front swells past the content it bends.
  final double swell;

  /// Blur radius on the front, in logical pixels.
  final double blur;

  /// How far ahead of the front the blur reaches.
  final double blurAhead;

  /// How far behind the front the blur reaches.
  final double blurBehind;

  /// How far the colour feathers ahead of the front.
  final double lead;

  /// How far the colour feathers behind the front.
  final double tail;

  /// Strength of the colour on the front, from 0 to 1.
  final double strength;

  /// Width of the colour left on the screen edges.
  final double rimWidth;

  /// How uneven that edge colour is. 0 is a flat band.
  final double rimUnevenness;

  /// Strength of the colour on the screen edges, from 0 to 1.
  final double rimStrength;

  /// How softly the edge colour fades inward.
  final double rimSoftness;

  /// How much the edge colour breathes. 0 holds it still.
  final double rimPulse;

  /// The screen's corner radius, followed by the edge colour.
  final double cornerRadius;

  /// Width of the bright hairline on the screen edges.
  final double hairlineWidth;

  /// Opacity of the hairline, from 0 to 1.
  final double hairlineOpacity;

  /// How white the hairline is, from 0 (palette colour) to 1 (white).
  final double hairlineWhite;

  /// Seconds after the edge colour starts wiping that the hairline follows.
  final double hairlineLinger;

  /// Seconds the hairline takes to wipe away.
  final double hairlineFade;

  /// How far the wave leans toward the touch, from 0 to 1.
  final double orientation;

  /// How many sparks ride the front.
  final int particleCount;

  /// Size of each spark, in logical pixels.
  final double particleSize;

  /// How far sparks travel inward before launch.
  final double particleReach;

  /// How far a spark hops in one beat before launch.
  final double particleFlight;

  /// Gap between the source and where sparks start.
  final double particleGap;

  /// How long sparks live after launch, in seconds.
  final double particleLife;

  /// How widely sparks spread as they fly, from 0 to 1.
  final double particleSpread;

  /// Colours of the front, the edges and the fringes.
  final WavePalette palette;

  /// Length of the whole transition, in seconds.
  double get duration =>
      anticipation +
      [
        travel * 0.6,
        linger + rimFade,
        linger + hairlineLinger + hairlineFade,
        particleLife,
      ].reduce(math.max);

  /// Returns a copy with the given fields replaced.
  ///
  /// [type] is kept unless you pass a new one. The presets are fixed, so this
  /// is how you recolour [vertical] or retune [center].
  WaveStyle copyWith({
    WaveType? type,
    double? anticipation,
    double? travel,
    Cubic? easing,
    double? returnSpeed,
    double? launchGap,
    double? linger,
    double? rimFade,
    Cubic? rimEasing,
    double? pull,
    double? inhale,
    double? gatherGlow,
    double? gatherDots,
    double? amplitude,
    double? lensWidth,
    double? aberration,
    double? swell,
    double? blur,
    double? blurAhead,
    double? blurBehind,
    double? lead,
    double? tail,
    double? strength,
    double? rimWidth,
    double? rimUnevenness,
    double? rimStrength,
    double? rimSoftness,
    double? rimPulse,
    double? cornerRadius,
    double? hairlineWidth,
    double? hairlineOpacity,
    double? hairlineWhite,
    double? hairlineLinger,
    double? hairlineFade,
    double? orientation,
    int? particleCount,
    double? particleSize,
    double? particleReach,
    double? particleFlight,
    double? particleGap,
    double? particleLife,
    double? particleSpread,
    WavePalette? palette,
  }) {
    return WaveStyle(
      type: type ?? this.type,
      anticipation: anticipation ?? this.anticipation,
      travel: travel ?? this.travel,
      easing: easing ?? this.easing,
      returnSpeed: returnSpeed ?? this.returnSpeed,
      launchGap: launchGap ?? this.launchGap,
      linger: linger ?? this.linger,
      rimFade: rimFade ?? this.rimFade,
      rimEasing: rimEasing ?? this.rimEasing,
      pull: pull ?? this.pull,
      inhale: inhale ?? this.inhale,
      gatherGlow: gatherGlow ?? this.gatherGlow,
      gatherDots: gatherDots ?? this.gatherDots,
      amplitude: amplitude ?? this.amplitude,
      lensWidth: lensWidth ?? this.lensWidth,
      aberration: aberration ?? this.aberration,
      swell: swell ?? this.swell,
      blur: blur ?? this.blur,
      blurAhead: blurAhead ?? this.blurAhead,
      blurBehind: blurBehind ?? this.blurBehind,
      lead: lead ?? this.lead,
      tail: tail ?? this.tail,
      strength: strength ?? this.strength,
      rimWidth: rimWidth ?? this.rimWidth,
      rimUnevenness: rimUnevenness ?? this.rimUnevenness,
      rimStrength: rimStrength ?? this.rimStrength,
      rimSoftness: rimSoftness ?? this.rimSoftness,
      rimPulse: rimPulse ?? this.rimPulse,
      cornerRadius: cornerRadius ?? this.cornerRadius,
      hairlineWidth: hairlineWidth ?? this.hairlineWidth,
      hairlineOpacity: hairlineOpacity ?? this.hairlineOpacity,
      hairlineWhite: hairlineWhite ?? this.hairlineWhite,
      hairlineLinger: hairlineLinger ?? this.hairlineLinger,
      hairlineFade: hairlineFade ?? this.hairlineFade,
      orientation: orientation ?? this.orientation,
      particleCount: particleCount ?? this.particleCount,
      particleSize: particleSize ?? this.particleSize,
      particleReach: particleReach ?? this.particleReach,
      particleFlight: particleFlight ?? this.particleFlight,
      particleGap: particleGap ?? this.particleGap,
      particleLife: particleLife ?? this.particleLife,
      particleSpread: particleSpread ?? this.particleSpread,
      palette: palette ?? this.palette,
    );
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is WaveStyle &&
        other.type == type &&
        other.anticipation == anticipation &&
        other.travel == travel &&
        other.easing == easing &&
        other.returnSpeed == returnSpeed &&
        other.launchGap == launchGap &&
        other.linger == linger &&
        other.rimFade == rimFade &&
        other.rimEasing == rimEasing &&
        other.pull == pull &&
        other.inhale == inhale &&
        other.gatherGlow == gatherGlow &&
        other.gatherDots == gatherDots &&
        other.amplitude == amplitude &&
        other.lensWidth == lensWidth &&
        other.aberration == aberration &&
        other.swell == swell &&
        other.blur == blur &&
        other.blurAhead == blurAhead &&
        other.blurBehind == blurBehind &&
        other.lead == lead &&
        other.tail == tail &&
        other.strength == strength &&
        other.rimWidth == rimWidth &&
        other.rimUnevenness == rimUnevenness &&
        other.rimStrength == rimStrength &&
        other.rimSoftness == rimSoftness &&
        other.rimPulse == rimPulse &&
        other.cornerRadius == cornerRadius &&
        other.hairlineWidth == hairlineWidth &&
        other.hairlineOpacity == hairlineOpacity &&
        other.hairlineWhite == hairlineWhite &&
        other.hairlineLinger == hairlineLinger &&
        other.hairlineFade == hairlineFade &&
        other.orientation == orientation &&
        other.particleCount == particleCount &&
        other.particleSize == particleSize &&
        other.particleReach == particleReach &&
        other.particleFlight == particleFlight &&
        other.particleGap == particleGap &&
        other.particleLife == particleLife &&
        other.particleSpread == particleSpread &&
        other.palette == palette;
  }

  @override
  int get hashCode => Object.hashAll([
    type,
    anticipation,
    travel,
    easing,
    returnSpeed,
    launchGap,
    linger,
    rimFade,
    rimEasing,
    pull,
    inhale,
    gatherGlow,
    gatherDots,
    amplitude,
    lensWidth,
    aberration,
    swell,
    blur,
    blurAhead,
    blurBehind,
    lead,
    tail,
    strength,
    rimWidth,
    rimUnevenness,
    rimStrength,
    rimSoftness,
    rimPulse,
    cornerRadius,
    hairlineWidth,
    hairlineOpacity,
    hairlineWhite,
    hairlineLinger,
    hairlineFade,
    orientation,
    particleCount,
    particleSize,
    particleReach,
    particleFlight,
    particleGap,
    particleLife,
    particleSpread,
    palette,
  ]);
}
