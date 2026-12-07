import 'dart:async';
import 'dart:math' as math;
import 'package:flutter/foundation.dart' show ValueListenable;
import 'package:flutter/material.dart';
import 'model.dart';

/// Only pets with all three hand-checked frames are listed here.
const blinkingPets = <String>{'shadow_cat', 'fenrir', 'moss_turtle', 'tide_axolotl', 'kitsune', 'cloud_fox', 'velvet_cat', 'sun_lion', 'river_otter', 'wood_mouse', 'forest_raccoon', 'paf', 'neri', 'fosmerin', 'water_drop', 'moss_wisp', 'tide_wisp', 'ember_wisp', 'flamme', 'aurora_stag', 'sakura_stag', 'marta', 'lunar_stag', 'noctarrius', 'leviathan', 'stella', 'dusk_moth'};

class PetBlinkFace extends StatefulWidget {
  const PetBlinkFace({super.key, required this.pet, required this.stage, this.enabled = true});
  final Pet pet;
  final int stage;
  final bool enabled;
  @override State<PetBlinkFace> createState() => _PetBlinkFaceState();
}
class _PetBlinkFaceState extends State<PetBlinkFace> {
  final _random = math.Random();
  Timer? _timer;
  bool _closed = false;
  bool get _canBlink => widget.enabled && blinkingPets.contains(widget.pet.id);
  int _generation = 0;
  void _schedule() {
    _timer?.cancel();
    final generation = ++_generation;
    if (!_canBlink) return;
    _timer = Timer(Duration(milliseconds: 2500 + _random.nextInt(3000)), () async {
      if (!mounted || !_canBlink || generation != _generation) return;
      final asset = widget.pet.image(widget.stage).replaceFirst('.png', '_blink.png');
      var failed = false;
      // Wait for decoding before starting the short closed-eye interval.
      await precacheImage(AssetImage(asset), context, onError: (_, __) { failed = true; });
      if (!mounted || !_canBlink || generation != _generation) return;
      if (failed) { _schedule(); return; }
      setState(() => _closed = true);
      _timer = Timer(const Duration(milliseconds: 240), () {
        if (!mounted || generation != _generation) return;
        setState(() => _closed = false);
        _schedule();
      });
    });
  }
  @override void initState() { super.initState(); _schedule(); }
  @override void didUpdateWidget(covariant PetBlinkFace oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.pet.id != widget.pet.id || oldWidget.stage != widget.stage || oldWidget.enabled != widget.enabled) {
      _closed = false;
      _schedule();
    }
  }
  @override void dispose() { _generation++; _timer?.cancel(); super.dispose(); }
  @override Widget build(BuildContext context) {
    final original = widget.pet.image(widget.stage);
    final asset = _closed && _canBlink ? original.replaceFirst('.png', '_blink.png') : original;
    return Image.asset(asset, key: const ValueKey('pet-face'), fit: BoxFit.contain, alignment: Alignment.bottomCenter, gaplessPlayback: true);
  }
}

/// A small bend follows the swipe; the feet remain anchored in place.
class PetStrokeStretch extends StatelessWidget {
  const PetStrokeStretch({super.key, required this.strength, required this.direction, required this.child});
  final Animation<double> strength;
  final ValueListenable<Offset> direction;
  final Widget child;

  @override Widget build(BuildContext context) => AnimatedBuilder(
    animation: Listenable.merge([strength, direction]),
    child: child,
    builder: (context, child) {
      final d = direction.value;
      final amount = strength.value;
      // Above the bottom anchor, negative x/y shear moves the top to the right.
      // Vertical swipes lengthen upward or compress downward, without translation.
      final matrix = Matrix4.identity()
        ..setEntry(0, 1, -.065 * d.dx * amount)
        ..setEntry(1, 1, 1 - .055 * d.dy * amount);
      return Transform(
        key: const ValueKey('pet-stroke-stretch'),
        alignment: Alignment.bottomCenter,
        transform: matrix,
        child: child,
      );
    },
  );
}

/// A brief, non-interactive heart burst on petting.
class PetHearts extends StatelessWidget {
  const PetHearts({super.key, required this.animation});
  final Animation<double> animation;
  @override Widget build(BuildContext context) => IgnorePointer(child: AnimatedBuilder(
    animation: animation,
    builder: (context, _) {
      final t = animation.value;
      if (t <= 0 || t >= 1) return const SizedBox.shrink();
      return LayoutBuilder(builder: (context, constraints) => Stack(children: [
        for (var i = 0; i < 3; i++) Positioned(
          left: constraints.maxWidth * (.25 + i * .21) + math.sin(t * 3 + i) * 5,
          top: constraints.maxHeight * (.4 - t * .22) + (i % 2) * 12,
          child: Opacity(opacity: (1 - t).clamp(0.0, 1.0).toDouble(), child: Icon(Icons.favorite, color: const Color(0xffff9fbf), size: 16 + 5 * (1 - t))),
        ),
      ]));
    },
  ));
}
