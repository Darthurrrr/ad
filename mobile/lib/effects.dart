import 'dart:math' as math;
import 'package:flutter/material.dart';

/// A small, deterministic field; it never intercepts input.
class SparkleField extends StatefulWidget {
  const SparkleField({super.key, this.color = const Color(0xffffd7ee), this.count = 30});
  final Color color;
  final int count;
  @override State<SparkleField> createState() => _SparkleFieldState();
}

class _SparkleFieldState extends State<SparkleField> with SingleTickerProviderStateMixin {
  late final AnimationController _motion = AnimationController(vsync: this, duration: const Duration(seconds: 14))..repeat();
  @override void dispose() { _motion.dispose(); super.dispose(); }
  @override Widget build(BuildContext context) => IgnorePointer(child: RepaintBoundary(
    child: CustomPaint(painter: _FieldPainter(_motion, widget.color, widget.count), child: const SizedBox.expand()),
  ));
}

class _FieldPainter extends CustomPainter {
  _FieldPainter(this.motion, this.color, this.count) : super(repaint: motion);
  final Animation<double> motion;
  final Color color;
  final int count;
  @override void paint(Canvas canvas, Size size) {
    final random = math.Random(17);
    final paint = Paint();
    for (var i=0; i<count; i++) {
      final x=random.nextDouble(); final y=random.nextDouble(); final radius=2+random.nextDouble()*3;
      final phase=random.nextDouble()*math.pi*2;
      final t=motion.value;
      final px=(x*size.width+math.sin(t*math.pi*2+phase)*12).clamp(0.0,size.width).toDouble();
      final py=((y+t*.18)%1)*size.height;
      final opacity=.22+.28*(.5+.5*math.sin(t*math.pi*2+phase));
      paint.color=color.withValues(alpha:opacity);
      canvas.save(); canvas.translate(px,py); canvas.rotate(phase+t*math.pi*2);
      if (i%3==0) {
        canvas.drawCircle(Offset.zero, radius*.55, paint);
        canvas.drawRect(Rect.fromCenter(center:Offset.zero,width:radius*2.5,height:1),paint);
        canvas.drawRect(Rect.fromCenter(center:Offset.zero,width:1,height:radius*2.5),paint);
      } else {
        canvas.drawOval(Rect.fromCenter(center:Offset.zero,width:radius*2,height:radius),paint);
      }
      canvas.restore();
    }
  }
  @override bool shouldRepaint(covariant _FieldPainter old) => old.color != color || old.count != count;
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
