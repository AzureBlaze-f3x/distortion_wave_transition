import 'dart:async' show unawaited;
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/widgets.dart';

import 'distortion_wave_controller.dart';
import 'wave_painters.dart';
import 'wave_style.dart';

const _shaderLens =
    'packages/distortion_wave_transition/shaders/wave_lens.frag';
const _shaderBand =
    'packages/distortion_wave_transition/shaders/wave_band.frag';

/// A colourful distortion wave that opens from a source rect and carries one
/// screen into another.
///
/// Give it the screen you are leaving ([from]) and the screen the wave
/// reveals ([to]). Flip [isRevealed], or pass a [controller] and call
/// `DistortionWaveController.reveal`. Provide exactly one of those.
///
/// [source], [sourceKey] and [focus] are in this widget's own coordinate
/// space. Leave [source] null and the wave starts from [sourceKey], or from a
/// default that matches [WaveStyle.type]: the bottom centre, the left edge,
/// or the middle.
///
/// Both screens need an opaque background. While the wave runs, each is drawn
/// from a snapshot, so animations inside them stand still and platform views
/// (maps, web views, camera) are not supported. With Reduce Motion, or before
/// the shaders have loaded, the wave falls back to a crossfade.
///
/// The widget expands to the biggest size its parent allows, which is what
/// you want in a [Stack] or as a scaffold body.
class DistortionWave extends StatefulWidget {
  /// Creates a wave between [from] and [to].
  ///
  /// Pass [isRevealed] or [controller], not both.
  const DistortionWave({
    super.key,
    this.isRevealed,
    this.controller,
    this.source,
    this.sourceKey,
    this.focus,
    this.style = WaveStyle.vertical,
    this.scrub,
    this.onFinish,
    this.onStatusChanged,
    required this.from,
    required this.to,
  }) : assert(
         (controller == null) != (isRevealed == null),
         'Provide exactly one of isRevealed or controller.',
       );

  /// When true, the wave is open on [to]. When false, it is closed on [from].
  ///
  /// Ignored when [controller] is set. Changing it runs the wave.
  final bool? isRevealed;

  /// Drives the wave from code. See `DistortionWaveController`.
  final DistortionWaveController? controller;

  /// Where the wave opens from, in this widget's coordinate space.
  ///
  /// Overrides [sourceKey] and the default. A controller's `source`, when
  /// set, overrides this.
  final Rect? source;

  /// A widget to measure and open the wave from, such as the button that was
  /// tapped. Ignored when [source] is not null.
  final GlobalKey? sourceKey;

  /// Where the source was touched. The wave leans toward it.
  ///
  /// A controller's `focus`, when set, overrides this.
  final Offset? focus;

  /// How the wave looks and moves, including its colours.
  final WaveStyle style;

  /// Holds the wave at this progress (0–1), for debugging and screenshots.
  ///
  /// While this is set, the controller and [isRevealed] do not move the wave.
  final double? scrub;

  /// Called when a run completes. Not called if it was interrupted.
  final VoidCallback? onFinish;

  /// Called when the run's [AnimationStatus] changes.
  final ValueChanged<AnimationStatus>? onStatusChanged;

  /// The screen the wave leaves.
  final Widget from;

  /// The screen the wave reveals.
  final Widget to;

  /// Loads the shaders.
  ///
  /// Optional: call it in `main` so the very first wave can't arrive before
  /// they are ready. If loading fails, the wave stays a crossfade.
  static Future<void> precache() => _Programs.load();

  @override
  State<DistortionWave> createState() => _DistortionWaveState();
}

class _Programs {
  static ui.FragmentProgram? lens, band;
  static Future<void>? _loading;

  static Future<void> load() => _loading ??= () async {
    final programs = await Future.wait([
      ui.FragmentProgram.fromAsset(_shaderLens),
      ui.FragmentProgram.fromAsset(_shaderBand),
    ]);
    lens = programs[0];
    band = programs[1];
  }();
}

class _DistortionWaveState extends State<DistortionWave>
    with SingleTickerProviderStateMixin {
  late final AnimationController _animation = AnimationController(
    vsync: this,
    value: _isRevealed ? 1 : 0,
    // Reduce Motion is handled here, as a crossfade.
    animationBehavior: AnimationBehavior.preserve,
  );

  // Off until a wave runs, so the screens paint live at rest.
  final _contentSnapshot = SnapshotController();
  final _revealedSnapshot = SnapshotController();

  WaveSidePainter? _contentPainter, _revealedPainter;
  ui.FragmentShader? _bandShader;
  late List<double> _palette = widget.style.palette.toUniforms();

  Rect? _activeSource;
  Offset? _activeFocus;
  bool _seenRevealed = false;

  bool get _isRevealed => widget.controller?.isRevealed ?? widget.isRevealed!;

  Offset? get _resolvedFocus {
    final controlled = widget.controller;
    if (controlled != null) return controlled.focus ?? widget.focus;
    return widget.focus;
  }

  @override
  void initState() {
    super.initState();
    // Captured now, not lazily. The first listener call can be a reveal, and
    // a lazy read would already see the new value and skip the run.
    _seenRevealed = _isRevealed;
    widget.controller?.addListener(_handleController);
    _animation.addStatusListener(_handleStatus);
    if (_Programs.lens != null) {
      _createShaders();
    } else {
      unawaited(_loadShaders());
    }
  }

  Future<void> _loadShaders() async {
    try {
      await _Programs.load();
      if (mounted) setState(_createShaders);
    } catch (error) {
      debugPrint('DistortionWave shaders failed to load: $error');
    }
  }

  void _createShaders() {
    if (_bandShader != null) return;
    final lens = _Programs.lens;
    final band = _Programs.band;
    if (lens == null || band == null) return;
    _contentPainter = WaveSidePainter(lens.fragmentShader(), revealed: false);
    _revealedPainter = WaveSidePainter(lens.fragmentShader(), revealed: true);
    _bandShader = band.fragmentShader();
  }

  void _handleStatus(AnimationStatus status) {
    widget.onStatusChanged?.call(status);
    widget.controller?.setAnimating(
      status == AnimationStatus.forward || status == AnimationStatus.reverse,
    );
  }

  void _handleController() {
    if (_isRevealed == _seenRevealed) return;
    _seenRevealed = _isRevealed;
    _run();
  }

  @override
  void didUpdateWidget(DistortionWave old) {
    super.didUpdateWidget(old);
    if (old.style.palette != widget.style.palette) {
      _palette = widget.style.palette.toUniforms();
    }
    if (old.controller != widget.controller) {
      old.controller?.removeListener(_handleController);
      widget.controller?.addListener(_handleController);
      _seenRevealed = _isRevealed;
    }
    final wasRevealed = old.controller?.isRevealed ?? old.isRevealed ?? false;
    if (wasRevealed != _isRevealed) {
      _seenRevealed = _isRevealed;
      _run();
    }
  }

  Future<void> _run() async {
    final forward = _isRevealed;
    // The lean and the source are taken only from rest: changing them
    // mid-wave would jump.
    if (!_animation.isAnimating &&
        (_animation.value == 0 || _animation.value == 1)) {
      _activeFocus = _resolvedFocus;
      // Resolved in build. context.size throws when a parent starts the run
      // from didUpdateWidget, which is still inside the build phase.
      _activeSource = null;
    }

    final reduce = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    final seconds = widget.style.duration;
    final Duration duration;
    final Curve curve;
    if (reduce) {
      duration = const Duration(milliseconds: 300);
      curve = Curves.linear;
    } else if (forward) {
      duration = _seconds(seconds * (1 - _animation.value));
      curve = Curves.linear; // the style's easing is inside WaveFront
    } else {
      duration = _seconds(seconds / widget.style.returnSpeed);
      curve = widget.style.easing;
    }

    try {
      await _animation
          .animateTo(forward ? 1 : 0, duration: duration, curve: curve)
          .orCancel;
      if (mounted) widget.onFinish?.call();
    } on TickerCanceled {
      // Turned back or disposed.
    }
  }

  static Duration _seconds(double s) =>
      Duration(microseconds: (s * Duration.microsecondsPerSecond).round());

  /// Null when the only option left is the default and [size] is not laid out.
  Rect? _resolveSource(Size size) {
    final controlled = widget.controller?.source;
    if (controlled != null) return controlled;
    if (widget.source != null) return widget.source!;
    final keyed = _rectFromKey();
    if (keyed != null) return keyed;
    if (size.isEmpty || !size.isFinite) return null;
    return _defaultSource(size, widget.style.type);
  }

  Rect? _rectFromKey() {
    final targetContext = widget.sourceKey?.currentContext;
    if (targetContext == null) return null;
    final target = targetContext.findRenderObject();
    final stage = context.findRenderObject();
    if (target is! RenderBox ||
        stage is! RenderBox ||
        !target.hasSize ||
        !target.attached ||
        !stage.attached) {
      return null;
    }
    // globalToLocal works for a descendant or a sibling, so the source can be
    // a button sitting above the wave rather than inside one of the screens.
    try {
      final local = stage.globalToLocal(target.localToGlobal(Offset.zero));
      return local & target.size;
    } on FlutterError {
      return null;
    }
  }

  static Rect _defaultSource(Size size, WaveType type) {
    switch (type) {
      case WaveType.vertical:
        return Rect.fromCenter(
          center: Offset(size.width / 2, math.max(size.height - 48, 0)),
          width: math.min(220, size.width),
          height: 56,
        );
      case WaveType.horizontal:
        return Rect.fromLTWH(0, size.height * 0.2, 56, size.height * 0.6);
      case WaveType.center:
        return Rect.fromCenter(
          center: Offset(size.width / 2, size.height / 2),
          width: 72,
          height: 72,
        );
    }
  }

  @override
  void dispose() {
    widget.controller?.removeListener(_handleController);
    _animation
      ..removeStatusListener(_handleStatus)
      ..dispose();
    _contentSnapshot.dispose();
    _revealedSnapshot.dispose();
    _contentPainter?.shader.dispose();
    _revealedPainter?.shader.dispose();
    _contentPainter?.dispose();
    _revealedPainter?.dispose();
    _bandShader?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final reduce = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    return LayoutBuilder(
      builder: (context, constraints) {
        return AnimatedBuilder(
          animation: _animation,
          builder: (context, _) {
            final progress = widget.scrub ?? _animation.value;
            final atRest =
                !_animation.isAnimating && (progress == 0 || progress == 1);
            final resolved = _resolveSource(constraints.biggest);
            if (resolved != null && (atRest || _activeSource == null)) {
              _activeSource = resolved;
              if (atRest) _activeFocus = _resolvedFocus;
            }
            final source = _activeSource ?? resolved ?? Rect.zero;
            // Without shaders, or with Reduce Motion, the wave is a crossfade.
            final plain = reduce || _bandShader == null;
            final live = !plain && progress > 0 && progress < 1;
            final scene = WaveScene(
              progress: progress,
              source: source,
              focus: widget.scrub == null ? _activeFocus : widget.focus,
              style: widget.style,
            );

            _contentSnapshot.allowSnapshotting = live;
            _revealedSnapshot.allowSnapshotting = live;
            if (live) {
              _contentPainter!.update(scene);
              _revealedPainter!.update(scene);
            } else {
              _contentPainter?.release();
              _revealedPainter?.release();
            }

            Widget side({
              required Widget child,
              required SnapshotController controller,
              required WaveSidePainter? painter,
              required bool visible,
              required bool interactive,
              required double opacity,
            }) {
              return IgnorePointer(
                ignoring: !interactive,
                child: ExcludeSemantics(
                  excluding: !interactive,
                  child: Visibility(
                    visible: visible,
                    maintainState: true,
                    maintainAnimation: true,
                    maintainSize: true,
                    child: Opacity(
                      opacity: opacity,
                      child: SnapshotWidget(
                        controller: controller,
                        mode: SnapshotMode.permissive,
                        autoresize: true,
                        painter: painter ?? _passThrough,
                        child: child,
                      ),
                    ),
                  ),
                ),
              );
            }

            return Stack(
              fit: StackFit.expand,
              children: [
                // Underneath: the screen being revealed.
                side(
                  child: widget.to,
                  controller: _revealedSnapshot,
                  painter: _revealedPainter,
                  visible: progress > 0,
                  interactive: progress >= 1,
                  opacity: 1,
                ),
                // On top: the screen the wave leaves, gone once it has crossed.
                side(
                  child: widget.from,
                  controller: _contentSnapshot,
                  painter: _contentPainter,
                  visible: progress < 1,
                  interactive: progress <= 0,
                  opacity: plain ? 1 - progress : 1,
                ),
                if (live)
                  IgnorePointer(
                    child: CustomPaint(
                      painter: WaveOverlayPainter(
                        _bandShader!,
                        scene,
                        _palette,
                      ),
                    ),
                  ),
              ],
            );
          },
        );
      },
    );
  }

  static final _passThrough = _PassThroughPainter();
}

/// Stands in until the shaders have loaded.
class _PassThroughPainter extends SnapshotPainter {
  @override
  void paint(context, Offset offset, Size size, painter) =>
      painter(context, offset);

  @override
  void paintSnapshot(context, offset, size, image, sourceSize, pixelRatio) {}

  @override
  bool shouldRepaint(covariant SnapshotPainter oldPainter) => false;
}
