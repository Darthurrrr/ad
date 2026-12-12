import 'dart:math' as math;
import 'package:flutter/foundation.dart' show ValueListenable;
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
  late final AnimationController _motion;
  final ValueNotifier<double> _frame=ValueNotifier(0);
  @override void initState(){
    super.initState();
    _motion=AnimationController(vsync:this,duration:const Duration(seconds:32))
      ..addListener(_throttle)..repeat();
  }
  @override void didChangeDependencies(){
    super.didChangeDependencies();
    if(MediaQuery.maybeOf(context)?.disableAnimations ?? false) {
      _motion.stop();
    } else if(!_motion.isAnimating) {
      _motion.repeat();
    }
  }
  void _throttle(){final value=(_motion.value*320).floor()/320;if(value!=_frame.value)_frame.value=value;}
  @override void dispose(){_motion.dispose();_frame.dispose();super.dispose();}
  @override Widget build(BuildContext context)=>IgnorePointer(child:RepaintBoundary(
    child:CustomPaint(painter:_FieldPainter(_frame,widget.color,widget.count,widget.night,widget.bright),child:const SizedBox.expand()),
  ));
}

class _FieldPainter extends CustomPainter {
  _FieldPainter(this.motion, this.color, this.count, this.night, this.bright) : super(repaint: motion);
  final ValueListenable<double> motion;
  final Color color;
  final int count;
  final bool night,bright;
  @override void paint(Canvas canvas, Size size) {
    final random = math.Random(17);
    final paint = Paint();
    for (var i=0; i<count; i++) {
      final x=random.nextDouble(); final y=random.nextDouble();
      // Two depths with one controller: distant motes are smaller and drift
      // less; nearby ones glide more noticeably. No extra running ticker.
      final near=i.isEven;
      final radius=(3.5+random.nextDouble()*4)*(near ? 1 : .48);
      final phase=random.nextDouble()*math.pi*2;
      final t=motion.value;
      final px=(x*size.width+math.sin(t*math.pi*2+phase)*(near ? 12 : 5)).clamp(0.0,size.width).toDouble();
      final py=night ? (y*size.height+math.sin(t*math.pi*2+phase)*8) : ((y+t)%1)*size.height;
      final opacity=((bright ? .45 : .22)+(bright ? .45 : .28)*(.5+.5*math.sin(t*math.pi*2+phase)))*(near ? 1 : .65);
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
  const SparkleBurst({super.key, required this.animation, this.color = const Color(0xffffd58b), this.center});
  final Animation<double> animation;
  final Color color;
  final Offset? center;
  @override Widget build(BuildContext context) => IgnorePointer(child: RepaintBoundary(
    child: CustomPaint(painter: _BurstPainter(animation, color, center), child: const SizedBox.expand()),
  ));
}

class _BurstPainter extends CustomPainter {
  _BurstPainter(this.animation,this.color,this.center) : super(repaint:animation);
  final Animation<double> animation;
  final Color color;
  final Offset? center;
  @override void paint(Canvas canvas,Size size) {
    final t=animation.value;
    if(t<=0 || t>=1) return;
    final origin=center ?? size.center(Offset.zero);
    final paint=Paint()..color=color.withValues(alpha:(1-t)*.8);
    final distance=math.min(size.width,size.height)*(.12+.34*t);
    for(var i=0;i<12;i++) {
      final angle=i*math.pi*2/12;
      final p=origin+Offset(math.cos(angle),math.sin(angle))*distance;
      canvas.drawCircle(p,(1-t)*3+1,paint);
      if(i%2==0) canvas.drawLine(p,p+Offset(math.cos(angle),math.sin(angle))*10*(1-t),paint..strokeWidth=2);
    }
  }
  @override bool shouldRepaint(covariant _BurstPainter old) => old.color!=color || old.animation!=animation || old.center!=center;
}

/// Counts taps and deliberate reversals without swallowing gestures from its child.
class StrokeInteraction extends StatefulWidget {
  const StrokeInteraction({super.key,required this.child,required this.onStroke,this.onTap,this.allowTap=true,this.onStrokeMove,this.onStrokeEnd,this.onTapPosition});
  final Widget child;final VoidCallback onStroke;final VoidCallback? onTap;final bool allowTap;
  /// Visual-only movement callbacks; they do not change stroke counting.
  final ValueChanged<Offset>? onStrokeMove;
  final VoidCallback? onStrokeEnd;
  final ValueChanged<Offset>? onTapPosition;
  @override State<StrokeInteraction> createState()=>_StrokeInteractionState();
}
class _StrokeInteractionState extends State<StrokeInteraction> {
  int? pointer; Offset? last,direction; double segment=0, visualDistance=0; bool counted=false;
  void down(PointerDownEvent e){if(pointer!=null)return;pointer=e.pointer;last=e.localPosition;direction=null;segment=0;visualDistance=0;counted=false;}
  void move(PointerMoveEvent e){
    if(pointer!=e.pointer)return;
    final d=e.localPosition-last!;last=e.localPosition;if(d.distance<2)return;
    visualDistance+=d.distance;
    if(visualDistance>=18) widget.onStrokeMove?.call(d / d.distance);
    if(direction!=null && segment>=18 && (d.dx*direction!.dx+d.dy*direction!.dy)/(d.distance*direction!.distance)<-.35){
      widget.onStroke();counted=true;segment=0;direction=null;
    }
    direction=direction==null?d:direction!+d;segment+=d.distance;
    if(direction!.distance<1)direction=d;
  }
  void up(PointerUpEvent e){if(pointer!=e.pointer)return;if (segment>=18) {widget.onStroke();} else if (widget.allowTap && !counted) {widget.onTapPosition?.call(e.localPosition); (widget.onTap ?? widget.onStroke)();} pointer=null;widget.onStrokeEnd?.call();}
  void cancel(PointerCancelEvent e){if(pointer!=e.pointer)return;pointer=null;widget.onStrokeEnd?.call();}
  @override Widget build(BuildContext context)=>Listener(behavior:HitTestBehavior.opaque,onPointerDown:down,onPointerMove:move,onPointerUp:up,onPointerCancel:cancel,child:widget.child);
}

/// Draws a short-lived swipe trail without entering the gesture arena or
/// blocking the child. The child remains responsible for taps and swipes.
class SlashEffectOverlay extends StatefulWidget {
  const SlashEffectOverlay({super.key, required this.child, this.enabled = true, this.glowColor=const Color(0xffbdabff)});
  final Widget child;
  final bool enabled;
  final Color glowColor;
  @override State<SlashEffectOverlay> createState() => _SlashEffectOverlayState();
}

class _SlashEffectOverlayState extends State<SlashEffectOverlay> with SingleTickerProviderStateMixin {
  final _canvasKey=GlobalKey();
  final _points=<Offset>[];
  final _changed=ValueNotifier<int>(0);
  late final AnimationController _fade;
  int? _pointer;
  double _length=0;
  @override void initState(){
    super.initState();
    _fade=AnimationController(vsync:this,duration:const Duration(milliseconds:320))
      ..addStatusListener((status){if(status==AnimationStatus.completed){_points.clear();_changed.value++;}});
  }
  Offset _position(PointerEvent e){
    final box=_canvasKey.currentContext?.findRenderObject();
    return box is RenderBox && box.hasSize ? box.globalToLocal(e.position) : e.localPosition;
  }
  void _down(PointerDownEvent e){
    if(!widget.enabled || _pointer!=null)return;
    _pointer=e.pointer;_fade.stop();_fade.value=0;_points.clear();_length=0;
    _points.add(_position(e));_changed.value++;
  }
  void _move(PointerMoveEvent e){
    if(!widget.enabled || _pointer!=e.pointer)return;
    final p=_position(e);final d=(p-_points.last).distance;
    if(d<2)return;
    _length+=d;_points.add(p);if(_points.length>48)_points.removeAt(0);
    _changed.value++;
  }
  void _up(PointerUpEvent e){
    if(_pointer!=e.pointer)return;
    _pointer=null;
    if(_points.length<2 || _length<10){_points.clear();_changed.value++;return;}
    _fade.forward(from:0);
  }
  void _cancel(PointerCancelEvent e){if(_pointer==e.pointer){_pointer=null;_points.clear();_changed.value++;}}
  @override void didUpdateWidget(covariant SlashEffectOverlay oldWidget){
    super.didUpdateWidget(oldWidget);
    if(!widget.enabled && oldWidget.enabled){_points.clear();_pointer=null;_fade.stop();_changed.value++;}
  }
  @override void dispose(){_fade.dispose();_changed.dispose();super.dispose();}
  @override Widget build(BuildContext context)=>Listener(
    onPointerDown:_down,onPointerMove:_move,onPointerUp:_up,onPointerCancel:_cancel,
    child:Stack(fit:StackFit.passthrough,children:[widget.child,
      Positioned.fill(child:IgnorePointer(child:RepaintBoundary(key:_canvasKey,child:CustomPaint(
        key:const ValueKey('slash-painter'),painter:SlashTrailPainter(_points,_fade,_changed,()=>_length,glowColor:widget.glowColor),
      )))),
    ]),
  );
}

/// Two unblurred continuous strokes replace dozens of individually blurred
/// segments. A tap leaves no fabricated path or checkmark.
class SlashTrailPainter extends CustomPainter {
  SlashTrailPainter(this.points,this.fade,Listenable changed,this.pathLength,{this.glowColor=const Color(0xffbdabff)}):super(repaint:Listenable.merge([fade,changed]));
  final List<Offset> points;final Animation<double> fade;final double Function() pathLength;final Color glowColor;
  @override void paint(Canvas canvas,Size size){
    if(points.length<2)return;
    final opacity=(1-fade.value).clamp(0.0,1.0).toDouble();
    final path=Path()..moveTo(points.first.dx,points.first.dy);
    for(var i=1;i<points.length-1;i++){
      final p=points[i],next=points[i+1],mid=Offset((p.dx+next.dx)/2,(p.dy+next.dy)/2);
      path.quadraticBezierTo(p.dx,p.dy,mid.dx,mid.dy);
    }
    path.lineTo(points.last.dx,points.last.dy);
    final width=5.0+math.min(7.0,pathLength()*.022);
    final glow=Paint()..color=glowColor.withValues(alpha:opacity*.35)..style=PaintingStyle.stroke..strokeWidth=width+7..strokeCap=StrokeCap.round..strokeJoin=StrokeJoin.round;
    final core=Paint()..color=const Color(0xfffaf7ff).withValues(alpha:opacity*.9)..style=PaintingStyle.stroke..strokeWidth=width..strokeCap=StrokeCap.round..strokeJoin=StrokeJoin.round;
    canvas.drawPath(path,glow);canvas.drawPath(path,core);
  }
  @override bool shouldRepaint(covariant SlashTrailPainter old)=>old.glowColor!=glowColor;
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

/// Luminous rings and faceted fragments orbit the egg without intercepting input.
class EggOrbit extends StatelessWidget {
  const EggOrbit({super.key,required this.animation,required this.color});
  final Animation<double> animation;final Color color;
  @override Widget build(BuildContext context)=>IgnorePointer(child:CustomPaint(painter:_EggOrbitPainter(animation,color),child:const SizedBox.expand()));
}
class _EggOrbitPainter extends CustomPainter {
  _EggOrbitPainter(this.motion,this.color):super(repaint:motion);
  final Animation<double> motion;final Color color;
  @override void paint(Canvas canvas,Size size){
    final center=Offset(size.width*.5,size.height*.56), radius=size.shortestSide*.37;
    final t=motion.value*math.pi*2;
    for(var j=0;j<2;j++){
      canvas.save();canvas.translate(center.dx,center.dy);canvas.rotate((j==0?-.22:.25));
      final rect=Rect.fromCenter(center:Offset.zero,width:radius*2.1,height:radius*(j==0 ? .70 : 1.0));
      canvas.drawOval(rect,Paint()..color=color.withValues(alpha:.32)..style=PaintingStyle.stroke..strokeWidth=2.2);
      canvas.restore();
    }
    for(var i=0;i<8;i++){
      final a=t+i*math.pi/4;final x=center.dx+math.cos(a)*radius;final y=center.dy+math.sin(a)*radius*.44;
      final r=4.0+(i%3)*1.8;final path=Path()..moveTo(x,y-r*1.5)..lineTo(x+r,y)..lineTo(x,y+r*1.5)..lineTo(x-r,y)..close();
      canvas.drawPath(path,Paint()..color=Color.lerp(color,Colors.white,.5)!.withValues(alpha:.8));
    }
  }
  @override bool shouldRepaint(covariant _EggOrbitPainter old)=>old.color!=color || old.motion!=motion;
}

/// Light wind and sparks strengthen with the unlocked form.
class PetWindAura extends StatefulWidget {
  const PetWindAura({super.key,required this.stage});final int stage;
  @override State<PetWindAura> createState()=>_PetWindAuraState();
}
class _PetWindAuraState extends State<PetWindAura> with SingleTickerProviderStateMixin {
  late final AnimationController motion=AnimationController(vsync:this,duration:const Duration(seconds:7))..repeat();
  @override void dispose(){motion.dispose();super.dispose();}
  @override Widget build(BuildContext context)=>IgnorePointer(child:CustomPaint(painter:_PetWindPainter(motion,widget.stage),child:const SizedBox.expand()));
}
class _PetWindPainter extends CustomPainter {
  _PetWindPainter(this.motion,this.stage):super(repaint:motion);
  final Animation<double> motion;final int stage;
  @override void paint(Canvas canvas,Size size){
    final t=motion.value, c=Offset(size.width*.5,size.height*.68);
    final color=stage>1?const Color(0xffffd68d):const Color(0xffdbc3ff);
    final p=Paint()..color=color.withValues(alpha:.25+stage*.1)..style=PaintingStyle.stroke..strokeWidth=1.6+stage*.5..strokeCap=StrokeCap.round;
    for(var i=0;i<2+stage;i++){
      final phase=(t+i/(2+stage))%1;final y=c.dy-size.height*.3*phase;
      final x=c.dx-size.width*.35+phase*size.width*.7;
      canvas.drawPath(Path()..moveTo(x-30,y)..quadraticBezierTo(x,y-14,x+35,y+1),p);
    }
    final spark=Paint()..color=color.withValues(alpha:.75);
    for(var i=0;i<8+stage*4;i++){
      final phase=(t+i/(8+stage*4))%1;final a=i*2.4+t*math.pi*2;
      final x=c.dx+math.cos(a)*size.width*(.19+.12*phase),y=c.dy-size.height*.58*phase;
      canvas.drawCircle(Offset(x,y),1.4+stage*.45,spark..color=color.withValues(alpha:(1-phase)*.8));
    }
  }
  @override bool shouldRepaint(covariant _PetWindPainter old)=>old.stage!=stage || old.motion!=motion;
}

/// Eye glints are opt-in only for sprites with individually measured landmarks.
class PetEyeSparkle extends StatefulWidget {
  const PetEyeSparkle({super.key,required this.petId,required this.stage});
  final String petId;final int stage;
  @override State<PetEyeSparkle> createState()=>_PetEyeSparkleState();
}
class _PetEyeSparkleState extends State<PetEyeSparkle> with SingleTickerProviderStateMixin {
  late final AnimationController motion=AnimationController(vsync:this,duration:const Duration(seconds:5))..repeat();
  @override void dispose(){motion.dispose();super.dispose();}
  @override Widget build(BuildContext context)=>IgnorePointer(child:CustomPaint(painter:_EyeSparklePainter(motion,widget.petId,widget.stage),child:const SizedBox.expand()));
}
class _EyeSparklePainter extends CustomPainter {
  _EyeSparklePainter(this.motion,this.petId,this.stage):super(repaint:motion);
  final Animation<double> motion;final String petId;final int stage;
  static const landmarks=<String,(double,List<Offset>)>{
    'shadow_cat-0':(472/537,[Offset(281/472,180/537),Offset(389/472,161/537)]),
    'shadow_cat-1':(520/639,[Offset(305/520,205/639),Offset(426/520,184/639)]),
    'shadow_cat-2':(612/703,[Offset(152/612,207/703),Offset(275/612,214/703)]),
    'stella-0':(352/351,[Offset(221/352,85/351),Offset(289/352,65/351)]),
  };
  @override void paint(Canvas canvas,Size size){
    final data=landmarks['$petId-$stage'];if(data==null)return;
    final ratio=data.$1;final width=math.min(size.width,size.height*ratio),height=width/ratio;
    final left=(size.width-width)/2,top=size.height-height;
    final pulse=math.pow(math.max(0,math.sin(motion.value*math.pi*2)),8).toDouble();
    if(pulse<.02)return;
    final paint=Paint()..color=Colors.white.withValues(alpha:pulse*.95)..strokeWidth=1.7..strokeCap=StrokeCap.round;
    for(final eye in data.$2){
      final point=Offset(left+eye.dx*width,top+eye.dy*height),r=2.5+2*pulse;
      canvas.drawCircle(point,1.5+1.5*pulse,paint);
      canvas.drawLine(point+Offset(-r,0),point+Offset(r,0),paint);
      canvas.drawLine(point+Offset(0,-r),point+Offset(0,r),paint);
    }
  }
  @override bool shouldRepaint(covariant _EyeSparklePainter old)=>old.petId!=petId || old.stage!=stage || old.motion!=motion;
}

/// Slow, translucent rising bubbles for underwater scenes only.
class BubbleField extends StatefulWidget {
  const BubbleField({super.key,this.count=18});
  final int count;
  @override State<BubbleField> createState()=>_BubbleFieldState();
}
class _BubbleFieldState extends State<BubbleField> with SingleTickerProviderStateMixin {
  late final AnimationController motion;
  @override void initState(){super.initState();motion=AnimationController(vsync:this,duration:const Duration(seconds:18))..repeat();}
  @override void dispose(){motion.dispose();super.dispose();}
  @override Widget build(BuildContext context)=>IgnorePointer(child:RepaintBoundary(child:CustomPaint(painter:_BubblePainter(motion,widget.count),child:const SizedBox.expand())));
}
class _BubblePainter extends CustomPainter {
  _BubblePainter(this.motion,this.count):super(repaint:motion);
  final Animation<double> motion;final int count;
  @override void paint(Canvas canvas,Size size){
    final random=math.Random(914);
    for(var i=0;i<count;i++) {
      final x=random.nextDouble(),y=random.nextDouble(),r=2.0+random.nextDouble()*5,phase=random.nextDouble()*math.pi*2;
      final t=motion.value;
      final p=Offset((x*size.width+math.sin(t*math.pi*2+phase)*7).clamp(0.0,size.width).toDouble(),(1-((y+t)%1))*size.height);
      canvas.drawCircle(p,r,Paint()..color=const Color(0x447feaff)..style=PaintingStyle.fill);
      canvas.drawCircle(p,r,Paint()..color=const Color(0xaae9ffff)..style=PaintingStyle.stroke..strokeWidth=.8);
      canvas.drawCircle(p+Offset(-r*.3,-r*.3),r*.17,Paint()..color=const Color(0xbbefffff));
    }
  }
  @override bool shouldRepaint(covariant _BubblePainter old)=>old.count!=count || old.motion!=motion;
}

/// The supplied art is a single illustration. Small independent horizontal
/// shifts of its lower strips suggest flowing tentacles, not skeletal rigging.
class FloatingJelly extends StatefulWidget {
  const FloatingJelly({super.key,required this.asset,required this.enabled});
  final String asset;final bool enabled;
  @override State<FloatingJelly> createState()=>_FloatingJellyState();
}
class _FloatingJellyState extends State<FloatingJelly> with SingleTickerProviderStateMixin {
  late final AnimationController motion;
  @override void initState(){super.initState();motion=AnimationController(vsync:this,duration:const Duration(seconds:4))..repeat();}
  @override void dispose(){motion.dispose();super.dispose();}
  @override Widget build(BuildContext context){
    Widget art()=>Image.asset(widget.asset,fit:BoxFit.contain,alignment:Alignment.bottomCenter);
    if(!widget.enabled) return art();
    return AnimatedBuilder(animation:motion,builder:(context,_)=>Stack(fit:StackFit.expand,children:[
      for(var i=0;i<6;i++) ClipRect(clipper:_JellyStrip(i),child:Transform.translate(offset:Offset(i==0?0:math.sin(motion.value*math.pi*2-i*.55)*i*.65,0),child:art())),
    ]));
  }
}
class _JellyStrip extends CustomClipper<Rect> {
  _JellyStrip(this.index);final int index;
  @override Rect getClip(Size size) {
    final top=index==0?0:.40+(index-1)*.12;
    final bottom=index==0 ? .40 :(.40+index*.12).clamp(0.0,1.0).toDouble();
    return Rect.fromLTRB(0,size.height*top,size.width,size.height*bottom);
  }
  @override bool shouldReclip(covariant _JellyStrip old)=>old.index!=index;
}
