import 'dart:async';
import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'app_theme.dart';
import 'effects.dart';
import 'games.dart';
import 'model.dart';
import 'ornate_ui.dart';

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
      const SizedBox(height:9),
      Container(padding:const EdgeInsets.all(10),decoration:BoxDecoration(color:const Color(0xcc271a40),borderRadius:BorderRadius.circular(12)),child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
        Text('✦ Звёздная неделя · ${math.min(5,widget.state.weeklyGames(time))} / 5',style:const TextStyle(color:Colors.white,fontWeight:FontWeight.bold)),
        const Text('5 тренировок до понедельника · 25 ♦ и камень эволюции',style:TextStyle(color:Color(0xffffdfa0),fontSize:12)),
        if(widget.state.weeklyRewardReady(time)) _SceneAction(label:'Забрать награду',keyValue:const ValueKey('weekly-claim'),onPressed:(){if(widget.state.claimWeekly(now))widget.play('reward');}),
      ])),
      const SizedBox(height:9),Wrap(spacing:8,runSpacing:8,children:[
        _SceneAction(label:'К тренировкам',onPressed:widget.onGames,secondary:true,keyValue:const ValueKey('festival-games')),
        if(!claimed) _SceneAction(label:'Забрать · 20 ♦',onPressed:festival.active && count>=3 ? (){if(widget.state.claimFestival(now))widget.play('reward');}:null,keyValue:const ValueKey('festival-claim')),
      ]),
    ]));
  });
}

class SummonScreen extends StatefulWidget {
  const SummonScreen({super.key,required this.state,required this.play,this.now});
  final ValleyState state; final void Function(String) play; final DateTime Function()? now;
  @override State<SummonScreen> createState()=>_SummonScreenState();
}
class _SummonScreenState extends State<SummonScreen> {
  // Two permanent classic illustrations share the same unbiased pool.
  // The third selection is a separate weekly featured pool.
  int selected=0; Timer? clock;
  ValleyState get state=>widget.state;
  DateTime get now=>widget.now?.call() ?? DateTime.now();
  @override void initState(){super.initState();clock=Timer.periodic(const Duration(seconds:30),(_){if(mounted)setState((){});});}
  @override void dispose(){clock?.cancel();super.dispose();}
  void rules()=>showDialog<void>(context:context,builder:(_)=>ValleyDialog(title:'Как пробудить яйцо',child:Column(crossAxisAlignment:CrossAxisAlignment.stretch,children:[
    const Text('Кицунэ и Фенрир — два постоянных классических баннера с одинаковым пулом. В событийном баннере герой меняется каждый понедельник.'),const SizedBox(height:8),
    const Text('Если в событии выпала мифическая редкость, вероятность героя недели — 50%, остальные 50% делятся между другими мифическими духами. Общие шансы улучшения яйца не меняются.'),const SizedBox(height:8),
    const Text('×1 и ×5 запускают отдельные ритуалы. Недостающие яйца покупаются только после подтверждения. Очередь и выбранный герой сохраняются при выходе.'),
    for(var i=0;i<eggSkins.length;i++) Padding(padding:const EdgeInsets.symmetric(vertical:5),child:Row(children:[Image.asset('assets/pets/egg_${eggSkins[i]}_stage1.png',width:38,height:38,fit:BoxFit.contain),const SizedBox(width:10),Expanded(child:Text('${rarityNames[eggRarities[i]]} · ${eggActions[i]} ударов')),Text(i==4?'Финал':'${eggChances[i]}% выше',style:const TextStyle(color:ValleyColors.gold))])),
  ])));
  void history()=>showDialog<void>(context:context,builder:(_)=>ValleyDialog(title:'История призыва',child:state.summonHistory.isEmpty?const Text('Здесь появятся последние призывы.'):Column(children:[
    for(final h in state.summonHistory) Builder(builder:(context){
      final id=h['pet'] as String? ?? '';final found=pets.where((p)=>p.id==id);final name=found.isEmpty?'Удалённый дух':found.first.name;
      final time=DateTime.tryParse(h['time'] as String? ?? '');
      return ListTile(leading:found.isEmpty?const Icon(Icons.auto_awesome):Image.asset(found.first.image(),width:45,height:45,fit:BoxFit.contain),title:Text(name),subtitle:Text('${h['banner']==''?'Классический':'Событие'} · ${time==null?'':time.toString().substring(0,16)}'),trailing:Text(h['isNew']==true?'Новый':'+${h['gems']} алмазов'));
    }),
  ])));
  void notify(String text)=>ScaffoldMessenger.of(context).showSnackBar(SnackBar(content:Text(text),backgroundColor:ValleyColors.panelTop));
  Future<bool> confirmPurchase(int count,int missing) async {
    final cost=missing*eggPrice;
    return await showDialog<bool>(context:context,builder:(dialogContext)=>AnimatedBuilder(animation:state,builder:(context,_){
      final affordable=state.gems>=cost;
      return ValleyDialog(title:'Пробудить духов?',child:Column(mainAxisSize:MainAxisSize.min,children:[
        Row(mainAxisAlignment:MainAxisAlignment.center,children:[Image.asset('assets/pets/egg_silver_stage1.png',width:76,height:76,fit:BoxFit.contain),const SizedBox(width:12),Flexible(child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
          Text('Для призыва ×$count не хватает яиц: $missing',style:const TextStyle(fontWeight:FontWeight.bold,fontSize:16)),
          const SizedBox(height:5),Row(mainAxisSize:MainAxisSize.min,children:[const Text('Стоимость: '),const DiamondIcon(size:22),Text(' $cost',style:const TextStyle(fontWeight:FontWeight.bold))]),
          Text('В наличии: ${state.eggs} яиц · ${state.gems} алмазов',style:const TextStyle(color:ValleyColors.muted,fontSize:12)),
        ]))]),
        if(!affordable) const Padding(padding:EdgeInsets.all(8),child:Text('Недостаточно алмазов',style:TextStyle(color:Color(0xffffa8c0)))),
        const SizedBox(height:10),Wrap(alignment:WrapAlignment.center,spacing:8,runSpacing:6,children:[
          OrnateButton(key:const ValueKey('summon-cancel-purchase'),label:'Отмена',width:135,onTap:()=>Navigator.pop(dialogContext,false)),
          OrnateButton(key:const ValueKey('summon-confirm-purchase'),label:'Купить и призвать',width:175,icon:const DiamondIcon(size:19),enabled:affordable,onTap:()=>Navigator.pop(dialogContext,true)),
        ]),
      ]));
    })) ?? false;
  }
  Future<void> start(int count) async {
    if(state.summonRemaining>0) {Navigator.push(context,MaterialPageRoute<void>(builder:(_)=>EggScreen(s:state,play:widget.play)));return;}
    final featured=selected==2?weeklyFeaturedPet(now):'';
    if(!state.canSelectSummonBatch(count,featured:featured)){notify('Сначала заверши начатое яйцо на классическом баннере.');return;}
    var started=false;
    if(state.eggs<count){
      final missing=count-state.eggs;
      final accepted=await confirmPurchase(count,missing);
      if(!mounted || !accepted)return;
      started=state.purchaseMissingAndStartSummon(count,featured:featured,expectedMissing:missing);
    } else {started=state.startSummonBatch(count,featured:featured);}
    if(!started){notify('Запас изменился. Проверь яйца и алмазы и попробуй снова.');return;}
    widget.play('ui_open');
    if(mounted) Navigator.push(context,MaterialPageRoute<void>(builder:(_)=>EggScreen(s:state,play:widget.play)));
  }
  Widget selector({required Key key,required String title,required String image,required int index})=>Semantics(button:true,selected:selected==index,label:title,child:GestureDetector(key:key,onTap:()=>setState(()=>selected=index),child:Container(
    height:49,clipBehavior:Clip.antiAlias,decoration:BoxDecoration(borderRadius:BorderRadius.circular(12),border:Border.all(color:selected==index?const Color(0xffffd7a5):const Color(0xffa594db),width:selected==index?2:1),boxShadow:selected==index?const [BoxShadow(color:Color(0x88ee8cff),blurRadius:8)]:[]),
    child:Stack(fit:StackFit.expand,children:[Image.asset(image,fit:BoxFit.cover,alignment:Alignment.centerRight),Container(decoration:const BoxDecoration(gradient:LinearGradient(colors:[Color(0xee25163f),Color(0x5525163f),Colors.transparent]))),Align(alignment:Alignment.bottomLeft,child:Padding(padding:const EdgeInsets.all(4),child:Text(title,maxLines:2,overflow:TextOverflow.ellipsis,style:const TextStyle(color:Colors.white,fontSize:10,fontWeight:FontWeight.bold,shadows:[Shadow(color:Colors.black,blurRadius:4)]))))]),
  )));
  Widget resources()=>Container(key:const ValueKey('summon-resources'),padding:const EdgeInsets.symmetric(horizontal:10,vertical:5),decoration:BoxDecoration(color:const Color(0xb62a184d),borderRadius:BorderRadius.circular(22),border:Border.all(color:const Color(0xffae8fdc))),child:Row(mainAxisSize:MainAxisSize.min,children:[
    Image.asset('assets/pets/egg_silver_stage1.png',width:25,height:25,fit:BoxFit.contain),Text(' ${state.eggs}',style:const TextStyle(fontWeight:FontWeight.bold)),
    Container(height:22,width:1,margin:const EdgeInsets.symmetric(horizontal:8),color:const Color(0xffa88acf)),
    const DiamondIcon(size:26),Text(' ${state.gems}',style:const TextStyle(fontWeight:FontWeight.bold)),
  ]));
  @override Widget build(BuildContext context)=>AnimatedBuilder(animation:state,builder:(context,_){
    final featured=weeklyFeaturedPet(now);final name=pets.firstWhere((p)=>p.id==featured).name;
    final art='assets/backgrounds/${selected==0?'kitsune':selected==1?'fenrir':featured}_banner.jpg';
    return Scaffold(body:Stack(fit:StackFit.expand,children:[
      Image.asset('assets/backgrounds/summon_hall.jpg',fit:BoxFit.cover),Container(color:const Color(0x44201440)),
      if(state.particles) const SparkleField(count:10,color:Color(0xffe8dcff)),
      SafeArea(child:LayoutBuilder(builder:(context,box){
        final h=math.max(320.0,box.maxHeight);final w=box.maxWidth;
        final side=math.max(100.0,math.min(150.0,w*.20));
        final buttonWidth=math.max(82.0,math.min(145.0,(w-42)/4));
        return SingleChildScrollView(child:ConstrainedBox(constraints:BoxConstraints(minHeight:box.maxHeight),child:SizedBox(height:h,child:Padding(padding:const EdgeInsets.symmetric(horizontal:10,vertical:4),child:Column(children:[
          Row(crossAxisAlignment:CrossAxisAlignment.center,children:[
            Expanded(child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[const Text('✦  Призыв',maxLines:1,style:TextStyle(color:Colors.white,fontSize:21,fontWeight:FontWeight.w900,shadows:[Shadow(color:Colors.black,blurRadius:8)])),Text(selected==2?'Событие':'Классический',style:const TextStyle(color:Color(0xfff0d5ff),fontSize:11,fontWeight:FontWeight.bold))])),
            resources(),const SizedBox(width:8),
            Semantics(button:true,label:'Закрыть',child:GestureDetector(key:const ValueKey('summon-close'),onTap:()=>Navigator.pop(context),child:Container(width:42,height:42,decoration:BoxDecoration(shape:BoxShape.circle,gradient:const RadialGradient(colors:[Color(0xffa76fdb),Color(0xff342052)]),border:Border.all(color:const Color(0xffe4c3ff)),boxShadow:const [BoxShadow(color:Color(0x77bc82ef),blurRadius:6)]),child:const Icon(Icons.close,color:Colors.white,size:24)))),
          ]),
          const SizedBox(height:6),
          Expanded(child:Row(children:[
            SizedBox(width:side,child:Column(mainAxisAlignment:MainAxisAlignment.center,children:[
              selector(key:const ValueKey('banner-classic'),title:'Кицунэ',image:'assets/backgrounds/kitsune_banner.jpg',index:0),const SizedBox(height:5),
              selector(key:const ValueKey('banner-fenrir'),title:'Фенрир',image:'assets/backgrounds/fenrir_banner.jpg',index:1),const SizedBox(height:5),
              selector(key:const ValueKey('banner-special'),title:'Событие · $name',image:'assets/backgrounds/${featured}_banner.jpg',index:2),
            ])),
            const SizedBox(width:10),
            Expanded(child:Center(child:AspectRatio(aspectRatio:2.2,child:Container(decoration:BoxDecoration(borderRadius:BorderRadius.circular(17),border:Border.all(color:const Color(0xffe8c8fa),width:2),boxShadow:const [BoxShadow(color:Color(0x88a858e5),blurRadius:10)]),clipBehavior:Clip.antiAlias,child:Stack(fit:StackFit.expand,children:[
              Image.asset(art,key:const ValueKey('summon-banner-art'),fit:BoxFit.fill),
              if(selected==2) Positioned(top:5,right:5,child:Container(key:const ValueKey('banner-countdown'),padding:const EdgeInsets.symmetric(horizontal:8,vertical:4),decoration:BoxDecoration(color:const Color(0xd52b1747),borderRadius:BorderRadius.circular(12),border:Border.all(color:const Color(0xffd5b4e9))),child:Text('Смена через ${festivalCountdown(nextBannerChange(now).difference(now))}',style:const TextStyle(color:Colors.white,fontSize:10,fontWeight:FontWeight.bold)))),
            ]))))),
          ])),
          if(state.summonRemaining>0) Text('Осталось ${state.summonRemaining} · ${state.summonFeatured.isEmpty?'классический':pets.firstWhere((p)=>p.id==state.summonFeatured).name} · баннер закреплён',maxLines:1,overflow:TextOverflow.ellipsis,style:const TextStyle(color:Colors.white,fontSize:10,fontWeight:FontWeight.bold)),
          Row(children:[
            OrnateButton(key:const ValueKey('summon-history'),label:'История',width:buttonWidth,height:46,onTap:history),
            OrnateButton(key:const ValueKey('summon-rules'),label:'Правила',width:buttonWidth,height:46,onTap:rules),
            const Spacer(),
            OrnateButton(key:const ValueKey('summon-open'),label:state.summonRemaining>0?'Продолжить':'Призыв ×1',width:buttonWidth,height:46,icon:Image.asset('assets/pets/egg_silver_stage1.png',width:19,height:19),onTap:()=>start(1)),
            if(state.summonRemaining==0) OrnateButton(key:const ValueKey('summon-five'),label:'Призыв ×5',width:buttonWidth,height:46,icon:Image.asset('assets/pets/egg_silver_stage1.png',width:19,height:19),onTap:()=>start(5)),
          ]),
        ])))));
      })),
    ]));
  });
}
