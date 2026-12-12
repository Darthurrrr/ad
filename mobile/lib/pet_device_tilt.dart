import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'motion_sensor.dart';

/// Visual perspective response only; the pet is a flat image, not eye tracking.
/// The hit area and petting remain unchanged.
class PetDeviceTilt extends StatefulWidget {
  const PetDeviceTilt({super.key, required this.enabled, required this.child, this.samples});
  final bool enabled;
  final Widget child;
  /// Inject gravity samples in tests; production shares the background sensor.
  final Stream<Offset>? samples;
  @override State<PetDeviceTilt> createState()=>_PetDeviceTiltState();
}

class _PetDeviceTiltState extends State<PetDeviceTilt> with WidgetsBindingObserver {
  StreamSubscription<dynamic>? _subscription;
  Offset? _origin;
  Offset _tilt=Offset.zero;
  bool _foreground=true, _routeCurrent=true, _reduceMotion=false;

  @override void initState() {
    super.initState();
    final lifecycle=WidgetsBinding.instance.lifecycleState;
    _foreground=lifecycle==null || lifecycle==AppLifecycleState.resumed;
    WidgetsBinding.instance.addObserver(this);
  }
  @override void didChangeDependencies() {
    super.didChangeDependencies();
    _routeCurrent=ModalRoute.of(context)?.isCurrent ?? true;
    _reduceMotion=MediaQuery.maybeOf(context)?.disableAnimations ?? false;
    _sync();
  }
  @override void didUpdateWidget(covariant PetDeviceTilt oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.enabled!=widget.enabled || oldWidget.samples!=widget.samples) {
      _stop();_sync();
    }
  }
  @override void didChangeAppLifecycleState(AppLifecycleState state) {
    _foreground=state==AppLifecycleState.resumed;
    if (!_foreground) { _stop();if(mounted)setState(() {}); } else { _sync(); }
  }
  void _sync() {
    final supported=widget.samples!=null || (!kIsWeb && defaultTargetPlatform==TargetPlatform.android);
    if (!widget.enabled || !_foreground || !_routeCurrent || _reduceMotion || !supported) {
      if (_subscription!=null || _tilt!=Offset.zero) _stop();
      return;
    }
    if (_subscription!=null) return;
    _subscription=(widget.samples ?? MotionSensor.samples).listen(_onSample,
      onError:(Object error,StackTrace stack) { _stop();if(mounted)setState(() {}); },
      onDone:() { _stop();if(mounted)setState(() {}); });
  }
  void _onSample(dynamic event) {
    final value=MotionSensor.parse(event);
    if (value==null) return;
    _origin ??= value;
    final delta=value-_origin!;
    final target=Offset((delta.dx/4).clamp(-1.0,1.0).toDouble(),
      (delta.dy/4).clamp(-1.0,1.0).toDouble());
    final next=Offset.lerp(_tilt,target,.18)!;
    if ((next-_tilt).distance>.002) setState(() { _tilt=next; });
  }
  void _stop() {
    _subscription?.cancel();_subscription=null;_origin=null;_tilt=Offset.zero;
  }
  @override void dispose() {
    _stop();WidgetsBinding.instance.removeObserver(this);super.dispose();
  }
  @override Widget build(BuildContext context) {
    final active=widget.enabled && _foreground && _routeCurrent && !_reduceMotion;
    final tilt=active ? _tilt : Offset.zero;
    final matrix=Matrix4.identity()
      ..setEntry(3,2,.0015)
      ..rotateX(-tilt.dy*.15)
      ..rotateY(tilt.dx*.18);
    return Transform(
      key:const ValueKey('pet-device-tilt'),
      alignment:Alignment.bottomCenter,
      transform:matrix,
      transformHitTests:false,
      child:widget.child,
    );
  }
}
