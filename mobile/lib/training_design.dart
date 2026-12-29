import 'package:flutter/material.dart';
import 'app_theme.dart';
import 'effects.dart';
import 'parallax_background.dart';

/// A quiet palette separates challenges without changing their gameplay colours.
Color trainingAccent(String id) => switch(id) {
  'star_piano'=>const Color(0xffffd58c),
  'orbit'=>const Color(0xffb8b6ff),
  'echo'=>const Color(0xffa4dff2),
  'wind'=>const Color(0xffa2e8dd),
  'schulte'=>const Color(0xffffd59d),
  'stroop'=>const Color(0xffffbfcc),
  'gono'=>const Color(0xffa8e6d8),
  'shade'=>const Color(0xffd6baff),
  'crystal'=>const Color(0xffbaeeef),
  'fireflies'=>const Color(0xffffe6a1),
  'constellations'=>const Color(0xffb8d6ff),
  _=>ValleyColors.gold,
};

/// Shared, static illustrated stage. Decoration never intercepts gestures.
class TrainingStage extends StatelessWidget {
  const TrainingStage({super.key,required this.child,required this.accent,required this.particles,required this.backgroundMotion,this.art='assets/backgrounds/training_stage.png'});
  final Widget child; final Color accent; final bool particles,backgroundMotion; final String art;
  @override Widget build(BuildContext context)=>Stack(fit:StackFit.expand,children:[
    ParallaxBackground(key:const ValueKey('training-stage-background'),asset:art,enabled:backgroundMotion),
    const IgnorePointer(child:DecoratedBox(decoration:BoxDecoration(gradient:LinearGradient(
      begin:Alignment.topCenter,end:Alignment.bottomCenter,colors:[Color(0x66130d29),Color(0x4d100d25),Color(0x88110b25)])))),
    if(particles) const IgnorePointer(child:SparkleField(color:Color(0xffded5ff),count:7)),
    SafeArea(child:Padding(padding:const EdgeInsets.symmetric(horizontal:12,vertical:8),child:Container(
      key:const ValueKey('training-stage-frame'),
      decoration:BoxDecoration(borderRadius:BorderRadius.circular(22),
        gradient:const LinearGradient(begin:Alignment.topLeft,end:Alignment.bottomRight,colors:[Color(0xa8211a3b),Color(0xba100f29)]),
        border:Border.all(color:accent.withValues(alpha:.46)),
        boxShadow:const [BoxShadow(color:Color(0x55070516),blurRadius:18,offset:Offset(0,5))]),
      child:ClipRRect(borderRadius:BorderRadius.circular(21),child:Padding(
        padding:const EdgeInsets.symmetric(horizontal:16,vertical:8),child:child)),
    ))),
  ]);
}

class TrainingHeader extends StatelessWidget {
  const TrainingHeader({super.key,required this.title,required this.accent,required this.status,required this.onBack});
  final String title,status;final Color accent;final VoidCallback onBack;
  @override Widget build(BuildContext context)=>Row(children:[
    TextButton.icon(onPressed:onBack,icon:const Icon(Icons.arrow_back,size:18),label:const Text('В долину')),
    const SizedBox(width:4),Expanded(child:Text(title,textAlign:TextAlign.center,maxLines:1,overflow:TextOverflow.ellipsis,
      style:TextStyle(fontSize:18,fontWeight:FontWeight.w800,letterSpacing:.2,color:accent))),
    const SizedBox(width:8),SizedBox(width:65,child:Text(status,textAlign:TextAlign.end,maxLines:1,
      style:const TextStyle(color:Color(0xfff4edff),fontWeight:FontWeight.w700,fontSize:12))),
  ]);
}

class TrainingEmblem extends StatelessWidget {
  const TrainingEmblem({super.key,required this.icon,required this.accent});
  final String icon;final Color accent;
  @override Widget build(BuildContext context)=>Container(width:62,height:62,alignment:Alignment.center,
    decoration:BoxDecoration(shape:BoxShape.circle,gradient:RadialGradient(colors:[accent.withValues(alpha:.36),const Color(0xff292043)]),
      border:Border.all(color:accent.withValues(alpha:.75)),boxShadow:[BoxShadow(color:accent.withValues(alpha:.20),blurRadius:20)]),
    child:Text(icon,style:TextStyle(fontSize:32,color:accent,shadows:[Shadow(color:accent.withValues(alpha:.5),blurRadius:10)])));
}
