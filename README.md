# distortion_wave_transition

A colourful distortion wave that carries one Flutter screen into the next.
You pick the colours and the direction, and you hand it the two screens.

Replace this block with a short GIF of the example app before you publish.
Record it from `example/` and commit it as `example/demo.gif`, then swap
the block for:

```markdown
![Distortion wave transition](https://raw.githubusercontent.com/AzureBlaze-f3x/distortion_wave_transition/main/example/demo.gif)
```

Upload steps for maintainers live in `PUBLISHING_GUIDE.md` in the source
repository. That file is not part of the package installed from pub.dev.

## Features

- A shader wave between any two widgets, driven by a `bool` or a controller.
- Your own colours (1 to 7), or the built-in presets.
- Three directions: up from a button, across from the side, or out as a ring.
- Aims itself at a widget you already have, via a `GlobalKey`.
- Falls back to a short crossfade when shaders are unavailable, and when the
  user has asked for Reduce Motion.

## Install

Flutter 3.47 or newer.

```yaml
dependencies:
  distortion_wave_transition: ^0.1.0
```

## Quick start

1. Load the shaders before the first frame, so the first wave is not a
   crossfade.

```dart
Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await DistortionWave.precache();
  runApp(const MyApp());
}
```

2. Put the screen you are leaving in `from` and the screen you are opening
   in `to`. Both need an opaque background.

3. Flip `isRevealed`.

```dart
DistortionWave(
  isRevealed: _opened,
  sourceKey: _buttonKey,
  style: WaveStyle.vertical,
  from: const CheckoutScreen(),
  to: const SuccessScreen(),
)
```

`sourceKey` is the button (or avatar, or tab) the wave should open from.
Give that widget the key. The rect is in the wave's own coordinates, and the
widget can sit above the wave so it stays sharp while the screens bend.

You can pass a `source` rect yourself instead. Leave both null and the wave
picks a default for the style: bottom centre, left edge, or the middle.

## Colours

`copyWith` keeps the motion and swaps the palette.

```dart
style: WaveStyle.vertical.copyWith(
  palette: WavePalette.fromColors([
    Colors.purple,
    Colors.pink,
    Colors.orange,
  ]),
)
```

`fromColors` takes 1 to 7 colours. The fringe ahead of the front defaults to
the first colour, and the fringe behind it to the last. Override either:

```dart
WavePalette.fromColors(
  const [Color(0xFF7C5CFF), Color(0xFFFF4D8D)],
  ahead: const Color(0xFFFFC857),
  behind: const Color(0xFF3A1260),
)
```

Built-in palettes: `WavePalette.colorful`, `WavePalette.green`,
`WavePalette.sunset`, `WavePalette.ocean` and `WavePalette.mono`.

## Controller

Use a controller when the tap that starts the wave does not already rebuild
the tree. Dispose it with the `State` that created it.

```dart
final _wave = DistortionWaveController();
final _buttonKey = GlobalKey();

// in build:
DistortionWave(
  controller: _wave,
  sourceKey: _buttonKey,
  style: WaveStyle.vertical.copyWith(
    palette: WavePalette.fromColors([
      Colors.purple,
      Colors.pink,
      Colors.orange,
    ]),
  ),
  from: const CheckoutScreen(),
  to: const SuccessScreen(),
)

// from the button:
void _onPay(TapUpDetails details) {
  final box = context.findRenderObject()! as RenderBox;
  _wave.toggle(focus: box.globalToLocal(details.globalPosition));
}
```

`focus` is where the finger landed, in the wave's coordinates. The front
leans toward it. Leave it null and the wave stays straight.

`reveal()` opens, `reverse()` closes, `toggle()` does whichever is next.
`isRevealed` and `isAnimating` tell you where it is. `onFinish` runs when a
run completes, and not when a run is interrupted by turning back.

Pass `isRevealed` or `controller`. Not both.

## Direction

| Style | Opens from |
| --- | --- |
| `WaveStyle.vertical` | A button along the bottom, travelling up. |
| `WaveStyle.horizontal` | A tall source on the left, travelling across. |
| `WaveStyle.center` | An avatar or icon, travelling out as a ring. |

```dart
WaveStyle.center.copyWith(palette: WavePalette.ocean)
```

## WaveStyle options

Every field below is in logical pixels or seconds. Change any of them with
`copyWith`. The presets are a good place to start; most apps only change
`palette`, `cornerRadius` and maybe `travel`.

| Field | What it does |
| --- | --- |
| `type` | `vertical`, `horizontal` or `center`. |
| `palette` | Colours. See above. |
| `anticipation` | Seconds content pulls toward the source before launch. |
| `travel` | Seconds for the front to cross and settle. |
| `easing` | How the front covers that distance. |
| `returnSpeed` | How much faster the wave closes than it opened. |
| `launchGap` | How far outside the source the front starts. |
| `linger` | Seconds after launch before the edge colour starts to wipe. |
| `rimFade` | Seconds that wipe takes. |
| `rimEasing` | How the edge colour wipes away. |
| `pull` | Strength of the pull toward the source. |
| `inhale` | How far the front draws in before launch. |
| `gatherGlow` | Glow at the source before launch. |
| `gatherDots` | Sparks hopping toward the source before launch. |
| `amplitude` | How far the swell lifts content. |
| `lensWidth` | Width of the lens that bends content. |
| `aberration` | Red and blue separation on the bent content. |
| `swell` | How far the front swells. |
| `blur` | Blur radius on the front. |
| `blurAhead`, `blurBehind` | How far that blur reaches. |
| `lead`, `tail` | How far the colour feathers either side of the front. |
| `strength` | Strength of the colour on the front, 0 to 1. |
| `rimWidth` | Width of the colour on the screen edges. |
| `rimUnevenness` | 0 is a flat band. |
| `rimStrength` | Strength of the edge colour, 0 to 1. |
| `rimSoftness` | How softly the edge colour fades inward. |
| `rimPulse` | How much the edge colour breathes. |
| `cornerRadius` | Your screen's corner radius. The edge colour follows it. |
| `hairlineWidth` | Width of the bright line on the edges. |
| `hairlineOpacity` | Opacity of that line, 0 to 1. |
| `hairlineWhite` | 0 is the palette colour, 1 is white. |
| `hairlineLinger`, `hairlineFade` | When the hairline wipes, and how long it takes. |
| `orientation` | How far the wave leans toward `focus`, 0 to 1. |
| `particleCount`, `particleSize` | Sparks that ride the front. |
| `particleReach`, `particleFlight`, `particleGap` | How those sparks approach before launch. |
| `particleLife` | How long sparks live after launch. |
| `particleSpread` | How widely they spread, 0 to 1. |

`duration` is the full length of one direction, in seconds. It is derived
from the fields above.

`scrub` on the widget holds the wave at a progress from 0 to 1. It is there
for screenshots and for debugging a single frame.

## Limits

- While the wave runs, both screens are drawn from a snapshot. Animations
  inside them pause, and platform views (maps, web views, camera, video) do
  not appear.
- Both screens need an opaque background. Anything transparent shows whatever
  is behind the snapshot.
- A palette holds at most seven colours.
- The wave wants a bounded size, such as a scaffold body or an `Expanded`.
- Reduce Motion plays a 300ms crossfade instead of the wave.
- If the shaders fail to load, the widget stays on that crossfade rather than
  failing the frame. `precache` still throws, so you can catch it in `main`.

## Example

The `example/` app is two placeholder screens, a colour picker, a direction
switch, and a drive switch between the `bool` and the controller. From this
directory:

```bash
cd example
flutter run
```

## Credits

The wave and its shaders are a Flutter port of
[DistortionWavesKit](https://github.com/Jakubantalik/Libraries.dev)
by Jakub Antalik (commit `4eb9191`), used under the MIT license. See
[LICENSE](LICENSE).
