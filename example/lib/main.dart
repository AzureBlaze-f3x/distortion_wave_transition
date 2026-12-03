import 'package:distortion_wave_transition/distortion_wave_transition.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await DistortionWave.precache();
  runApp(const DistortionWaveDemo());
}

class DistortionWaveDemo extends StatelessWidget {
  const DistortionWaveDemo({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'Distortion wave',
      theme: ThemeData(
        brightness: Brightness.dark,
        scaffoldBackgroundColor: const Color(0xFF121214),
        colorScheme: const ColorScheme.dark(
          primary: Color(0xFF7C5CFF),
          surface: Color(0xFF121214),
        ),
      ),
      home: const DemoPage(),
    );
  }
}

/// Which way the demo wave travels.
enum _Direction { up, across, ring }

class _PaletteChoice {
  const _PaletteChoice(this.label, this.palette);

  final String label;
  final WavePalette palette;
}

final _customPalette = WavePalette.fromColors(const [
  Color(0xFF7C5CFF),
  Color(0xFFFF4D8D),
  Color(0xFFFFC857),
]);

final _palettes = [
  const _PaletteChoice('Colorful', WavePalette.colorful),
  const _PaletteChoice('Green', WavePalette.green),
  const _PaletteChoice('Sunset', WavePalette.sunset),
  const _PaletteChoice('Ocean', WavePalette.ocean),
  const _PaletteChoice('Mono', WavePalette.mono),
  _PaletteChoice('Custom', _customPalette),
];

class DemoPage extends StatefulWidget {
  const DemoPage({super.key});

  @override
  State<DemoPage> createState() => _DemoPageState();
}

class _DemoPageState extends State<DemoPage> {
  final _stageKey = GlobalKey();
  final _buttonKey = GlobalKey();
  final _controller = DistortionWaveController();

  var _useController = true;
  var _revealed = false;
  var _direction = _Direction.up;
  var _palette = WavePalette.colorful;
  Offset? _focus;

  bool get _opened => _useController ? _controller.isRevealed : _revealed;

  WaveStyle get _style {
    final base = switch (_direction) {
      _Direction.up => WaveStyle.vertical,
      _Direction.across => WaveStyle.horizontal,
      _Direction.ring => WaveStyle.center,
    };
    return base.copyWith(palette: _palette);
  }

  @override
  void initState() {
    super.initState();
    _controller.addListener(_onController);
  }

  void _onController() {
    if (mounted) setState(() {});
  }

  @override
  void dispose() {
    _controller
      ..removeListener(_onController)
      ..dispose();
    super.dispose();
  }

  void _setControllerDrive(bool useController) {
    if (useController == _useController) return;
    if (useController) {
      if (_controller.isRevealed != _revealed) {
        if (_revealed) {
          _controller.reveal(focus: _focus);
        } else {
          _controller.reverse();
        }
      }
    } else {
      _revealed = _controller.isRevealed;
      _focus = _controller.focus ?? _focus;
    }
    setState(() => _useController = useController);
  }

  void _trigger(Offset globalPosition) {
    final stage = _stageKey.currentContext?.findRenderObject() as RenderBox?;
    final focus = stage?.globalToLocal(globalPosition);
    HapticFeedback.lightImpact();
    if (_useController) {
      _controller.toggle(focus: focus);
    } else {
      setState(() {
        _revealed = !_revealed;
        _focus = focus;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final padding = MediaQuery.paddingOf(context);
    return Scaffold(
      body: Stack(
        key: _stageKey,
        fit: StackFit.expand,
        children: [
          DistortionWave(
            // Exactly one of these is non-null. The switch above flips which.
            controller: _useController ? _controller : null,
            isRevealed: _useController ? null : _revealed,
            focus: _useController ? null : _focus,
            sourceKey: _buttonKey,
            style: _style,
            from: const _CheckoutScreen(),
            to: const _SuccessScreen(),
          ),
          Positioned(
            left: 16,
            right: 16,
            top: padding.top + 8,
            child: _Controls(
              useController: _useController,
              direction: _direction,
              palette: _palette,
              onDrive: _setControllerDrive,
              onDirection: (direction) =>
                  setState(() => _direction = direction),
              onPalette: (palette) => setState(() => _palette = palette),
            ),
          ),
          Positioned(
            left: 20,
            right: 20,
            bottom: padding.bottom + 12,
            child: Semantics(
              button: true,
              label: _opened ? 'Done' : 'Pay',
              child: GestureDetector(
                key: _buttonKey,
                onTapUp: (details) => _trigger(details.globalPosition),
                child: DecoratedBox(
                  decoration: ShapeDecoration(
                    color: _opened ? const Color(0xFF1E3A2F) : Colors.white,
                    shape: const StadiumBorder(),
                  ),
                  child: SizedBox(
                    height: 56,
                    child: Center(
                      child: Text(
                        _opened ? 'Done' : r'Pay $48.00',
                        style: TextStyle(
                          color: _opened
                              ? Colors.white
                              : const Color(0xFF16161A),
                          fontSize: 17,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _Controls extends StatelessWidget {
  const _Controls({
    required this.useController,
    required this.direction,
    required this.palette,
    required this.onDrive,
    required this.onDirection,
    required this.onPalette,
  });

  final bool useController;
  final _Direction direction;
  final WavePalette palette;
  final ValueChanged<bool> onDrive;
  final ValueChanged<_Direction> onDirection;
  final ValueChanged<WavePalette> onPalette;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        color: const Color(0xE616161A),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: const Color(0x22FFFFFF)),
      ),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(12, 12, 12, 10),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            SegmentedButton<bool>(
              showSelectedIcon: false,
              segments: const [
                ButtonSegment(value: true, label: Text('Controller')),
                ButtonSegment(value: false, label: Text('Bool')),
              ],
              selected: {useController},
              onSelectionChanged: (selected) => onDrive(selected.first),
            ),
            const SizedBox(height: 8),
            SegmentedButton<_Direction>(
              showSelectedIcon: false,
              segments: const [
                ButtonSegment(value: _Direction.up, label: Text('Up')),
                ButtonSegment(value: _Direction.across, label: Text('Across')),
                ButtonSegment(value: _Direction.ring, label: Text('Ring')),
              ],
              selected: {direction},
              onSelectionChanged: (selected) => onDirection(selected.first),
            ),
            const SizedBox(height: 10),
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: [
                  for (final choice in _palettes)
                    Padding(
                      padding: const EdgeInsets.only(right: 8),
                      child: _PaletteChip(
                        choice: choice,
                        selected: choice.palette == palette,
                        onTap: () => onPalette(choice.palette),
                      ),
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _PaletteChip extends StatelessWidget {
  const _PaletteChip({
    required this.choice,
    required this.selected,
    required this.onTap,
  });

  final _PaletteChoice choice;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final swatch = choice.palette.colors.take(3).toList();
    return Tooltip(
      message: choice.label,
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(16),
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 150),
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(16),
              border: Border.all(
                color: selected ? Colors.white : const Color(0x33FFFFFF),
                width: selected ? 1.5 : 1,
              ),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                for (final color in swatch)
                  Container(
                    width: 12,
                    height: 12,
                    margin: const EdgeInsets.only(right: 4),
                    decoration: BoxDecoration(
                      color: color,
                      shape: BoxShape.circle,
                    ),
                  ),
                Text(choice.label, style: const TextStyle(fontSize: 12)),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _CheckoutScreen extends StatelessWidget {
  const _CheckoutScreen();

  @override
  Widget build(BuildContext context) {
    final top = MediaQuery.paddingOf(context).top + 176;
    return ColoredBox(
      color: const Color(0xFF16161A),
      child: Padding(
        padding: EdgeInsets.fromLTRB(24, top, 24, 120),
        child: const Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Checkout',
              style: TextStyle(
                color: Colors.white,
                fontSize: 34,
                fontWeight: FontWeight.w700,
                letterSpacing: -0.5,
              ),
            ),
            SizedBox(height: 6),
            Text(
              'Two screens. One wave.',
              style: TextStyle(color: Color(0xFF9A9AA3), fontSize: 16),
            ),
            SizedBox(height: 28),
            _OrderCard(),
          ],
        ),
      ),
    );
  }
}

class _OrderCard extends StatelessWidget {
  const _OrderCard();

  @override
  Widget build(BuildContext context) {
    return const DecoratedBox(
      decoration: BoxDecoration(
        color: Color(0xFF222228),
        borderRadius: BorderRadius.all(Radius.circular(20)),
      ),
      child: Padding(
        padding: EdgeInsets.symmetric(horizontal: 18, vertical: 6),
        child: Column(
          children: [
            _OrderRow('Studio desk', r'$32.00'),
            Divider(height: 1, color: Color(0x14FFFFFF)),
            _OrderRow('Lamp', r'$16.00'),
            Divider(height: 1, color: Color(0x14FFFFFF)),
            _OrderRow('Total', r'$48.00', strong: true),
          ],
        ),
      ),
    );
  }
}

class _OrderRow extends StatelessWidget {
  const _OrderRow(this.label, this.value, {this.strong = false});

  final String label;
  final String value;
  final bool strong;

  @override
  Widget build(BuildContext context) {
    final style = TextStyle(
      color: Colors.white,
      fontSize: 16,
      fontWeight: strong ? FontWeight.w700 : FontWeight.w500,
    );
    return SizedBox(
      height: 52,
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label, style: style.copyWith(color: const Color(0xFFB7B7C2))),
          Text(value, style: style),
        ],
      ),
    );
  }
}

class _SuccessScreen extends StatelessWidget {
  const _SuccessScreen();

  @override
  Widget build(BuildContext context) {
    return const ColoredBox(
      color: Color(0xFF10241C),
      child: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            DecoratedBox(
              decoration: BoxDecoration(
                color: Color(0xFF2E8B57),
                shape: BoxShape.circle,
              ),
              child: SizedBox(
                width: 72,
                height: 72,
                child: Icon(Icons.check_rounded, color: Colors.white, size: 40),
              ),
            ),
            SizedBox(height: 24),
            Text(
              'Payment sent',
              style: TextStyle(
                color: Colors.white,
                fontSize: 28,
                fontWeight: FontWeight.w700,
              ),
            ),
            SizedBox(height: 8),
            Text(
              r'$48.00 is on its way',
              style: TextStyle(color: Color(0xFFB7D7C6), fontSize: 16),
            ),
          ],
        ),
      ),
    );
  }
}
