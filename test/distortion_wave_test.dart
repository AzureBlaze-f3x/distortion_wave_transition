import 'package:distortion_wave_transition/distortion_wave_transition.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

/// Short enough that pumpAndSettle finishes quickly. Shaders are not what
/// these tests exercise: without them the wave is a crossfade, and the
/// screens still swap.
const _fast = WaveStyle(
  anticipation: 0.05,
  travel: 0.1,
  linger: 0,
  rimFade: 0.05,
  hairlineLinger: 0,
  hairlineFade: 0.05,
  particleLife: 0.05,
  particleCount: 0,
);

void main() {
  test('requires exactly one of isRevealed or controller', () {
    expect(
      () => DistortionWave(
        from: const SizedBox.shrink(),
        to: const SizedBox.shrink(),
      ),
      throwsAssertionError,
    );

    final controller = DistortionWaveController();
    expect(
      () => DistortionWave(
        isRevealed: false,
        controller: controller,
        from: const SizedBox.shrink(),
        to: const SizedBox.shrink(),
      ),
      throwsAssertionError,
    );
    controller.dispose();
  });

  testWidgets('controller reveal and reverse swap the interactive screen', (
    tester,
  ) async {
    final controller = DistortionWaveController();
    var finished = 0;
    var fromTaps = 0;
    var toTaps = 0;

    await tester.pumpWidget(
      _host(
        DistortionWave(
          controller: controller,
          style: _fast,
          onFinish: () => finished++,
          from: _screen('FROM', const Color(0xFF111111), () => fromTaps++),
          to: _screen('TO', const Color(0xFF222222), () => toTaps++),
        ),
      ),
    );

    try {
      expect(find.text('FROM').hitTestable(), findsOneWidget);
      expect(find.text('TO').hitTestable(), findsNothing);
      expect(controller.isAnimating, isFalse);

      await tester.tap(find.text('FROM'));
      expect(fromTaps, 1);

      controller.reveal();
      await tester.pump();
      expect(controller.isAnimating, isTrue);
      await tester.pumpAndSettle();

      expect(finished, 1);
      expect(controller.isRevealed, isTrue);
      expect(controller.isAnimating, isFalse);
      expect(find.text('TO').hitTestable(), findsOneWidget);
      expect(find.text('FROM').hitTestable(), findsNothing);

      await tester.tap(find.text('TO'));
      expect(toTaps, 1);

      controller.reverse();
      await tester.pumpAndSettle();

      expect(finished, 2);
      expect(controller.isRevealed, isFalse);
      expect(find.text('FROM').hitTestable(), findsOneWidget);
      expect(find.text('TO').hitTestable(), findsNothing);
    } finally {
      await tester.pumpWidget(const SizedBox.shrink());
      controller.dispose();
    }
  });

  testWidgets('isRevealed drives the transition', (tester) async {
    var revealed = false;
    var finished = 0;

    Future<void> pump() {
      return tester.pumpWidget(
        _host(
          DistortionWave(
            isRevealed: revealed,
            style: _fast,
            onFinish: () => finished++,
            from: _screen('FROM', const Color(0xFF111111), () {}),
            to: _screen('TO', const Color(0xFF222222), () {}),
          ),
        ),
      );
    }

    await pump();
    expect(find.text('TO').hitTestable(), findsNothing);

    revealed = true;
    await pump();
    await tester.pumpAndSettle();

    expect(finished, 1);
    expect(find.text('TO').hitTestable(), findsOneWidget);
    expect(find.text('FROM').hitTestable(), findsNothing);
  });

  testWidgets('a missing source and a sourceKey both complete', (tester) async {
    final controller = DistortionWaveController();
    final buttonKey = GlobalKey();
    DistortionWaveController? fallback;

    await tester.pumpWidget(
      _host(
        Stack(
          fit: StackFit.expand,
          children: [
            DistortionWave(
              controller: controller,
              sourceKey: buttonKey,
              style: _fast,
              from: const SizedBox.expand(
                child: ColoredBox(color: Color(0xFF111111)),
              ),
              to: _screen('TO', const Color(0xFF222222), () {}),
            ),
            Positioned(
              left: 12,
              bottom: 12,
              child: SizedBox(key: buttonKey, width: 48, height: 48),
            ),
          ],
        ),
      ),
    );

    try {
      controller.reveal();
      await tester.pumpAndSettle();
      expect(find.text('TO').hitTestable(), findsOneWidget);

      fallback = DistortionWaveController();
      await tester.pumpWidget(
        _host(
          DistortionWave(
            controller: fallback,
            style: _fast,
            from: const SizedBox.expand(
              child: ColoredBox(color: Color(0xFF111111)),
            ),
            to: _screen('NEXT', const Color(0xFF333333), () {}),
          ),
        ),
      );

      fallback.reveal();
      await tester.pumpAndSettle();
      expect(fallback.isAnimating, isFalse);
      expect(find.text('NEXT').hitTestable(), findsOneWidget);
    } finally {
      await tester.pumpWidget(const SizedBox.shrink());
      controller.dispose();
      fallback?.dispose();
    }
  });
}

Widget _host(Widget child) {
  return MaterialApp(home: Scaffold(body: child));
}

Widget _screen(String label, Color color, VoidCallback onTap) {
  return SizedBox.expand(
    child: GestureDetector(
      onTap: onTap,
      child: ColoredBox(
        color: color,
        child: Center(child: Text(label)),
      ),
    ),
  );
}
