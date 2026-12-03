/// A colourful distortion wave that carries one Flutter screen into another.
///
/// Put a [DistortionWave] between the screen you are leaving and the screen
/// you are opening. Choose the colours with [WavePalette] and the motion with
/// [WaveStyle], then flip [DistortionWave.isRevealed] or call
/// [DistortionWaveController.reveal].
library;

export 'src/distortion_wave.dart';
export 'src/distortion_wave_controller.dart';
export 'src/wave_style.dart' show WavePalette, WaveStyle, WaveType;
