import 'dart:math' as math;
import 'package:flutter/material.dart';

/// A small, deterministic field; it never intercepts input.
class SparkleField extends StatefulWidget {
  const SparkleField({super.key, this.color = const Color(0xffffd7ee), this.count = 18, this.night = false, this.bright = false});
  final Color color;
  final int count;
  final bool night;
  final bool bright;
  @override State<SparkleField> createState() => _SparkleFieldState();
}

class _SparkleFieldState extends State<SparkleField> with SingleTickerProviderStateMixin {
  late final AnimationController _motion = AnimationController(vsync: this, duration: const Duration(seconds: 32))..repeat();
  @override void dispose() { _motion.dispose(); super.dispose(); }
  @override Widget build(BuildContext context) => IgnorePointer(child: RepaintBoundary(
    child: CustomPaint(painter: _FieldPainter(_motion, widget.color, widget.count, widget.night, widget.bright), child: const SizedBox.expand()),
  ));
}

class _FieldPainter extends CustomPainter {
  _FieldPainter(this.motion, this.color, this.count, this.night, this.bright) : super(repaint: motion);
  final Animation<double> motion;
  final Color color;
  final int count;
  final bool night,bright;
  @override void paint(Canvas canvas, Size size) {
    final random = math.Random(17);
    final paint = Paint();
    for (var i=0; i<count; i++) {
      final x=random.nextDouble(); final y=random.nextDouble(); final radius=2+random.nextDouble()*3;
      final phase=random.nextDouble()*math.pi*2;
      final t=motion.value;
      final px=(x*size.width+math.sin(t*math.pi*2+phase)*12).clamp(0.0,size.width).toDouble();
      final py=night ? (y*size.height+math.sin(t*math.pi*2+phase)*8) : ((y+t)%1)*size.height;
      final opacity=(bright ? .45 : .22)+(bright ? .45 : .28)*(.5+.5*math.sin(t*math.pi*2+phase));
      paint.color=(night ? const Color(0xffffe8a4) : color).withValues(alpha:opacity);
      canvas.save(); canvas.translate(px,py); canvas.rotate(phase+t*math.pi*2);
      if (night && i%3!=0) {
        canvas.drawCircle(Offset.zero, radius*.6, paint);
      } else if (i%3==0) {
        canvas.drawCircle(Offset.zero, radius*.55, paint);
        canvas.drawRect(Rect.fromCenter(center:Offset.zero,width:radius*2.5,height:1),paint);
        canvas.drawRect(Rect.fromCenter(center:Offset.zero,width:1,height:radius*2.5),paint);
      } else {
        canvas.drawOval(Rect.fromCenter(center:Offset.zero,width:radius*2,height:radius),paint);
      }
      canvas.restore();
    }
  }
  @override bool shouldRepaint(covariant _FieldPainter old) => old.color != color || old.count != count || old.night != night || old.bright != bright;
}

/// A brief radial flash/sparkle burst driven by the caller's interaction.
class SparkleBurst extends StatelessWidget {
  const SparkleBurst({super.key, required this.animation, this.color = const Color(0xffffd58b)});
  final Animation<double> animation;
  final Color color;
  @override Widget build(BuildContext context) => IgnorePointer(child: RepaintBoundary(
    child: CustomPaint(painter: _BurstPainter(animation, color), child: const SizedBox.expand()),
  ));
}

class _BurstPainter extends CustomPainter {
  _BurstPainter(this.animation,this.color) : super(repaint:animation);
  final Animation<double> animation;
  final Color color;
  @override void paint(Canvas canvas,Size size) {
    final t=animation.value;
    if(t<=0 || t>=1) return;
    final center=size.center(Offset.zero);
    final paint=Paint()..color=color.withValues(alpha:(1-t)*.8);
    final distance=math.min(size.width,size.height)*(.12+.34*t);
    for(var i=0;i<12;i++) {
      final angle=i*math.pi*2/12;
      final p=center+Offset(math.cos(angle),math.sin(angle))*distance;
      canvas.drawCircle(p,(1-t)*3+1,paint);
      if(i%2==0) canvas.drawLine(p,p+Offset(math.cos(angle),math.sin(angle))*10*(1-t),paint..strokeWidth=2);
    }
  }
  @override bool shouldRepaint(covariant _BurstPainter old) => old.color!=color || old.animation!=animation;
}

/// Counts taps and deliberate reversals without swallowing gestures from its child.
class StrokeInteraction extends StatefulWidget {
  const StrokeInteraction({super.key,required this.child,required this.onStroke});
  final Widget child;final VoidCallback onStroke;
  @override State<StrokeInteraction> createState()=>_StrokeInteractionState();
}
class _StrokeInteractionState extends State<StrokeInteraction> {
  int? pointer; Offset? last,direction; double segment=0; bool counted=false;
  void down(PointerDownEvent e){if(pointer!=null)return;pointer=e.pointer;last=e.localPosition;direction=null;segment=0;counted=false;}
  void move(PointerMoveEvent e){
    if(pointer!=e.pointer)return;
    final d=e.localPosition-last!;last=e.localPosition;if(d.distance<2)return;
    if(direction!=null && segment>=18 && (d.dx*direction!.dx+d.dy*direction!.dy)/(d.distance*direction!.distance)<-.35){
      widget.onStroke();counted=true;segment=0;direction=null;
    }
    direction=direction==null?d:direction!+d;segment+=d.distance;
    if(direction!.distance<1)direction=d;
  }
  void up(PointerUpEvent e){if(pointer!=e.pointer)return;if(!counted || segment>=18)widget.onStroke();pointer=null;}
  @override Widget build(BuildContext context)=>Listener(behavior:HitTestBehavior.opaque,onPointerDown:down,onPointerMove:move,onPointerUp:up,onPointerCancel:(e){if(pointer==e.pointer)pointer=null;},child:widget.child);
}

/// Draws a short-lived swipe trail without entering the gesture arena or
/// blocking the child. The child remains responsible for taps and swipes.
class SlashEffectOverlay extends StatefulWidget {
  const SlashEffectOverlay({super.key, required this.child, this.enabled = true});
  final Widget child;
  final bool enabled;
  @override State<SlashEffectOverlay> createState() => _SlashEffectOverlayState();
}

class _SlashEffectOverlayState extends State<SlashEffectOverlay> with SingleTickerProviderStateMixin {
  final _clock = Stopwatch()..start();
  final _repaint = ValueNotifier<int>(0);
  final _random = math.Random();
  final _points = <_SlashPoint>[];
  final _sparks = <_SlashSpark>[];
  late final AnimationController _ticker;
  int? _pointer;
  int _stroke = 0;
  Offset? _start;
  Offset? _last;
  double _distance = 0;

  @override void initState() {
    super.initState();
    // Runs only while a trail is visible; does not rebuild the widget tree.
    _ticker=AnimationController.unbounded(vsync:this)..addListener(_tick);
  }
  void _tick() {
    final now=_clock.elapsedMilliseconds;
    _points.removeWhere((p)=>now-p.time>460);
    _sparks.removeWhere((p)=>now-p.time>p.life);
    _repaint.value++;
    if (_points.isEmpty && _sparks.isEmpty) _ticker.stop();
  }
  void _wake() {
    if (!_ticker.isAnimating) _ticker.repeat(min:0,max:1,period:const Duration(seconds:1));
    _repaint.value++;
  }
  void _point(Offset p) {
    _points.add(_SlashPoint(p,_clock.elapsedMilliseconds,_stroke,_distance));
    if (_points.length>100) _points.removeAt(0);
  }
  void _burst(Offset p, int count) {
    for(var i=0;i<count;i++) {
      final angle=_random.nextDouble()*math.pi*2;
      final speed=22+_random.nextDouble()*52;
      _sparks.add(_SlashSpark(p,Offset(math.cos(angle)*speed,math.sin(angle)*speed-18),_clock.elapsedMilliseconds,300+_random.nextInt(220)));
    }
    if (_sparks.length>48) _sparks.removeRange(0,_sparks.length-48);
  }
  void _down(PointerDownEvent e) {
    if (!widget.enabled || _pointer!=null) return;
    _pointer=e.pointer; _stroke++; _start=e.localPosition; _last=e.localPosition; _distance=0;
    _point(e.localPosition); _wake();
  }
  void _move(PointerMoveEvent e) {
    if (!widget.enabled || _pointer!=e.pointer) return;
    final distance=(e.localPosition-_last!).distance;
    _distance+=distance;
    if (distance>=2) {
      _point(e.localPosition); _last=e.localPosition;
      if (_random.nextDouble()<.3) _burst(e.localPosition,1);
      _wake();
    }
  }
  void _up(PointerUpEvent e) {
    if (_pointer!=e.pointer) return;
    if (widget.enabled) {
      if (_distance<12) {
        // A small arc on taps, instead of pretending a full-screen swipe.
        final p=_start!;
        _points.removeWhere((point)=>point.stroke==_stroke);
        _point(p+const Offset(-30,16));
        _point(p+const Offset(0,-8));
        _point(p+const Offset(30,-16));
      } else {
        _point(e.localPosition);
      }
      _burst(e.localPosition,9); _wake();
    }
    _pointer=null; _start=null; _last=null;
  }
  void _cancel(PointerCancelEvent e) { if (_pointer==e.pointer) { _pointer=null; _start=null; _last=null; } }
  @override void didUpdateWidget(covariant SlashEffectOverlay oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!widget.enabled && oldWidget.enabled) {
      _points.clear(); _sparks.clear(); _pointer=null; _ticker.stop(); _repaint.value++;
    }
  }
  @override void dispose() { _ticker.dispose(); _repaint.dispose(); _clock.stop(); super.dispose(); }
  @override Widget build(BuildContext context) => Listener(
    onPointerDown:_down, onPointerMove:_move, onPointerUp:_up, onPointerCancel:_cancel,
    child:Stack(fit:StackFit.passthrough,children:[
      widget.child,
      Positioned.fill(child:IgnorePointer(child:RepaintBoundary(child:CustomPaint(
        key:const ValueKey('slash-painter'),painter:_SlashPainter(_points,_sparks,_clock,_repaint),
      )))),
    ]),
  );
}

class _SlashPoint {
  const _SlashPoint(this.position,this.time,this.stroke,this.length);
  final Offset position; final int time,stroke; final double length;
}
class _SlashSpark {
  const _SlashSpark(this.position,this.velocity,this.time,this.life);
  final Offset position,velocity; final int time,life;
}
class _SlashPainter extends CustomPainter {
  _SlashPainter(this.points,this.sparks,this.clock,Listenable repaint):super(repaint:repaint);
  final List<_SlashPoint> points; final List<_SlashSpark> sparks; final Stopwatch clock;
  @override void paint(Canvas canvas,Size size) {
    final now=clock.elapsedMilliseconds;
    for(var i=1;i<points.length;i++) {
      final a=points[i-1],b=points[i];
      if(a.stroke!=b.stroke) continue;
      final alpha=(1-(now-b.time)/460).clamp(0.0,1.0).toDouble();
      if(alpha<=0) continue;
      final glow=Paint()..color=const Color(0xffc9b7ff).withValues(alpha:alpha*.65)..strokeWidth=(24+math.min(24.0,b.length*.06))*alpha..strokeCap=StrokeCap.round..maskFilter=const MaskFilter.blur(BlurStyle.normal,12);
      final core=Paint()..color=const Color(0xfff8f6ff).withValues(alpha:alpha)..strokeWidth=(6.5+math.min(9.0,b.length*.025))*alpha..strokeCap=StrokeCap.round;
      canvas.drawLine(a.position,b.position,glow); canvas.drawLine(a.position,b.position,core);
    }
    for(final spark in sparks) {
      final elapsed=(now-spark.time)/1000;
      final alpha=(1-(now-spark.time)/spark.life).clamp(0.0,1.0).toDouble();
      final pos=spark.position+spark.velocity*elapsed+Offset(0,18*elapsed*elapsed);
      canvas.drawCircle(pos,1+2*alpha,Paint()..color=const Color(0xffeee8ff).withValues(alpha:alpha*.85));
    }
  }
  @override bool shouldRepaint(covariant _SlashPainter oldDelegate)=>false;
}

/// A short, non-interactive golden flare for rare rewards.
class RareReveal extends StatelessWidget {
  const RareReveal({super.key,required this.animation});
  final Animation<double> animation;
  @override Widget build(BuildContext context)=>IgnorePointer(child:CustomPaint(painter:_RareRevealPainter(animation),child:const SizedBox.expand()));
}
class _RareRevealPainter extends CustomPainter {
  _RareRevealPainter(this.animation):super(repaint:animation);
  final Animation<double> animation;
  @override void paint(Canvas canvas,Size size) {
    final t=animation.value;
    if(t<=0 || t>=1) return;
    final opacity=math.sin(math.pi*t).clamp(0.0,1.0).toDouble();
    final center=Offset(size.width/2,size.height*.64);
    for(var i=0;i<7;i++) {
      final x=(i-3)*size.width*.065;
      final path=Path()..moveTo(center.dx-12,center.dy)..lineTo(center.dx+x-size.width*.025,0)..lineTo(center.dx+x+size.width*.025,0)..lineTo(center.dx+12,center.dy)..close();
      canvas.drawPath(path,Paint()..color=const Color(0xffffdf8b).withValues(alpha:opacity*.07));
    }
    final paint=Paint()..color=const Color(0xffffeeb4).withValues(alpha:opacity*.8);
    for(var i=0;i<20;i++) {
      final angle=i*math.pi*2/20;
      final distance=(25+t*math.min(size.width,size.height)*.5)*(i.isEven?1.0:.65);
      canvas.drawCircle(center+Offset(math.cos(angle),math.sin(angle))*distance,1.5+(1-t)*2,paint);
    }
  }
  @override bool shouldRepaint(covariant _RareRevealPainter oldDelegate)=>oldDelegate.animation!=animation;
}

/// A restrained warm glow and rising embers behind the egg.
class EggEmbers extends StatelessWidget {
  const EggEmbers({super.key, required this.animation});
  final Animation<double> animation;
  @override Widget build(BuildContext context)=>IgnorePointer(child:CustomPaint(painter:_EmberPainter(animation),child:const SizedBox.expand()));
}
class _EmberPainter extends CustomPainter {
  _EmberPainter(this.animation):super(repaint:animation);
  final Animation<double> animation;
  @override void paint(Canvas canvas,Size size) {
    final center=Offset(size.width/2,size.height*.76);
    final radius=size.shortestSide*.27;
    final paint=Paint()..shader=RadialGradient(colors:[const Color(0x55ffb758),const Color(0x18f87a49),Colors.transparent]).createShader(Rect.fromCircle(center:center,radius:radius));
    canvas.drawOval(Rect.fromCenter(center:center,width:radius*2,height:radius*.75),paint);
    final spark=Paint()..color=const Color(0xaaffd98f);
    for(var i=0;i<9;i++) {
      final phase=(animation.value+i/9)%1;
      final pos=Offset(center.dx+(i-4)*radius*.18+math.sin(phase*math.pi*2+i)*5,center.dy-phase*radius*.8);
      canvas.drawCircle(pos,1+(1-phase)*1.5,spark..color=const Color(0xffffd98f).withValues(alpha:(1-phase)*.55));
    }
  }
  @override bool shouldRepaint(covariant _EmberPainter oldDelegate)=>oldDelegate.animation!=animation;
}

/// Two gentle wind strokes appear briefly every nine seconds in the valley.
class WindStreaks extends StatefulWidget {
  const WindStreaks({super.key});
  @override State<WindStreaks> createState()=>_WindStreaksState();
}
class _WindStreaksState extends State<WindStreaks> with SingleTickerProviderStateMixin {
  late final AnimationController motion=AnimationController(vsync:this,duration:const Duration(seconds:9))..repeat();
  @override void dispose(){motion.dispose();super.dispose();}
  @override Widget build(BuildContext context)=>IgnorePointer(child:RepaintBoundary(child:CustomPaint(painter:_WindPainter(motion),child:const SizedBox.expand())));
}
class _WindPainter extends CustomPainter {
  _WindPainter(this.motion):super(repaint:motion);
  final Animation<double> motion;
  @override void paint(Canvas canvas,Size size) {
    final t=motion.value;
    if(t>.22) return;
    final p=t/.22;
    final alpha=math.sin(math.pi*p)*.18;
    final paint=Paint()..color=const Color(0xffe1d8ff).withValues(alpha:alpha)..style=PaintingStyle.stroke..strokeWidth=1.5..strokeCap=StrokeCap.round;
    for(var i=0;i<2;i++) {
      final x=-size.width*.15+p*(size.width*1.3);
      final y=size.height*(.28+i*.08);
      final path=Path()..moveTo(x,y)..quadraticBezierTo(x+45,y-12,x+100,y+2);
      canvas.drawPath(path,paint);
    }
  }
  @override bool shouldRepaint(covariant _WindPainter oldDelegate)=>oldDelegate.motion!=motion;
}

/// Gentle rings intensify with evolution without using combat lightning.
class EvolutionHalo extends StatefulWidget {
  const EvolutionHalo({super.key,required this.stage});
  final int stage;
  @override State<EvolutionHalo> createState()=>_EvolutionHaloState();
}
class _EvolutionHaloState extends State<EvolutionHalo> with SingleTickerProviderStateMixin {
  late final AnimationController motion=AnimationController(vsync:this,duration:const Duration(seconds:12))..repeat();
  @override void dispose(){motion.dispose();super.dispose();}
  @override Widget build(BuildContext context)=>IgnorePointer(child:RepaintBoundary(child:CustomPaint(painter:_EvolutionHaloPainter(motion,widget.stage),child:const SizedBox.expand())));
}
class _EvolutionHaloPainter extends CustomPainter {
  _EvolutionHaloPainter(this.motion,this.stage):super(repaint:motion);
  final Animation<double> motion;final int stage;
  @override void paint(Canvas canvas,Size size){
    final center=Offset(size.width*.5,size.height*.72);
    final radius=math.min(size.width,size.height)*.32;
    for(var i=0;i<stage;i++) {
      canvas.save();canvas.translate(center.dx,center.dy);canvas.rotate((motion.value*(i.isEven?1:-1)*2+i*.25)*math.pi);
      final paint=Paint()..color=(i==0?const Color(0xffeacbff):const Color(0xffffdca0)).withValues(alpha:.3)..style=PaintingStyle.stroke..strokeWidth=1.5;
      canvas.drawOval(Rect.fromCenter(center:Offset.zero,width:radius*2.2,height:radius*(.7+i*.22)),paint);
      canvas.restore();
    }
  }
  @override bool shouldRepaint(covariant _EvolutionHaloPainter old)=>old.stage!=stage;
}
