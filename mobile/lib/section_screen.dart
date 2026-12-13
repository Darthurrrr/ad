import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'parallax_background.dart';

/// Fixed navigation and background; only the content pane scrolls as needed.
class SectionScreen extends StatelessWidget {
  const SectionScreen({super.key,required this.title,required this.child,required this.onSwitch,this.backgroundMotion=true});
  final bool backgroundMotion;
  final String title;
  final Widget child;
  final void Function(String) onSwitch;
  static const groups=[['Задания','Достижения','Рейтинг'],['Календарь','Почта','Настройки']];

  @override Widget build(BuildContext context){
    final group=title=='Аналитика'?groups.last:groups.firstWhere((g)=>g.contains(title));
    final questGroup=groups.first.contains(title);
    final art={'Задания':'training_art','Достижения':'collection_art','Рейтинг':'training_art','Аналитика':'training_art','Календарь':'festival_scene','Почта':'inventory_art','Настройки':'inventory_art'}[title]!;
    return Scaffold(body:Stack(fit:StackFit.expand,children:[
      ParallaxBackground(asset:questGroup?'assets/backgrounds/quest_moon_valley.png':'assets/backgrounds/$art.jpg',enabled:backgroundMotion),
      ColoredBox(color:questGroup?const Color(0x66200e3b):const Color(0xc019102c)),
      SafeArea(child:Padding(padding:const EdgeInsets.symmetric(horizontal:12,vertical:6),child:Column(children:[
        SizedBox(height:48,child:Row(children:[
          IconButton(tooltip:'Назад',onPressed:()=>Navigator.pop(context),icon:const Icon(Icons.arrow_back,color:Color(0xffffdf9a))),
          const Icon(Icons.auto_awesome,color:Color(0xffffd786),size:25),const SizedBox(width:7),
          Expanded(child:Text(title.toUpperCase(),style:const TextStyle(color:Color(0xffffe3ad),fontSize:20,fontWeight:FontWeight.w900,letterSpacing:.5))),
        ])),
        Expanded(child:LayoutBuilder(builder:(context,box){
          final side=math.min(165.0,math.max(112.0,box.maxWidth*.19));
          return Row(crossAxisAlignment:CrossAxisAlignment.stretch,children:[
            SizedBox(width:side,child:Column(children:[
              for(final entry in group) _sectionTab(entry,entry==title || (title=='Аналитика' && entry=='Настройки')),
              if(questGroup) Expanded(child:Align(alignment:Alignment.bottomCenter,child:IgnorePointer(child:Image.asset(
                'assets/pets/shadow_cat_form1.png',key:const ValueKey('quest-mascot'),fit:BoxFit.contain)))),
            ])),
            const SizedBox(width:10),
            Expanded(child:Padding(padding:EdgeInsets.only(top:questGroup?13:0),child:Stack(clipBehavior:Clip.none,children:[
              Positioned.fill(child:Container(
                decoration:BoxDecoration(
                  gradient:const LinearGradient(begin:Alignment.topLeft,end:Alignment.bottomRight,colors:[Color(0xf23d2169),Color(0xf21b103c)]),
                  borderRadius:BorderRadius.circular(22),border:Border.all(color:const Color(0xffc6a4fa),width:2),
                  boxShadow:const [BoxShadow(color:Color(0xaa0d071d),blurRadius:16,offset:Offset(0,5)),BoxShadow(color:Color(0x556e3aaf),blurRadius:10)]),
                child:ClipRRect(borderRadius:BorderRadius.circular(20),child:SingleChildScrollView(
                  key:const ValueKey('section-content-scroll'),padding:const EdgeInsets.all(12),child:child)))),
              if(questGroup) Positioned(top:-17,left:0,right:0,child:IgnorePointer(child:Center(child:Container(
                padding:const EdgeInsets.all(4),decoration:BoxDecoration(shape:BoxShape.circle,color:const Color(0xff40215e),border:Border.all(color:const Color(0xfff2d18c),width:2)),
                child:Icon(title=='Достижения'?Icons.emoji_events:Icons.auto_awesome,color:const Color(0xffffdc92),size:22))))),
            ]))),
          ]);
        })),
      ]))),
    ]));
  }

  Widget _sectionTab(String entry,bool selected){
    final icon=switch(entry){'Задания'=>Icons.fact_check,'Достижения'=>Icons.emoji_events,'Рейтинг'=>Icons.leaderboard,'Календарь'=>Icons.calendar_month,'Почта'=>Icons.mail,_=>Icons.settings};
    return Padding(padding:const EdgeInsets.only(bottom:6),child:Material(color:Colors.transparent,child:InkWell(
      key:ValueKey('section-tab-$entry'),borderRadius:BorderRadius.circular(14),onTap:selected?null:()=>onSwitch(entry),
      child:Container(padding:const EdgeInsets.symmetric(horizontal:9,vertical:10),decoration:BoxDecoration(
        gradient:LinearGradient(colors:selected?[const Color(0xffffd588),const Color(0xffffb45d)]:[const Color(0xdd412163),const Color(0xdd241442)]),
        borderRadius:BorderRadius.circular(14),border:Border.all(color:selected?const Color(0xffffe4ad):const Color(0xffa678d6)),
        boxShadow:selected?const [BoxShadow(color:Color(0x66ffb469),blurRadius:8)]:[]),
        child:Row(children:[Icon(icon,size:20,color:selected?const Color(0xff45215e):const Color(0xffffd68b)),const SizedBox(width:6),
          Expanded(child:Text(entry,maxLines:2,style:TextStyle(fontSize:12,fontWeight:FontWeight.w800,color:selected?const Color(0xff3e205b):Colors.white)))])),
    )));
  }
}
