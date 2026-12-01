import 'dart:async';
import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'app_theme.dart';
import 'effects.dart';
import 'games.dart';
import 'model.dart';

/// A full-screen illustrated scene. Text and controls remain real widgets,
/// rather than being baked into the artwork.
class FeatureScene extends StatelessWidget {
  const FeatureScene({super.key,required this.art,required this.title,required this.child,required this.particles,required this.trailing,this.heroAsset});
  final String art, title;
  final Widget child, trailing;
  final bool particles;
  final String? heroAsset;
  @override Widget build(BuildContext context)=>Scaffold(body:Stack(fit:StackFit.expand,children:[
    Image.asset(art,fit:BoxFit.cover,alignment:Alignment.centerRight),
    Container(decoration:const BoxDecoration(gradient:LinearGradient(begin:Alignment.centerLeft,end:Alignment.centerRight,stops:[0,.48,1],colors:[Color(0xf0211237),Color(0xb6201237),Color(0x33140b2b)]))),
    // Use the actual game sprite rather than painting a different pet or egg
    // into the art; it follows the player's current selection/progress.
    if(heroAsset!=null) LayoutBuilder(builder:(context,box) {
      if(box.maxWidth<600 || box.maxHeight<220) return const SizedBox.shrink();
      return Align(alignment:const Alignment(.68,.65),child:IgnorePointer(child:ExcludeSemantics(child:SizedBox(
        width:box.maxWidth*.32,height:box.maxHeight*.57,
        child:Image.asset(heroAsset!,fit:BoxFit.contain,filterQuality:FilterQuality.high),
      ))));
    }),
    if(particles) const SparkleField(count:12,color:Color(0xffffe8bb)),
    SafeArea(child:Padding(padding:const EdgeInsets.symmetric(horizontal:16,vertical:8),child:Column(children:[
      Row(children:[_SceneBack(),const SizedBox(width:10),Expanded(child:Text(title,overflow:TextOverflow.ellipsis,style:const TextStyle(color:Colors.white,fontSize:17,fontWeight:FontWeight.w700,letterSpacing:.4,shadows:[Shadow(blurRadius:8,color:Colors.black)]))),trailing]),
      const SizedBox(height:4),
      Expanded(child:LayoutBuilder(builder:(context,box)=>Align(alignment:Alignment.centerLeft,child:SizedBox(width:math.min(box.maxWidth,math.max(300.0,box.maxWidth*.52)),height:box.maxHeight,child:SingleChildScrollView(padding:const EdgeInsets.only(top:6,bottom:12,right:8),child:child))))),
    ]))),
  ]));
}

class _SceneBack extends StatelessWidget {
  @override Widget build(BuildContext context)=>Material(color:const Color(0xcc21142e),shape:const CircleBorder(side:BorderSide(color:Color(0xaaaed4d0))),child:IconButton(tooltip:'Назад',onPressed:()=>Navigator.pop(context),icon:const Icon(Icons.arrow_back,color:Colors.white),constraints:const BoxConstraints(minWidth:44,minHeight:44)));
}

class _SceneBadge extends StatelessWidget {
  const _SceneBadge(this.text,{this.color=const Color(0xffb7e5de)});
  final String text; final Color color;
  @override Widget build(BuildContext context)=>Container(padding:const EdgeInsets.symmetric(horizontal:10,vertical:5),decoration:BoxDecoration(color:const Color(0xbb211532),borderRadius:BorderRadius.circular(20),border:Border.all(color:color.withValues(alpha:.7))),child:Text(text,style:TextStyle(color:color,fontSize:11,fontWeight:FontWeight.bold)));
}

class _SceneAction extends StatelessWidget {
  const _SceneAction({required this.label,required this.onPressed,this.secondary=false,this.keyValue});
  final String label;final VoidCallback? onPressed;final bool secondary;final Key? keyValue;
  @override Widget build(BuildContext context)=>Material(color:Colors.transparent,child:InkWell(key:keyValue,onTap:onPressed,borderRadius:BorderRadius.circular(12),child:Ink(
    padding:const EdgeInsets.symmetric(horizontal:16,vertical:12),
    decoration:BoxDecoration(gradient:LinearGradient(colors:onPressed==null?[const Color(0xff51465d),const Color(0xff51465d)]:secondary?[const Color(0xee504064),const Color(0xee30233e)]:[const Color(0xffffe8aa),const Color(0xffdfb466)]),borderRadius:BorderRadius.circular(12),border:Border.all(color:secondary?const Color(0xffb5a0cf):const Color(0xfff8e3b0)),boxShadow:onPressed==null?[]:const [BoxShadow(color:Color(0x55390e48),blurRadius:10,offset:Offset(0,3))]),
    child:Text(label,textAlign:TextAlign.center,style:TextStyle(color:onPressed==null?const Color(0xffc4b9cd):secondary?Colors.white:const Color(0xff382346),fontWeight:FontWeight.w800,fontSize:14)),
  )));
}

class FestivalScreen extends StatefulWidget {
  const FestivalScreen({super.key,required this.state,required this.play,required this.onGames,this.now});
  final ValleyState state; final void Function(String) play; final VoidCallback onGames;
  final DateTime Function()? now;
  @override State<FestivalScreen> createState()=>_FestivalScreenState();
}
class _FestivalScreenState extends State<FestivalScreen> {
  Timer? clock;
  DateTime get now=>widget.now?.call() ?? DateTime.now();
  @override void initState(){super.initState();clock=Timer.periodic(const Duration(seconds:30),(_){if(mounted)setState((){});});}
  @override void dispose(){clock?.cancel();super.dispose();}
  @override Widget build(BuildContext context)=>AnimatedBuilder(animation:widget.state,builder:(context,_){
    final time=now;final festival=FestivalWindow(time);final count=math.min(3,widget.state.festivalGames(time));final claimed=widget.state.festivalClaimed==festival.key;
    return FeatureScene(art:'assets/backgrounds/festival_scene.jpg',heroAsset:widget.state.pet.image(widget.state.stage),title:'СОБЫТИЯ',particles:widget.state.particles,trailing:_SceneBadge(festival.active?'ИДЁТ СЕЙЧАС':'ОЖИДАНИЕ'),child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
      const _SceneBadge('✦  ЛУННЫЙ ФЕСТИВАЛЬ',color:Color(0xffffdfa0)),const SizedBox(height:8),
      const Text('Огни\nлунной долины',style:TextStyle(color:Colors.white,fontSize:27,height:1.04,fontWeight:FontWeight.w900,shadows:[Shadow(color:Color(0xbb180b31),blurRadius:10)])),
      const SizedBox(height:6),
      Text(festival.active?'Собирай лунные искры вместе с духами.':'Фестиваль завершён. Духи готовят новую встречу.',style:const TextStyle(color:Color(0xfff1e9f7),fontSize:13)),
      const SizedBox(height:7),Text('${festival.active?'До конца':'Следующий фестиваль через'} · ${festivalCountdown(festival.deadline.difference(time))}',style:const TextStyle(color:Color(0xffffdda1),fontSize:12,fontWeight:FontWeight.bold)),
      const SizedBox(height:10),
      Container(padding:const EdgeInsets.all(11),decoration:BoxDecoration(color:const Color(0xc72a1c43),borderRadius:BorderRadius.circular(14),border:Border.all(color:const Color(0x99c3a4db))),child:Column(crossAxisAlignment:CrossAxisAlignment.stretch,children:[
        Row(children:[const Text('✧',style:TextStyle(color:Color(0xffffdf9b),fontSize:22)),const SizedBox(width:8),const Expanded(child:Text('Лунные искры',style:TextStyle(fontWeight:FontWeight.bold,color:Colors.white))),Text('$count / 3',style:const TextStyle(color:Color(0xffffdfa0),fontWeight:FontWeight.bold))]),
        const Text('Пройди 3 тренировки во время фестиваля',style:TextStyle(color:Color(0xffe1d6ea),fontSize:12)),const SizedBox(height:6),
        ClipRRect(borderRadius:BorderRadius.circular(5),child:LinearProgressIndicator(value:count/3,minHeight:5,color:const Color(0xffeacb80),backgroundColor:const Color(0xff645171))),
        const SizedBox(height:8),Text(claimed?'Награда получена':'Награда · 20 кристаллов',style:const TextStyle(color:Color(0xffffe3aa),fontSize:12)),
      ])),
      const SizedBox(height:9),Wrap(spacing:8,runSpacing:8,children:[
        _SceneAction(label:'К тренировкам',onPressed:widget.onGames,secondary:true,keyValue:const ValueKey('festival-games')),
        if(!claimed) _SceneAction(label:'Забрать · 20 ♦',onPressed:festival.active && count>=3 ? (){if(widget.state.claimFestival(now))widget.play('reward');}:null,keyValue:const ValueKey('festival-claim')),
      ]),
    ]));
  });
}

class SummonScreen extends StatelessWidget {
  const SummonScreen({super.key,required this.state,required this.play});
  final ValleyState state; final void Function(String) play;
  void rules(BuildContext context)=>showDialog<void>(context:context,builder:(_)=>ValleyDialog(title:'Как пробудить яйцо',child:Column(crossAxisAlignment:CrossAxisAlignment.stretch,children:[
    const Text('Один тап или свайп — один удар. На пороге яйцо улучшится с указанным шансом или вылупится питомец текущей редкости.'),const SizedBox(height:10),
    for(var i=0;i<eggSkins.length;i++) Padding(padding:const EdgeInsets.symmetric(vertical:5),child:Row(children:[Image.asset('assets/pets/egg_${eggSkins[i]}_stage1.png',width:38,height:38,fit:BoxFit.contain),const SizedBox(width:10),Expanded(child:Text('${rarityNames[eggRarities[i]]} · ${eggActions[i]} ударов')),Text(i==4?'Финал':'${eggChances[i]}% выше',style:const TextStyle(color:ValleyColors.gold))])),
  ])));
  @override Widget build(BuildContext context)=>AnimatedBuilder(animation:state,builder:(context,_){
    final tier=state.tier;
    return FeatureScene(art:'assets/backgrounds/summon_scene.jpg',heroAsset:state.eggImage,title:'ПРИЗЫВ',particles:state.particles,trailing:_SceneBadge('♦  ${state.gems}',color:const Color(0xffffdfa0)),child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
      const _SceneBadge('✦  ПРОБУЖДЕНИЕ ДУХА',color:Color(0xffc5eff0)),const SizedBox(height:8),
      const Text('История\nначинается здесь',style:TextStyle(color:Colors.white,fontSize:27,height:1.04,fontWeight:FontWeight.w900,shadows:[Shadow(color:Color(0xbb180b31),blurRadius:10)])),
      const SizedBox(height:7),const Text('Прикоснись к яйцу — и узнай, какой дух ждёт тебя в долине.',style:TextStyle(color:Color(0xffede6f5),fontSize:13)),
      const SizedBox(height:10),Container(padding:const EdgeInsets.all(10),decoration:BoxDecoration(color:const Color(0xcc271a40),borderRadius:BorderRadius.circular(14),border:Border.all(color:const Color(0x99bda1dd))),child:Row(children:[
        Image.asset(state.eggImage,width:54,height:54,fit:BoxFit.contain),const SizedBox(width:10),Expanded(child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[Text('${rarityNames[eggRarities[tier]]} · ${state.eggs} в запасе',style:const TextStyle(color:Colors.white,fontWeight:FontWeight.bold)),const SizedBox(height:4),Text('${state.hits} / ${eggActions[tier]} ударов · шанс улучшения ${eggChances[tier]}%',style:const TextStyle(color:Color(0xffd9cde4),fontSize:11)),const SizedBox(height:6),ClipRRect(borderRadius:BorderRadius.circular(5),child:LinearProgressIndicator(value:state.hits/eggActions[tier],minHeight:5,color:const Color(0xffe8c76b),backgroundColor:const Color(0xff685878)))])),
      ])),
      const SizedBox(height:10),Wrap(spacing:8,runSpacing:8,children:[
        _SceneAction(label:'Купить яйцо · 60 ♦',keyValue:const ValueKey('summon-buy'),onPressed:(){if(state.buyEgg()){play('correct');}else{play('error');ScaffoldMessenger.of(context).showSnackBar(SnackBar(content:const Text('Нужно 60 кристаллов',style:TextStyle(color:ValleyColors.text)),behavior:SnackBarBehavior.floating,backgroundColor:ValleyColors.panelTop,shape:RoundedRectangleBorder(borderRadius:BorderRadius.circular(14),side:const BorderSide(color:ValleyColors.border))));}}),
        if(state.eggs>0) _SceneAction(label:'Начать открытие',keyValue:const ValueKey('summon-open'),onPressed:(){play('ui_open');Navigator.push(context,MaterialPageRoute<void>(builder:(_)=>EggScreen(s:state,play:play)));},secondary:true),
        _SceneAction(label:'Правила',onPressed:()=>rules(context),secondary:true),
      ]),
    ]));
  });
}
