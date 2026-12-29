import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'motion_sensor.dart';

/// Full-screen scenes with separately prepared depth layers.
const parallaxLayers = <String, String>{
  'assets/backgrounds/sunlit_valley.png': 'sunlit_valley',
  'assets/backgrounds/sakura_valley.jpg': 'sakura_valley',
  'assets/backgrounds/underwater.png': 'underwater',
  'assets/backgrounds/journey_moonlit.png': 'journey_moonlit',
  'assets/backgrounds/quest_moon_valley.png': 'quest_moon_valley',
  'assets/backgrounds/summon_hall.jpg': 'summon_hall',
  'assets/backgrounds/shop_art.jpg': 'shop_art',
  'assets/backgrounds/collection_art.jpg': 'collection_art',
  'assets/backgrounds/inventory_art.jpg': 'inventory_art',
  'assets/backgrounds/festival_scene.jpg': 'festival_scene',
  'assets/backgrounds/prologue_world.png': 'prologue_world',
  'assets/backgrounds/egg_opening_user.png': 'egg_opening_user',
  'assets/backgrounds/bg_egg_reveal.png': 'bg_egg_reveal',
  'assets/backgrounds/training_art.jpg': 'training_art',
  'assets/backgrounds/training_stage.png': 'training_stage',
};

/// Android gravity sensor; unsupported platforms or missing sensors stay static.
class ParallaxBackground extends StatefulWidget {
  const ParallaxBackground({super.key, required this.asset, required this.enabled, this.samples, this.alignment = Alignment.center, this.skyEffect});
  final String asset;
  final bool enabled;
  final Alignment alignment;
  /// Optional non-interactive sky effects, painted behind depth planes.
  final Widget? skyEffect;
  /// Optional input for deterministic widget tests, in gravity sensor units.
  final Stream<Offset>? samples;
  @override State<ParallaxBackground> createState() => _ParallaxBackgroundState();
}
class _ParallaxBackgroundState extends State<ParallaxBackground> with WidgetsBindingObserver {
  StreamSubscription<dynamic>? _subscription;
  Offset? _origin;
  Offset _tilt = Offset.zero;
  bool _hasSensor = false, _foreground = true, _routeCurrent = true, _reduceMotion = false, _preparing = false;
  int _generation = 0;
  String? get _scene => parallaxLayers[widget.asset];
  // Travel is a fraction of the shorter viewport side, so a small window
  // cannot expose the edge and a larger screen still shows visible movement.
  List<(String, double)> get _planes => _scene == 'training_stage'
    ? const [('far', .025)]
    : _scene == 'journey_moonlit'
    ? const [('far', .009), ('middle', .037), ('front', .064)]
    : _scene == 'sunlit_valley' || _scene == 'underwater' || _scene == 'sakura_valley' || _scene == 'quest_moon_valley'
      ? const [('far', .012), ('middle', .018), ('front', .060)]
      : const [('far', .012), ('middle', .033), ('front', .060)];

  String _layerAsset(String scene, String layer) => scene == 'training_stage'
    ? widget.asset : 'assets/parallax/${scene}_$layer.png';

  @override void initState() { super.initState(); final lifecycle = WidgetsBinding.instance.lifecycleState; _foreground = lifecycle == null || lifecycle == AppLifecycleState.resumed; WidgetsBinding.instance.addObserver(this); }
  @override void didChangeDependencies() {
    super.didChangeDependencies();
    // ModalRoute.of registers a dependency, so push/pop stops hidden scenes.
    _routeCurrent = ModalRoute.of(context)?.isCurrent ?? true;
    final reduced = MediaQuery.maybeOf(context)?.disableAnimations ?? false;
    if (_reduceMotion != reduced) { _reduceMotion = reduced; }
    _sync();
  }
  @override void didUpdateWidget(covariant ParallaxBackground oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.enabled != widget.enabled || oldWidget.asset != widget.asset || oldWidget.samples != widget.samples) {
      _stop(); _sync();
    }
  }
  @override void didChangeAppLifecycleState(AppLifecycleState state) {
    _foreground = state == AppLifecycleState.resumed;
    if (!_foreground) { _stop(); if (mounted) setState(() {}); } else { _sync(); }
  }
  void _sync() {
    final canRun = widget.enabled && _foreground && _routeCurrent && !_reduceMotion && _scene != null &&
      (widget.samples != null || (!kIsWeb && defaultTargetPlatform == TargetPlatform.android));
    if (!canRun) { if (_subscription != null || _hasSensor || _preparing) _stop(); return; }
    if (_subscription != null || _preparing) return;
    _prepareAndListen();
  }
  Future<void> _prepareAndListen() async {
    _preparing = true;
    final generation = ++_generation;
    final scene = _scene!;
    var failed = false;
    await Future.wait([for (final layer in _planes)
      precacheImage(AssetImage(_layerAsset(scene, layer.$1)), context,
        onError: (_, __) { failed = true; })]);
    if (!mounted || generation != _generation) return;
    _preparing = false;
    if (failed) return; // Keep displaying the original if a layer is missing.
    final source = widget.samples ?? MotionSensor.samples;
    _subscription = source.listen(_onSample, onError: (Object error, StackTrace stack) {
      _stop(); if (mounted) setState(() {});
    });
  }
  void _onSample(dynamic event) {
    final value=MotionSensor.parse(event);
    if (value==null) return;
    _origin ??= value;
    // Initial phone orientation is neutral; smooth noise and limit movement.
    final target = Offset(((value.dx - _origin!.dx) / 2.7).clamp(-1.0, 1.0).toDouble(),
      ((value.dy - _origin!.dy) / 2.7).clamp(-1.0, 1.0).toDouble());
    final next = Offset.lerp(_tilt, target, .18)!;
    if (!_hasSensor || (next - _tilt).distance > .003) {
      setState(() { _hasSensor = true; _tilt = next; });
    }
  }
  void _stop() {
    _generation++; _preparing = false;
    _subscription?.cancel(); _subscription = null;
    _origin = null; _tilt = Offset.zero; _hasSensor = false;
  }
  @override void dispose() { _stop(); WidgetsBinding.instance.removeObserver(this); super.dispose(); }
  @override Widget build(BuildContext context) {
    if (!widget.enabled || !_foreground || !_routeCurrent || _reduceMotion || !_hasSensor || _scene == null) {
      final original = Image.asset(widget.asset, key: const ValueKey('home-background-art'), fit: BoxFit.cover, alignment: widget.alignment);
      if (widget.skyEffect == null) return original;
      return Stack(fit:StackFit.expand,children:[original,IgnorePointer(child:widget.skyEffect!)]);
    }
    final scene = _scene!;
    return LayoutBuilder(builder:(context,constraints) {
      final shortest=constraints.biggest.shortestSide;
      final extent=shortest.isFinite ? shortest : 0.0;
      return ClipRect(child: Stack(fit: StackFit.expand, children: [
        for (final layer in _planes) ...[
          Positioned.fill(child: Transform.translate(
            key: ValueKey('parallax-${layer.$1}'),
            offset: Offset(-_tilt.dx * layer.$2 * extent, _tilt.dy * layer.$2 * extent * .55),
            child: Transform.scale(scale: 1.06, child: Image.asset(_layerAsset(scene, layer.$1), fit: BoxFit.cover, alignment: widget.alignment)),
          )),
          if (layer.$1 == 'far' && widget.skyEffect != null)
            Positioned.fill(child:IgnorePointer(child:widget.skyEffect!)),
        ],
      ]));
    });
  }
}
