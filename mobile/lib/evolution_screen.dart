import 'package:flutter/material.dart';
import 'parallax_background.dart';
import 'app_theme.dart';
import 'effects.dart';
import 'model.dart';
import 'ornate_ui.dart';

class EvolutionScreen extends StatefulWidget {
  const EvolutionScreen({super.key,required this.state,required this.play});
  final ValleyState state;
  final void Function(String) play;
  @override State<EvolutionScreen> createState()=>_EvolutionScreenState();
}
class _EvolutionScreenState extends State<EvolutionScreen> {
  late int preview;
  @override void initState(){super.initState();preview=widget.state.stage;}
  @override Widget build(BuildContext context)=>AnimatedBuilder(animation:widget.state,builder:(context,_){
    final s=widget.state;final pet=s.pet;final stage=s.unlockedStage;
    final next=s.nextEvolutionLevel;final level=s.petData(s.activePet)['level'] as int? ?? 1;
    final stones=s.inventory['evolutionStone'] ?? 0;
    return Scaffold(body:Stack(fit:StackFit.expand,children:[
      ParallaxBackground(asset:'assets/backgrounds/collection_art.jpg',enabled:s.backgroundMotion),
      const ColoredBox(color:Color(0xaa1c1035)),
      if(s.particles) const SparkleField(count:12,color:Color(0xffe4caff)),
      SafeArea(child:Padding(padding:const EdgeInsets.all(12),child:Column(children:[
        Row(children:[IconButton(tooltip:'Назад',onPressed:()=>Navigator.pop(context),icon:const Icon(Icons.arrow_back)),const Text('ЭВОЛЮЦИЯ',style:TextStyle(fontSize:20,fontWeight:FontWeight.w900,letterSpacing:1)),const Spacer(),Text('Камни: $stones',style:const TextStyle(color:ValleyColors.gold))]),
        Expanded(child:Row(children:[
          Expanded(child:SingleChildScrollView(child:Container(padding:const EdgeInsets.all(16),decoration:BoxDecoration(color:const Color(0xd52a1943),borderRadius:BorderRadius.circular(20),border:Border.all(color:ValleyColors.border)),child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
            Text(pet.name,style:const TextStyle(fontSize:23,fontWeight:FontWeight.bold,color:Colors.white)),
            Text('${rarityNames[pet.rarity]} · уровень $level / 99',style:const TextStyle(color:ValleyColors.gold)),const SizedBox(height:12),
            Text('Открытая форма: ${stage+1} / ${pet.formCount}'),const SizedBox(height:8),
            Text(next==null?'Все доступные формы открыты.':'Следующая форма: уровень $next и 1 камень эволюции.'),
            if(next!=null) ...[const SizedBox(height:12),OrnateButton(key:const ValueKey('evolve-action'),label:'Эволюция',enabled:level>=next && stones>0,onTap:(){if(s.evolveActivePet()){setState(()=>preview=s.unlockedStage);widget.play('egg_upgrade');}})],
            const SizedBox(height:8),const Text('Стрелками можно посмотреть все формы и выбрать открытую.',style:TextStyle(color:ValleyColors.muted,fontSize:12)),
            if(preview<=stage) ...[const SizedBox(height:8),OrnateButton(key:const ValueKey('choose-appearance'),label:preview==s.stage?'Выбрана':'Выбрать форму',enabled:preview!=s.stage,onTap:()=>s.selectAppearance(preview))],
          ])))),
          Expanded(child:Column(children:[Expanded(child:Stack(alignment:Alignment.center,children:[
            if(s.particles && preview>0) EvolutionHalo(stage:preview),
            AnimatedSwitcher(duration:const Duration(milliseconds:500),child:Image.asset(pet.image(preview),key:ValueKey('${pet.id}-$preview'),fit:BoxFit.contain,height:double.infinity)),
          ])),Row(mainAxisAlignment:MainAxisAlignment.center,children:[IconButton(tooltip:'Предыдущая форма',onPressed:preview>0?()=>setState(()=>preview--):null,icon:const Icon(Icons.chevron_left)),Text('Форма ${preview+1}${preview>stage?' · ещё не открыта':''}'),IconButton(tooltip:'Следующая форма',onPressed:preview<pet.formCount-1?()=>setState(()=>preview++):null,icon:const Icon(Icons.chevron_right))])])),
        ])),
      ]))),
    ]));
  });
}
