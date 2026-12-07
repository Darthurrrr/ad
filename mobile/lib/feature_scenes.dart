import 'dart:async';
import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'parallax_background.dart';
import 'app_theme.dart';
import 'checkin_event_screen.dart';
import 'effects.dart';
import 'games.dart';
import 'model.dart';
import 'ornate_ui.dart';

/// Landscape banner area: 2:1. Artwork always scales without cropping or stretching.
const summonBannerAspectRatio = 2.0;

/// A full-screen illustrated scene. Text and controls remain real widgets,
/// rather than being baked into the artwork.
class FeatureScene extends StatelessWidget {
  const FeatureScene({super.key,required this.art,required this.title,required this.child,required this.particles,required this.trailing,this.heroAsset,this.backgroundMotion=true});
  final String art, title;
  final Widget child, trailing;
  final bool particles, backgroundMotion;
  final String? heroAsset;
  @override Widget build(BuildContext context)=>Scaffold(body:Stack(fit:StackFit.expand,children:[
    ParallaxBackground(asset:art,enabled:backgroundMotion,alignment:Alignment.centerRight),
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
  int selectedEvent=0;
  Timer? clock;
  DateTime get now=>widget.now?.call() ?? DateTime.now();
  @override void initState(){super.initState();clock=Timer.periodic(const Duration(seconds:30),(_){if(mounted)setState((){});});}
  @override void dispose(){clock?.cancel();super.dispose();}
  @override Widget build(BuildContext context)=>AnimatedBuilder(animation:widget.state,builder:(context,_){
    final time=now;final festival=FestivalWindow(time);final count=math.min(3,widget.state.festivalGames(time));final claimed=widget.state.festivalClaimed==festival.key;
    final weekly=math.min(5,widget.state.weeklyGames(time));
    if(selectedEvent==2) return CheckinEventScreen(state:widget.state,now:time,play:widget.play,onSelectEvent:(index)=>setState(()=>selectedEvent=index));
    return FeatureScene(backgroundMotion:widget.state.backgroundMotion,art:'assets/backgrounds/festival_scene.jpg',heroAsset:widget.state.pet.image(widget.state.stage),title:'СОБЫТИЯ',particles:widget.state.particles,trailing:_SceneBadge(selectedEvent==1?'ЕЖЕНЕДЕЛЬНО':festival.active?'ИДЁТ СЕЙЧАС':'ОЖИДАНИЕ'),child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
      Wrap(spacing:6,runSpacing:6,children:[
        for(final e in [(0,'Лунный фестиваль','assets/backgrounds/festival_scene.jpg'),(1,'Звёздная неделя','assets/backgrounds/training_art.jpg'),(2,'Семь подарков','assets/backgrounds/prologue_world.png')])
          Semantics(button:true,selected:selectedEvent==e.$1,label:e.$2,child:GestureDetector(key:ValueKey(e.$1==0?'event-festival':e.$1==1?'event-weekly':'event-checkin'),onTap:()=>setState(()=>selectedEvent=e.$1),child:SizedBox(width:145,height:68,child:RoundedGameFrame(radius:10,color:selectedEvent==e.$1?const Color(0xffffd99c):ValleyColors.border,borderWidth:selectedEvent==e.$1?2:1,child:Stack(fit:StackFit.expand,children:[
            Image.asset(e.$3,fit:BoxFit.cover),const DecoratedBox(decoration:BoxDecoration(gradient:LinearGradient(begin:Alignment.bottomCenter,end:Alignment.topCenter,colors:[Color(0xee170d2d),Color(0x33201437)]))),if(selectedEvent==e.$1) const Positioned(top:6,left:6,child:Icon(Icons.check_circle,color:Color(0xffffd99c),size:17)),Align(alignment:Alignment.bottomLeft,child:Padding(padding:const EdgeInsets.all(6),child:Text(e.$2,style:const TextStyle(color:Colors.white,fontSize:11,fontWeight:FontWeight.bold,shadows:[Shadow(color:Colors.black,blurRadius:4)])))),
            if(e.$1==2 && widget.state.canClaimCheckin(time)) const Positioned(right:5,top:4,child:CircleAvatar(radius:8,backgroundColor:Colors.red,child:Text('!',style:TextStyle(color:Colors.white,fontSize:11,fontWeight:FontWeight.bold)))),
          ]))))),
      ]),const SizedBox(height:8),
      if(selectedEvent==0) ...[
        const _SceneBadge('✦  ЛУННЫЙ ФЕСТИВАЛЬ',color:Color(0xffffdfa0)),const SizedBox(height:8),
        const Text('Огни лунной долины',style:TextStyle(color:Colors.white,fontSize:24,fontWeight:FontWeight.w900)),const SizedBox(height:6),
        Text(festival.active?'Собирай лунные искры вместе с духами.':'Фестиваль завершён. Духи готовят новую встречу.'),
        const SizedBox(height:7),Text('${festival.active?'До конца':'Следующий фестиваль через'} · ${festivalCountdown(festival.deadline.difference(time))}',style:const TextStyle(color:Color(0xffffdda1),fontSize:12,fontWeight:FontWeight.bold)),
        const SizedBox(height:10),
        Container(padding:const EdgeInsets.all(11),decoration:BoxDecoration(color:const Color(0xc72a1c43),borderRadius:BorderRadius.circular(14),border:Border.all(color:const Color(0x99c3a4db))),child:Column(crossAxisAlignment:CrossAxisAlignment.stretch,children:[
          Text('Лунные искры · $count / 3',style:const TextStyle(fontWeight:FontWeight.bold,color:Colors.white)),
          const Text('Пройди 3 тренировки во время фестиваля',style:TextStyle(color:Color(0xffe1d6ea),fontSize:12)),const SizedBox(height:6),
          ClipRRect(borderRadius:BorderRadius.circular(5),child:LinearProgressIndicator(value:count/3,minHeight:5,color:const Color(0xffeacb80),backgroundColor:const Color(0xff645171))),
          const SizedBox(height:8),Text(claimed?'Награда получена':'Награда · 20 алмазов',style:const TextStyle(color:Color(0xffffe3aa),fontSize:12)),
        ])),
      ] else ...[
        const _SceneBadge('✦  ЗВЁЗДНАЯ НЕДЕЛЯ',color:Color(0xffffdfa0)),const SizedBox(height:8),
        const Text('Звёздная неделя',style:TextStyle(color:Colors.white,fontSize:24,fontWeight:FontWeight.w900)),const SizedBox(height:8),
        Text('Тренировки · $weekly / 5',style:const TextStyle(color:Colors.white,fontWeight:FontWeight.bold)),
        const Text('5 тренировок до понедельника · 25 алмазов и камень эволюции',style:TextStyle(color:Color(0xffffdfa0),fontSize:12)),
        const SizedBox(height:8),LinearProgressIndicator(value:weekly/5,color:ValleyColors.gold),
        if(widget.state.weeklyRewardReady(time)) _SceneAction(label:'Забрать награду',keyValue:const ValueKey('weekly-claim'),onPressed:(){if(widget.state.claimWeekly(now))widget.play('reward');}),
        if(widget.state.weeklyClaimed==bannerWeek(time).toIso8601String()) const Text('Награда получена'),
      ],
      const SizedBox(height:9),Wrap(spacing:8,runSpacing:8,children:[
        _SceneAction(label:'К тренировкам',onPressed:widget.onGames,secondary:true,keyValue:const ValueKey('festival-games')),
        if(selectedEvent==0 && !claimed) _SceneAction(label:'Забрать · 20 ♦',onPressed:festival.active && count>=3 ? (){if(widget.state.claimFestival(now))widget.play('reward');}:null,keyValue:const ValueKey('festival-claim')),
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
  // Event first, followed by two classic illustrations with a shared pool.
  int selected=2; Timer? clock;
  @override void initState(){super.initState();widget.state.ensureEventBannerDeadline(now);clock=Timer.periodic(const Duration(seconds:15),(_){if(mounted)setState((){});});}
  @override void dispose(){clock?.cancel();super.dispose();}
  ValleyState get state=>widget.state;
  DateTime get now=>widget.now?.call() ?? DateTime.now();
  void rules()=>showDialog<void>(context:context,builder:(_)=>ValleyDialog(title:'Как пробудить яйцо',child:Column(crossAxisAlignment:CrossAxisAlignment.stretch,children:[
    const Text('Кицунэ и Фенрир — два постоянных классических баннера с одинаковым пулом. Стелла, Даффния и Левиафан сменяют друг друга каждое воскресенье в 06:00 МСК.'),const SizedBox(height:8),
    const Text('Если в событии выпала мифическая редкость, вероятность героя баннера — 50%, остальные 50% делятся между другими мифическими духами. Каждое 10-е яйцо гарантирует редкость не ниже эпической, каждое 50-е — не ниже легендарной. Для события и классических баннеров счётчики отдельные.'),const SizedBox(height:8),
    const Text('×1 и ×5 запускают отдельные ритуалы. Недостающие яйца покупаются только после подтверждения. Очередь и выбранный герой сохраняются при выходе.'),
    Text('Открыто: классический ${state.classicHatches}, событие ${state.eventHatches}.'),
    for(var i=0;i<eggSkins.length;i++) Padding(padding:const EdgeInsets.symmetric(vertical:5),child:Row(children:[Image.asset('assets/pets/egg_${eggSkins[i]}_stage1.png',width:38,height:38,fit:BoxFit.contain),const SizedBox(width:10),Expanded(child:Text('${rarityNames[eggRarities[i]]} · ${eggActions[i]} ударов')),Text(i==4?'Финал':'${eggChances[i]}% выше',style:const TextStyle(color:ValleyColors.gold))])),
  ])));
  Widget historyCounter(String title,int count,Key key)=>Container(
    key:key,margin:const EdgeInsets.only(bottom:8),padding:const EdgeInsets.all(10),
    decoration:BoxDecoration(color:const Color(0xbb312244),borderRadius:BorderRadius.circular(12),border:Border.all(color:const Color(0xffa68acf))),
    child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
      Text(title,style:const TextStyle(color:ValleyColors.gold,fontWeight:FontWeight.w800,fontSize:15)),
      Text('Открыто яиц: $count',style:const TextStyle(fontWeight:FontWeight.bold)),
      Text('До эпического или выше: ${hatchesUntilGuarantee(count,10)}',style:const TextStyle(fontSize:13)),
      Text('До легендарного или выше: ${hatchesUntilGuarantee(count,50)}',style:const TextStyle(fontSize:13)),
    ]),
  );
  void history()=>showDialog<void>(context:context,builder:(_)=>AnimatedBuilder(animation:state,builder:(context,_)=>ValleyDialog(title:'История призыва',child:Column(crossAxisAlignment:CrossAxisAlignment.stretch,children:[
    historyCounter('Классический · Кицунэ и Фенрир',state.classicHatches,const ValueKey('history-classic-counter')),
    historyCounter('Событийный',state.eventHatches,const ValueKey('history-event-counter')),
    const Text('Гаранты срабатывают на каждом 10-м и 50-м яйце и не сбрасываются после редкого выпадения.',style:TextStyle(fontSize:12,color:ValleyColors.muted)),
    const SizedBox(height:8),
    const Text('Последние призывы',style:TextStyle(color:ValleyColors.gold,fontWeight:FontWeight.bold)),
    const Text('Хранятся последние 30 записей; счётчики сохраняются отдельно. В старых сохранениях отсчёт начался с появления гарантов.',style:TextStyle(fontSize:11,color:ValleyColors.muted)),
    if(state.summonHistory.isEmpty) const Padding(padding:EdgeInsets.symmetric(vertical:8),child:Text('Здесь появятся последние призывы.')),
    for(final h in state.summonHistory) Builder(builder:(context){
      final id=h['pet'] as String? ?? '';final found=pets.where((p)=>p.id==id);final name=found.isEmpty?'Удалённый дух':found.first.name;
      final time=DateTime.tryParse(h['time'] as String? ?? '');final banner=h['banner'] as String? ?? '';
      return ListTile(leading:found.isEmpty?const Icon(Icons.auto_awesome):Image.asset(found.first.image(),width:45,height:45,fit:BoxFit.contain),title:Text(name),subtitle:Text('${banner.isEmpty?'Классический':'Событие'} · ${time==null?'':time.toString().substring(0,16)}'),trailing:Text(h['isNew']==true?'Новый':'+${h['gems']} алмазов'));
    }),
  ]))));
  void notify(String text)=>showDialog<void>(context:context,builder:(_)=>ValleyDialog(title:'Призыв',child:Text(text)));
  Future<bool> confirmPurchase(int count,int missing) async {
    final cost=missing*eggPrice;
    return await showDialog<bool>(context:context,builder:(dialogContext)=>AnimatedBuilder(animation:state,builder:(context,_){
      final affordable=state.gems>=cost;
      return Dialog(backgroundColor:Colors.transparent,insetPadding:const EdgeInsets.symmetric(horizontal:24,vertical:12),child:ConstrainedBox(constraints:const BoxConstraints(maxWidth:620),child:RoundedGameFrame(
        radius:24,color:const Color(0xffe9c99d),borderWidth:2,shadows:const [BoxShadow(color:Colors.black54,blurRadius:20)],
        child:Stack(children:[Positioned.fill(child:IgnorePointer(child:ParallaxBackground(key:const ValueKey('summon-confirm-background-art'),asset:'assets/backgrounds/summon_hall.jpg',enabled:state.backgroundMotion))),Positioned.fill(child:ColoredBox(color:const Color(0xe51e1038))),
          Padding(padding:const EdgeInsets.all(16),child:Column(mainAxisSize:MainAxisSize.min,children:[
            const Text('Пробудить духов?',style:TextStyle(color:Colors.white,fontSize:22,fontWeight:FontWeight.w900)),
            const SizedBox(height:8),Row(children:[
              Image.asset('assets/ui/summon/egg.png',width:62,height:74,fit:BoxFit.contain),const SizedBox(width:12),
              Expanded(child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
                Text('Призыв ×$count · не хватает яиц: $missing',style:const TextStyle(fontWeight:FontWeight.bold,color:Colors.white)),
                const SizedBox(height:6),Row(children:[const Text('Стоимость: ',style:TextStyle(color:Colors.white)),const DiamondIcon(size:20),Text(' $cost',style:const TextStyle(fontWeight:FontWeight.bold,color:Color(0xffffdda2)))]),
                Text('В наличии: ${state.eggs} яиц · ${state.gems} алмазов',style:const TextStyle(color:Color(0xffd9c6e7),fontSize:12)),
              ])),
            ]),
            if(!affordable) const Text('Недостаточно алмазов',style:TextStyle(color:Color(0xffffa8c0))),
            const SizedBox(height:8),Wrap(alignment:WrapAlignment.center,spacing:8,runSpacing:4,children:[
              OrnateButton(key:const ValueKey('summon-cancel-purchase'),label:'Отмена',width:135,onTap:()=>Navigator.pop(dialogContext,false)),
              OrnateButton(key:const ValueKey('summon-confirm-purchase'),label:'Купить и призвать',width:175,icon:const DiamondIcon(size:19),enabled:affordable,onTap:()=>Navigator.pop(dialogContext,true)),
            ]),
          ])),
        ]),
      )));
    })) ?? false;
  }
  Future<void> start(int count) async {
    if(state.summonRemaining>0) {Navigator.push(context,ValleyPageRoute<void>(builder:(_)=>EggScreen(s:state,play:widget.play)));return;}
    if(selected==2 && !state.eventAvailable(now)){notify('Событие завершилось. Следующий герой ещё готовится.');return;}
    final featured=selected==2?(state.eventHero(now) ?? ''):'';
    if(!state.canSelectSummonBatch(count,featured:featured)){notify('Сначала заверши начатое яйцо на классическом баннере.');return;}
    var started=false;
    if(state.eggs<count){
      final missing=count-state.eggs;
      final accepted=await confirmPurchase(count,missing);
      if(!mounted || !accepted)return;
      if(featured.isNotEmpty && state.eventHero(now)!=featured){notify('Событие уже завершилось; яйца не куплены.');return;}
      started=state.purchaseMissingAndStartSummon(count,featured:featured,expectedMissing:missing);
    } else {started=state.startSummonBatch(count,featured:featured);}
    if(!started){notify('Запас изменился. Проверь яйца и алмазы и попробуй снова.');return;}
    widget.play('ui_open');
    if(mounted) Navigator.push(context,ValleyPageRoute<void>(builder:(_)=>EggScreen(s:state,play:widget.play)));
  }
  Widget selector({required Key key,required String title,required int index}) {
    final active=selected==index;
    return Semantics(button:true,selected:active,label:title,child:GestureDetector(key:key,behavior:HitTestBehavior.opaque,onTap:()=>setState(()=>selected=index),child:AspectRatio(aspectRatio:2.7,child:Stack(fit:StackFit.expand,children:[
      Image.asset('assets/ui/summon/${active?'selector_active':'selector_idle'}.png',key:ValueKey('banner-selector-art-$index'),fit:BoxFit.contain),
      Center(child:FractionallySizedBox(widthFactor:.64,child:FittedBox(fit:BoxFit.scaleDown,child:Stack(clipBehavior:Clip.none,alignment:Alignment.center,children:[
        Transform.translate(offset:const Offset(0,-5),child:Transform.scale(scale:1.07,child:ExcludeSemantics(child:Text(title,key:ValueKey('banner-handwriting-$index'),maxLines:1,style:const TextStyle(fontFamily:'cursive',fontStyle:FontStyle.italic,color:Color(0x38f8dfed),fontSize:19,fontWeight:FontWeight.w400))))),
        Text(title,key:ValueKey('banner-printed-$index'),maxLines:1,style:const TextStyle(color:Colors.white,fontSize:19,fontWeight:FontWeight.w800,shadows:[Shadow(color:Colors.black,blurRadius:5),Shadow(color:Colors.black,blurRadius:2)])),
      ])))),
    ]))));
  }
  Widget resources()=>Container(key:const ValueKey('summon-resources'),padding:const EdgeInsets.symmetric(horizontal:8,vertical:3),decoration:BoxDecoration(color:const Color(0xb62a184d),borderRadius:BorderRadius.circular(20),border:Border.all(color:const Color(0xffae8fdc))),child:Row(mainAxisSize:MainAxisSize.min,children:[
    Image.asset('assets/ui/summon/egg.png',width:19,height:23,fit:BoxFit.contain),Text(' ${state.eggs}',style:const TextStyle(fontWeight:FontWeight.bold,fontSize:12)),
    Container(height:18,width:1,margin:const EdgeInsets.symmetric(horizontal:6),color:const Color(0xffa88acf)),
    Image.asset('assets/ui/summon/diamond.png',width:19,height:23,fit:BoxFit.contain),Text(' ${state.gems}',style:const TextStyle(fontWeight:FontWeight.bold,fontSize:12)),
  ]));
  Widget artButton({required Key key,required String art,required String label,required VoidCallback onTap})=>Semantics(button:true,label:label,child:GestureDetector(key:key,behavior:HitTestBehavior.opaque,onTap:onTap,child:Image.asset('assets/ui/summon/$art.png',height:48,fit:BoxFit.contain)));
  @override Widget build(BuildContext context)=>AnimatedBuilder(animation:state,builder:(context,_){
    final hero=state.eventHero(now);final available=hero!=null;
    final art='assets/backgrounds/${selected==0?'kitsune':selected==1?'fenrir':hero ?? 'stella'}_banner.png';
    return Scaffold(body:Stack(fit:StackFit.expand,children:[
      const ColoredBox(color:Color(0xff1d1233)),ParallaxBackground(asset:'assets/backgrounds/summon_hall.jpg',enabled:state.backgroundMotion),Container(color:const Color(0x33201440)),
      if(state.particles) const SparkleField(count:12,color:Color(0xffffd786),night:true),
      SafeArea(child:LayoutBuilder(builder:(context,box){
        final h=math.max(230.0,box.maxHeight);final w=box.maxWidth;
        final side=math.max(90.0,math.min(w*.17,(h-120)*2.7/3));
        return SingleChildScrollView(physics:const ClampingScrollPhysics(),child:SizedBox(height:h,child:Padding(padding:const EdgeInsets.symmetric(horizontal:8,vertical:3),child:Stack(children:[
          Positioned.fill(bottom:52,child:Row(children:[
            SizedBox(width:side,child:Padding(padding:const EdgeInsets.only(top:42),child:Column(mainAxisAlignment:MainAxisAlignment.center,children:[
              selector(key:const ValueKey('banner-special'),title:available?pets.firstWhere((p)=>p.id==hero).name:'Ожидание',index:2),const SizedBox(height:3),
              selector(key:const ValueKey('banner-classic'),title:'Кицунэ',index:0),const SizedBox(height:3),
              selector(key:const ValueKey('banner-fenrir'),title:'Фенрир',index:1),
            ]))),
            const SizedBox(width:8),
            Expanded(child:Center(child:AspectRatio(aspectRatio:summonBannerAspectRatio,child:RoundedGameFrame(
              radius:16,color:const Color(0xffdbc2ff),borderWidth:2,borderKey:const ValueKey('summon-banner-border'),shadows:const [BoxShadow(color:Colors.black87,blurRadius:12,offset:Offset(0,5))],
              child:Stack(fit:StackFit.expand,children:[
                const ColoredBox(color:Color(0xff241636)),
                if(selected!=2 || available) Image.asset(art,key:const ValueKey('summon-banner-art'),fit:BoxFit.cover)
                else Container(key:const ValueKey('event-empty'),color:const Color(0xdd28183e),child:const Center(child:Text('НОВЫЙ ГЕРОЙ ГОТОВИТСЯ',textAlign:TextAlign.center,style:TextStyle(color:Colors.white,fontSize:18,fontWeight:FontWeight.bold)))),
                const IgnorePointer(child:DecoratedBox(decoration:BoxDecoration(gradient:RadialGradient(radius:.92,colors:[Colors.transparent,Color(0x00200830),Color(0x88200830)],stops:[0,.68,1])))),
                if(selected==2 && available) ...[
                  const Positioned(left:0,right:0,bottom:0,height:34,child:IgnorePointer(child:DecoratedBox(decoration:BoxDecoration(gradient:LinearGradient(begin:Alignment.topCenter,end:Alignment.bottomCenter,colors:[Colors.transparent,Color(0xdd120920)]))))),
                  Positioned(left:9,bottom:5,child:Text('Смена через ${festivalCountdown(state.eventDeadlineAt(now)!.difference(now.toUtc()))} · 06:00 МСК',key:const ValueKey('banner-countdown'),style:const TextStyle(color:Color(0xffdbc2ff),fontSize:10,fontWeight:FontWeight.bold,shadows:[Shadow(color:Colors.black,blurRadius:5),Shadow(color:Colors.black,blurRadius:3)]))),
                ],
              ]),
            )))),
          ])),
          Positioned(top:0,left:0,right:0,child:Row(children:[
            Column(crossAxisAlignment:CrossAxisAlignment.start,children:[const Text('Призыв',maxLines:1,style:TextStyle(color:Colors.white,fontSize:19,fontWeight:FontWeight.w900,shadows:[Shadow(color:Colors.black,blurRadius:8)])),Text(selected==2?'Событие':'Классический',style:const TextStyle(color:Color(0xfff0d5ff),fontSize:10,fontWeight:FontWeight.bold))]),
            const SizedBox(width:10),resources(),const Spacer(),const SizedBox(width:6),Semantics(button:true,label:'Закрыть',child:GestureDetector(key:const ValueKey('summon-close'),onTap:()=>Navigator.pop(context),child:Image.asset('assets/ui/summon/close.png',width:40,height:40,fit:BoxFit.contain))),
          ])),
          if(state.summonRemaining>0) Positioned(bottom:49,left:side+8,right:0,child:Text('Осталось ${state.summonRemaining} · ${state.summonFeatured.isEmpty?'классический':pets.firstWhere((p)=>p.id==state.summonFeatured).name} · баннер закреплён',maxLines:1,overflow:TextOverflow.ellipsis,style:const TextStyle(color:Colors.white,fontSize:10,fontWeight:FontWeight.bold,shadows:[Shadow(color:Colors.black,blurRadius:5)]))),
          Positioned(bottom:0,left:0,right:0,child:Row(children:[
            SizedBox(width:math.min(160.0,(w-40)/4),child:artButton(key:const ValueKey('summon-history'),art:'history',label:'История',onTap:history)),
            SizedBox(width:math.min(160.0,(w-40)/4),child:artButton(key:const ValueKey('summon-rules'),art:'rules',label:'Правила',onTap:rules)),
            const Spacer(),
            SizedBox(width:math.min(160.0,(w-40)/4),child:state.summonRemaining>0?OrnateButton(key:const ValueKey('summon-open'),label:'Продолжить',width:140,height:45,onTap:()=>start(1)):artButton(key:const ValueKey('summon-open'),art:'one',label:'Призыв ×1',onTap:()=>start(1))),
            if(state.summonRemaining==0) SizedBox(width:math.min(160.0,(w-40)/4),child:artButton(key:const ValueKey('summon-five'),art:'five',label:'Призыв ×5',onTap:()=>start(5))),
          ])),
        ]))));
      })),
    ]));
  });
}
