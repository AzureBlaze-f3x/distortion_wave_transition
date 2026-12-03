import 'dart:ui' as ui;

import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart';

import 'wave_front.dart';
import 'wave_particles.dart';
import 'wave_rim.dart';
import 'wave_style.dart';

/// Everything a painter needs to work out the current frame.
class WaveScene {
  const WaveScene({
    required this.progress,
    required this.source,
    required this.focus,
    required this.style,
  });

  final double progress;
  final Rect source;
  final Offset? focus;
  final WaveStyle style;

  WaveFront frontFor(Size size) => WaveFront(
    progress: progress,
    source: source,
    size: size,
    style: style,
    focus: focus,
  );
}

void _setFloats(ui.FragmentShader shader, List<double> values) {
  for (var i = 0; i < values.length; i++) {
    shader.setFloat(i, values[i]);
  }
}

/// Paints one side of the transition from its snapshot: bent by the swell,
/// progressively blurred, with chromatic aberration.
class WaveSidePainter extends SnapshotPainter {
  WaveSidePainter(this.shader, {required this.revealed});

  final ui.FragmentShader shader;

  /// True for the screen the wave reveals, false for the one it leaves.
  final bool revealed;

  WaveScene? _scene;
  ui.Image? _source, _near, _far;

  static const _nearBlur = 7.0;

  void update(WaveScene scene) {
    _scene = scene;
    notifyListeners();
  }

  /// A blurred copy, made once per snapshot at reduced resolution: blur hides
  /// the missing detail, and it keeps the frame cheap.
  static ui.Image _blurred(ui.Image image, double sigma, double scale) {
    final width = (image.width * scale).ceil();
    final height = (image.height * scale).ceil();
    final recorder = ui.PictureRecorder();
    Canvas(recorder).drawImageRect(
      image,
      Rect.fromLTWH(0, 0, image.width.toDouble(), image.height.toDouble()),
      Rect.fromLTWH(0, 0, width.toDouble(), height.toDouble()),
      Paint()
        ..filterQuality = FilterQuality.medium
        ..imageFilter = ui.ImageFilter.blur(
          sigmaX: sigma * scale,
          sigmaY: sigma * scale,
          tileMode: TileMode.clamp,
        ),
    );
    final picture = recorder.endRecording();
    final result = picture.toImageSync(width, height);
    picture.dispose();
    return result;
  }

  /// Frees the blurred copies once the wave is at rest.
  void release() {
    _near?.dispose();
    _far?.dispose();
    _source = _near = _far = null;
  }

  @override
  void paintSnapshot(
    PaintingContext context,
    Offset offset,
    Size size,
    ui.Image image,
    Size sourceSize,
    double pixelRatio,
  ) {
    final scene = _scene;
    if (scene == null) return;
    final front = scene.frontFor(size);
    final style = scene.style;

    if (revealed ? !front.launched : front.hasCleared) return;

    final canvas = context.canvas;
    final acting = front.energy > 0;
    if (!acting && (revealed || front.gravity <= 0)) {
      canvas.drawImageRect(
        image,
        Rect.fromLTWH(0, 0, image.width.toDouble(), image.height.toDouble()),
        offset & size,
        Paint()..filterQuality = FilterQuality.medium,
      );
      return;
    }

    if (!identical(image, _source)) {
      release();
      _source = image;
      _near = _blurred(image, _nearBlur * pixelRatio, 0.5);
      _far = _blurred(image, style.blur * pixelRatio, 0.25);
    }

    _setFloats(shader, [
      ...front.uniforms,
      style.amplitude,
      style.lensWidth,
      style.aberration,
      revealed ? -1 : 1,
      style.blur,
      style.blurAhead,
      style.blurBehind,
      _nearBlur,
    ]);
    shader
      ..setImageSampler(0, image, filterQuality: FilterQuality.low)
      ..setImageSampler(1, _near!, filterQuality: FilterQuality.low)
      ..setImageSampler(2, _far!, filterQuality: FilterQuality.low);

    canvas
      ..save()
      ..translate(offset.dx, offset.dy)
      ..drawRect(Offset.zero & size, Paint()..shader = shader)
      ..restore();
  }

  @override
  void paint(
    PaintingContext context,
    Offset offset,
    Size size,
    PaintingContextCallback painter,
  ) => painter(context, offset);

  @override
  bool shouldRepaint(covariant SnapshotPainter oldPainter) =>
      oldPainter != this;

  @override
  void dispose() {
    release();
    super.dispose();
  }
}

/// The colour on the front and on the screen's edges, with the sparks on top.
class WaveOverlayPainter extends CustomPainter {
  WaveOverlayPainter(this.shader, this.scene, this.palette);

  final ui.FragmentShader shader;
  final WaveScene scene;

  /// `style.palette.toUniforms()`, converted once.
  final List<double> palette;

  @override
  void paint(Canvas canvas, Size size) {
    final front = scene.frontFor(size);
    final style = scene.style;
    _setFloats(shader, [
      ...front.uniforms,
      style.lead,
      style.tail,
      style.strength,
      style.rimWidth,
      style.rimSoftness,
      style.cornerRadius,
      style.rimUnevenness,
      style.rimPulse,
      style.hairlineWidth,
      style.hairlineOpacity,
      style.hairlineWhite,
      style.palette.colors.length.toDouble(),
      ...palette,
      ...waveRimLumps(
        time: front.time,
        size: size,
        cornerRadius: style.cornerRadius,
        pulse: style.rimPulse,
      ),
    ]);
    canvas.drawRect(Offset.zero & size, Paint()..shader = shader);
    paintWaveParticles(canvas, front, scene.source, style);
  }

  @override
  bool shouldRepaint(WaveOverlayPainter oldDelegate) =>
      oldDelegate.scene.progress != scene.progress ||
      oldDelegate.scene.source != scene.source;
}
