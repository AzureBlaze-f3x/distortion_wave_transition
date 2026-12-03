import 'dart:ui' show Offset, Rect;

import 'package:flutter/foundation.dart';

/// Drives a `DistortionWave` from code.
///
/// Pass it to `DistortionWave.controller`, then call [reveal], [reverse] or
/// [toggle]. The widget listens and runs the wave. Dispose the controller
/// when you are finished with it.
///
/// Use this or `DistortionWave.isRevealed`, not both.
class DistortionWaveController extends ChangeNotifier {
  /// Starts at rest on the first screen, unless [isRevealed] is true.
  DistortionWaveController({bool isRevealed = false}) : _revealed = isRevealed;

  bool _revealed;
  bool _animating = false;

  /// The rect the next run opens from, in the wave's coordinate space.
  ///
  /// Set by [reveal] and [toggle]. Null lets the widget use its own `source`,
  /// `sourceKey`, or the default for the style.
  Rect? source;

  /// Where the source was touched, in the wave's coordinate space.
  ///
  /// The wave leans toward it. Null keeps the wave straight.
  Offset? focus;

  /// True once the wave has opened onto the second screen.
  bool get isRevealed => _revealed;

  /// True while a reveal or a reverse is running.
  bool get isAnimating => _animating;

  /// Opens the wave onto the second screen.
  ///
  /// [source] and [focus] apply to this run and are remembered for the next
  /// one. Does nothing if the wave is already open.
  void reveal({Rect? source, Offset? focus}) {
    this.source = source;
    this.focus = focus;
    if (_revealed) return;
    _revealed = true;
    notifyListeners();
  }

  /// Collapses the wave back to the first screen.
  ///
  /// Does nothing if the wave is already closed.
  void reverse() {
    if (!_revealed) return;
    _revealed = false;
    notifyListeners();
  }

  /// Reveals if the wave is closed, and reverses it if it is open.
  void toggle({Rect? source, Offset? focus}) {
    if (_revealed) {
      reverse();
    } else {
      reveal(source: source, focus: focus);
    }
  }

  /// Called by `DistortionWave` to keep [isAnimating] up to date.
  ///
  /// You do not need to call this.
  void setAnimating(bool value) {
    if (_animating == value) return;
    _animating = value;
    notifyListeners();
  }
}
