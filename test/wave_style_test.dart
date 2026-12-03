import 'package:distortion_wave_transition/distortion_wave_transition.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('duration is anticipation plus the longest tail', () {
    const style = WaveStyle(
      anticipation: 1,
      travel: 2,
      linger: 0.5,
      rimFade: 1,
      hairlineLinger: 0.25,
      hairlineFade: 0.25,
      particleLife: 4,
    );

    // 1 + max(travel * 0.6 = 1.2, linger + rimFade = 1.5,
    //         linger + hairlineLinger + hairlineFade = 1, particleLife = 4)
    expect(style.duration, 5);
  });

  test('copyWith replaces type and palette and keeps the rest', () {
    final styled = WaveStyle.vertical.copyWith(
      type: WaveType.horizontal,
      palette: WavePalette.mono,
      anticipation: 0.2,
    );

    expect(styled.type, WaveType.horizontal);
    expect(styled.palette, WavePalette.mono);
    expect(styled.anticipation, 0.2);
    expect(styled.travel, WaveStyle.vertical.travel);
    expect(styled.cornerRadius, WaveStyle.vertical.cornerRadius);
    expect(styled, isNot(WaveStyle.vertical));
  });

  test('two default styles compare equal', () {
    expect(WaveStyle(), WaveStyle());
    expect(WaveStyle().hashCode, WaveStyle().hashCode);
    expect(WaveStyle.center.palette, WavePalette.green);
    expect(WaveStyle.horizontal.type, WaveType.horizontal);
  });
}
