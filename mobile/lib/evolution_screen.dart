import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'parallax_background.dart';
import 'app_theme.dart';
import 'effects.dart';
import 'model.dart';
import 'ornate_ui.dart';
import 'pet_rarity.dart';

class EvolutionScreen extends StatefulWidget {
  const EvolutionScreen({super.key,required this.state,required this.play});
  final ValleyState state;
  final void Function(String) play;
  @override State<EvolutionScreen> createState()=>_EvolutionScreenState();
}
class _EvolutionScreenState extends State<EvolutionScreen> with SingleTickerProviderStateMixin {
  late int preview;
  late final AnimationController celebration;
  bool celebrating=false;
  int celebrationStage=0;
  @override void initState(){
    super.initState();preview=widget.state.stage;
    celebration=AnimationController(vsync:this,duration:const Duration(milliseconds:2200))
      ..addStatusListener((status) {
        if(status==AnimationStatus.completed && mounted) setState(()=>celebrating=false);
      });
  }
  @override void dispose(){celebration.dispose();super.dispose();}
  void evolve() {
    final s=widget.state;
    if(!s.evolveActivePet()) return;
    final stage=s.unlockedStage;
    setState(() {preview=stage;celebrationStage=stage;celebrating=s.particles && !(MediaQuery.maybeOf(context)?.disableAnimations ?? false);});
    if(celebrating) {celebration.forward(from:0);} else {celebration.stop();}
    if(s.sound) widget.play('evolution_stage${stage.clamp(1,2)}');
  }
  @override Widget build(BuildContext context)=>AnimatedBuilder(animation:widget.state,builder:(context,_){
    final s=widget.state;final pet=s.pet;final stage=s.unlockedStage;
    final next=s.nextEvolutionLevel;final level=s.petData(s.activePet)['level'] as int? ?? 1;
    final stones=s.inventory['evolutionStone'] ?? 0;
    return Scaffold(body:Stack(fit:StackFit.expand,children:[
      ParallaxBackground(asset:'assets/backgrounds/collection_art.jpg',enabled:s.backgroundMotion),
      const ColoredBox(color:Color(0xaa1c1035)),
      if(s.particles && !(MediaQuery.maybeOf(context)?.disableAnimations ?? false)) const SparkleField(count:12,color:Color(0xffe4caff)),
      SafeArea(child:Padding(padding:const EdgeInsets.all(12),child:Column(children:[
        Row(children:[IconButton(tooltip:'Назад',onPressed:()=>Navigator.pop(context),icon:const Icon(Icons.arrow_back)),const Text('ЭВОЛЮЦИЯ',style:TextStyle(fontSize:20,fontWeight:FontWeight.w900,letterSpacing:1)),const Spacer(),Text('Камни: $stones',style:const TextStyle(color:ValleyColors.gold))]),
        Expanded(child:Row(children:[
          Expanded(child:SingleChildScrollView(child:Container(padding:const EdgeInsets.all(16),decoration:BoxDecoration(color:const Color(0xd52a1943),borderRadius:BorderRadius.circular(20),border:Border.all(color:ValleyColors.border)),child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
            Text(pet.name,style:const TextStyle(fontSize:23,fontWeight:FontWeight.bold,color:Colors.white)),
            Text('${rarityNames[pet.rarity]} · уровень $level / 99',style:const TextStyle(color:ValleyColors.gold)),const SizedBox(height:12),
            Text('Открытая форма: ${stage+1} / ${pet.formCount}'),const SizedBox(height:8),
            Text(petFormNames[preview],key:const ValueKey('evolution-form-name'),style:TextStyle(color:petRarityColor(pet.rarity),fontWeight:FontWeight.bold)),
            Text(preview<=stage?petFormDescriptions[preview]:'Эта форма пока не открыта.',style:const TextStyle(color:ValleyColors.muted,fontSize:12)),const SizedBox(height:8),
            Text(next==null?'Все доступные формы открыты.':'Следующая форма: уровень $next и 1 камень эволюции.'),
            if(next!=null) ...[const SizedBox(height:12),OrnateButton(key:const ValueKey('evolve-action'),label:'Эволюция',enabled:level>=next && stones>0,onTap:evolve)],
            const SizedBox(height:8),const Text('Стрелками можно посмотреть все формы и выбрать открытую.',style:TextStyle(color:ValleyColors.muted,fontSize:12)),
            if(preview<=stage) ...[const SizedBox(height:8),OrnateButton(key:const ValueKey('choose-appearance'),label:preview==s.stage?'Выбрана':'Выбрать форму',enabled:preview!=s.stage,onTap:()=>s.selectAppearance(preview))],
          ])))),
          Expanded(child:Column(children:[Expanded(child:Stack(alignment:Alignment.center,children:[
            if(s.particles && preview>0 && !(MediaQuery.maybeOf(context)?.disableAnimations ?? false)) EvolutionHalo(stage:preview),
            if(celebrating && s.particles && !(MediaQuery.maybeOf(context)?.disableAnimations ?? false))
              Positioned.fill(child:ClipRect(child:IgnorePointer(child:RepaintBoundary(child:CustomPaint(key:const ValueKey('evolution-celebration-back'),painter:_EvolutionLightPainter(celebration,celebrationStage,petRarityColor(pet.rarity),back:true)))))),
            AnimatedBuilder(animation:celebration,builder:(context,child) {
              final reaction=celebrating && s.particles && !(MediaQuery.maybeOf(context)?.disableAnimations ?? false) ? math.sin(math.pi*celebration.value)*math.sin(math.pi*celebration.value*3)*.035 : 0.0;
              return Transform.rotate(angle:reaction,child:child);
            },child:AnimatedSwitcher(duration:const Duration(milliseconds:500),child:Image.asset(pet.image(preview),key:ValueKey('${pet.id}-$preview'),fit:BoxFit.contain,height:double.infinity))),
            if(celebrating && s.particles && !(MediaQuery.maybeOf(context)?.disableAnimations ?? false))
              Positioned.fill(child:ClipRect(child:IgnorePointer(child:CustomPaint(key:const ValueKey('evolution-celebration'),painter:_EvolutionLightPainter(celebration,celebrationStage,petRarityColor(pet.rarity),back:false))))),
          ])),Row(mainAxisAlignment:MainAxisAlignment.center,children:[IconButton(tooltip:'Предыдущая форма',onPressed:preview>0?()=>setState(()=>preview--):null,icon:const Icon(Icons.chevron_left)),Text('Форма ${preview+1}${preview>stage?' · ещё не открыта':''}'),IconButton(tooltip:'Следующая форма',onPressed:preview<pet.formCount-1?()=>setState(()=>preview++):null,icon:const Icon(Icons.chevron_right))])])),
        ])),
      ]))),
    ]));
  });
}

/// Two non-interactive planes share one finite animation: aura behind the pet,
/// small sparks in front. Neither is a full-screen flash.
class _EvolutionLightPainter extends CustomPainter {
  _EvolutionLightPainter(this.motion,this.stage,this.color,{required this.back}):super(repaint:motion);
  final Animation<double> motion;
  final int stage;
  final Color color;
  final bool back;
  @override void paint(Canvas canvas,Size size) {
    final t=motion.value;
    final opacity=math.sin(math.pi*t);
    if(opacity<=0) return;
    final center=Offset(size.width*.5,size.height*.5);
    final radius=size.shortestSide*(.32+.10*t);
    if(back) {
      canvas.drawCircle(center,radius,Paint()..shader=RadialGradient(colors:[
        color.withValues(alpha:opacity*.20),color.withValues(alpha:opacity*.08),Colors.transparent,
      ]).createShader(Rect.fromCircle(center:center,radius:radius)));
      final ring=Paint()..color=color.withValues(alpha:opacity*.42)
        ..style=PaintingStyle.stroke..strokeWidth=stage>1?2.4:1.5;
      canvas.save();canvas.translate(center.dx,center.dy);canvas.rotate(t*.35);
      canvas.drawOval(Rect.fromCenter(center:Offset.zero,width:radius*1.65,height:radius*.95),ring);
      canvas.rotate(-.7-t*.7);
      canvas.drawOval(Rect.fromCenter(center:Offset.zero,width:radius*1.22,height:radius*1.7),
        Paint()..color=color.withValues(alpha:opacity*.22)..style=PaintingStyle.stroke..strokeWidth=1);
      canvas.restore();
      return;
    }
    final count=stage>1?12:8;
    for(var i=0;i<count;i++) {
      final angle=2*math.pi*i/count+t*.5;
      final distance=radius*(.52+.30*t+(i%3)*.07);
      final point=center+Offset(math.cos(angle)*distance,math.sin(angle)*distance);
      final r=(2.0+(i%3))*opacity;
      final path=Path()..moveTo(point.dx,point.dy-r*1.7)..lineTo(point.dx+r,point.dy)
        ..lineTo(point.dx,point.dy+r*1.7)..lineTo(point.dx-r,point.dy)..close();
      canvas.drawPath(path,Paint()..color=Color.lerp(color,Colors.white,.45)!.withValues(alpha:opacity*.75));
    }
  }
  @override bool shouldRepaint(covariant _EvolutionLightPainter old)=>old.stage!=stage || old.motion!=motion || old.color!=color || old.back!=back;
}
