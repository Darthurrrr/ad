import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

/// Three prepared home scenes. All other art stays unchanged until separated.
const homeParallaxLayers = <String, String>{
  'assets/backgrounds/sunlit_valley.png': 'sunlit_valley',
  'assets/backgrounds/sakura_valley.jpg': 'sakura_valley',
  'assets/backgrounds/underwater.png': 'underwater',
};

/// Android gravity sensor; unsupported platforms or missing sensors stay static.
class ParallaxBackground extends StatefulWidget {
  const ParallaxBackground({super.key, required this.asset, required this.enabled, this.samples});
  final String asset;
  final bool enabled;
  /// Optional input for deterministic widget tests, in gravity sensor units.
  final Stream<Offset>? samples;
  @override State<ParallaxBackground> createState() => _ParallaxBackgroundState();
}
class _ParallaxBackgroundState extends State<ParallaxBackground> with WidgetsBindingObserver {
  static const _channel = EventChannel('lunar_valley/background_motion');
  StreamSubscription<dynamic>? _subscription;
  Offset? _origin;
  Offset _tilt = Offset.zero;
  bool _hasSensor = false, _foreground = true, _reduceMotion = false, _preparing = false;
  int _generation = 0;
  String? get _scene => homeParallaxLayers[widget.asset];

  @override void initState() { super.initState(); WidgetsBinding.instance.addObserver(this); }
  @override void didChangeDependencies() {
    super.didChangeDependencies();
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
    final canRun = widget.enabled && _foreground && !_reduceMotion && _scene != null &&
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
    await Future.wait([for (final layer in ['far', 'middle', 'front'])
      precacheImage(AssetImage('assets/parallax/${scene}_$layer.png'), context,
        onError: (_, __) { failed = true; })]);
    if (!mounted || generation != _generation) return;
    _preparing = false;
    if (failed) return; // Keep displaying the original if a layer is missing.
    final source = widget.samples ?? _channel.receiveBroadcastStream();
    _subscription = source.listen(_onSample, onError: (Object error, StackTrace stack) {
      _stop(); if (mounted) setState(() {});
    });
  }
  void _onSample(dynamic event) {
    Offset value;
    if (event is Offset) { value = event; }
    else if (event is List && event.length >= 2 && event[0] is num && event[1] is num) {
      value = Offset((event[0] as num).toDouble(), (event[1] as num).toDouble());
    } else { return; }
    if (!value.dx.isFinite || !value.dy.isFinite) return;
    _origin ??= value;
    // Initial phone orientation is neutral; smooth noise and limit movement.
    final target = Offset(((value.dx - _origin!.dx) / 4).clamp(-1.0, 1.0).toDouble(),
      ((value.dy - _origin!.dy) / 4).clamp(-1.0, 1.0).toDouble());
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
    if (!widget.enabled || !_foreground || _reduceMotion || !_hasSensor || _scene == null) {
      return Image.asset(widget.asset, key: const ValueKey('home-background-art'), fit: BoxFit.cover);
    }
    final scene = _scene!;
    return ClipRect(child: Stack(fit: StackFit.expand, children: [
      for (final layer in [('far', 2.0), ('middle', 5.0), ('front', 9.0)])
        Positioned.fill(child: Transform.translate(
          key: ValueKey('parallax-${layer.$1}'),
          offset: Offset(-_tilt.dx * layer.$2, _tilt.dy * layer.$2 * .55),
          child: Transform.scale(scale: 1.06, child: Image.asset('assets/parallax/${scene}_${layer.$1}.png', fit: BoxFit.cover)),
        )),
    ]));
  }
}
