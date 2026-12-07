import 'dart:async';
import 'dart:math' as math;
import 'dart:ui' as ui;
import 'package:flutter/material.dart';

/// A deterministic, infrequent meteor; positions are normalized to the sky.
class JourneyStarTrail {
  const JourneyStarTrail(this.position, this.opacity);
  final Offset position;
  final double opacity;
}

// Over one 14-second cycle, only the brief meteor windows need a ticker.
const _starEvents = [
  (start:.06, duration:.09, from:Offset(.34,.04), to:Offset(.20,.18)),
  (start:.37, duration:.08, from:Offset(.92,.06), to:Offset(.78,.20)),
  (start:.72, duration:.09, from:Offset(.25,.10), to:Offset(.13,.23)),
];

/// Animation phase is in the interval [0, 1]; empty between meteor passes.
List<JourneyStarTrail> journeyStarTrails(double phase) {
  if (!phase.isFinite) return const [];
  final time = phase.clamp(0.0, 1.0).toDouble();
  return [for (final event in _starEvents)
    if (time >= event.start && time < event.start + event.duration)
      JourneyStarTrail(
        Offset.lerp(event.from, event.to, (time-event.start)/event.duration)!,
        math.sin(math.pi*(time-event.start)/event.duration).clamp(0.0,1.0).toDouble(),
      ),
  ];
}

/// The stars never capture gestures and stop when hidden or motion is reduced.
class JourneyShootingStars extends StatefulWidget {
  const JourneyShootingStars({super.key, required this.enabled});
  final bool enabled;
  @override State<JourneyShootingStars> createState()=>_JourneyShootingStarsState();
}
class _JourneyShootingStarsState extends State<JourneyShootingStars> with SingleTickerProviderStateMixin, WidgetsBindingObserver {
  late final AnimationController _clock;
  Timer? _waiting;
  int _generation=0;
  bool _foreground=true, _routeCurrent=true, _reduced=false, _tickerEnabled=true, _running=false;

  @override void initState() {
    super.initState();
    final lifecycle=WidgetsBinding.instance.lifecycleState;
    _foreground=lifecycle==null || lifecycle==AppLifecycleState.resumed;
    WidgetsBinding.instance.addObserver(this);
    _clock=AnimationController(vsync:this,duration:const Duration(seconds:14));
  }
  @override void didChangeDependencies() {
    super.didChangeDependencies();
    _routeCurrent=ModalRoute.of(context)?.isCurrent ?? true;
    _reduced=MediaQuery.maybeOf(context)?.disableAnimations ?? false;
    _tickerEnabled=TickerMode.of(context);
    _sync();
  }
  @override void didUpdateWidget(covariant JourneyShootingStars oldWidget) {
    super.didUpdateWidget(oldWidget);_sync();
  }
  @override void didChangeAppLifecycleState(AppLifecycleState state) {
    _foreground=state==AppLifecycleState.resumed;
    _sync();
    if(mounted) setState(() {});
  }
  void _sync() {
    final shouldRun=widget.enabled && _foreground && _routeCurrent && !_reduced && _tickerEnabled;
    if (shouldRun==_running) return;
    _running=shouldRun;
    final generation=++_generation;
    _waiting?.cancel();
    _clock.stop();
    if (_running) {
      _clock.value=0;
      _schedule(0,_starEvents.first.start,generation);
    }
  }
  void _schedule(int index,double delay,int generation) {
    _waiting=Timer(Duration(milliseconds:(delay*14000).round()),() {
      if (!mounted || !_running || generation!=_generation) return;
      final event=_starEvents[index];
      _clock.value=event.start;
      _clock.animateTo(event.start+event.duration,
        duration:Duration(milliseconds:(event.duration*14000).round()),curve:Curves.linear,
      ).whenCompleteOrCancel(() {
        if (!mounted || !_running || generation!=_generation) return;
        final next=(index+1)%_starEvents.length;
        final gap=_starEvents[next].start-(event.start+event.duration)+(next==0 ? 1.0 : 0.0);
        _schedule(next,gap,generation);
      });
    });
  }
  @override void dispose() {
    _generation++;_waiting?.cancel();WidgetsBinding.instance.removeObserver(this);_clock.dispose();super.dispose();
  }
  @override Widget build(BuildContext context) {
    if (!_running) return const SizedBox.shrink();
    return IgnorePointer(child:RepaintBoundary(child:CustomPaint(
      key:const ValueKey('journey-shooting-stars'),
      painter:_JourneyStarPainter(_clock),child:const SizedBox.expand(),
    )));
  }
}

class _JourneyStarPainter extends CustomPainter {
  _JourneyStarPainter(this.clock):super(repaint:clock);
  final Animation<double> clock;
  @override void paint(Canvas canvas,Size size) {
    if (size.isEmpty) return;
    for (final star in journeyStarTrails(clock.value)) {
      final head=Offset(star.position.dx*size.width,star.position.dy*size.height);
      final tail=head+Offset(size.width*.055,-size.height*.055);
      final glow=Paint()..color=const Color(0xffd7b3ff).withValues(alpha:star.opacity*.32)
        ..strokeWidth=5..strokeCap=StrokeCap.round..maskFilter=const MaskFilter.blur(BlurStyle.normal,5);
      canvas.drawLine(tail,head,glow);
      final streak=Paint()..strokeWidth=1.5..strokeCap=StrokeCap.round
        ..shader=ui.Gradient.linear(tail,head,[Colors.transparent,const Color(0xffffe9d3).withValues(alpha:star.opacity)]);
      canvas.drawLine(tail,head,streak);
      canvas.drawCircle(head,2.2,Paint()..color=Colors.white.withValues(alpha:star.opacity));
    }
  }
  @override bool shouldRepaint(covariant _JourneyStarPainter old)=>old.clock!=clock;
}
