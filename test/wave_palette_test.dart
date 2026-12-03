import 'package:distortion_wave_transition/distortion_wave_transition.dart';
import 'package:flutter/painting.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  const presets = <WavePalette>[
    WavePalette.colorful,
    WavePalette.green,
    WavePalette.sunset,
    WavePalette.ocean,
    WavePalette.mono,
  ];

  test('presets fit the shader and produce 27 uniforms', () {
    for (final palette in presets) {
      expect(palette.colors, isNotEmpty);
      expect(palette.colors.length, lessThanOrEqualTo(7));
      expect(palette.toUniforms(), hasLength(27));
    }
  });

  test('fewer than seven colours repeat the last one', () {
    const red = Color(0xFFFF0000);
    final short = WavePalette.fromColors(const [red]);
    final padded = WavePalette(
      colors: List<Color>.filled(7, red),
      ahead: red,
      behind: red,
    );

    expect(short.toUniforms(), padded.toUniforms());
    expect(short.ahead, red);
    expect(short.behind, red);
  });

  test('fromColors defaults the fringes and accepts overrides', () {
    const first = Color(0xFF111111);
    const last = Color(0xFF222222);
    const lead = Color(0xFFFF0000);
    const trail = Color(0xFF00FF00);

    final defaults = WavePalette.fromColors(const [first, last]);
    expect(defaults.ahead, first);
    expect(defaults.behind, last);

    final custom = WavePalette.fromColors(
      const [first, last],
      ahead: lead,
      behind: trail,
    );
    expect(custom.ahead, lead);
    expect(custom.behind, trail);
    expect(custom.toUniforms(), hasLength(27));
  });

  test('fromColors rejects an empty list and more than seven colours', () {
    expect(() => WavePalette.fromColors(const []), throwsAssertionError);
    expect(
      () => WavePalette.fromColors(
        List<Color>.filled(8, const Color(0xFF000000)),
      ),
      throwsAssertionError,
    );
  });

  test('equal colour lists are equal palettes', () {
    final a = WavePalette.fromColors(const [
      Color(0xFF112233),
      Color(0xFF445566),
    ]);
    final b = WavePalette.fromColors(const [
      Color(0xFF112233),
      Color(0xFF445566),
    ]);
    final c = WavePalette.fromColors(const [Color(0xFF112244)]);

    expect(a, b);
    expect(a.hashCode, b.hashCode);
    expect(a, isNot(c));
  });
}
