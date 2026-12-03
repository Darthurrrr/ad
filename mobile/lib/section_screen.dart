import 'package:flutter/material.dart';
import 'app_theme.dart';

/// Fixed navigation and background; only the content pane scrolls as needed.
class SectionScreen extends StatelessWidget {
  const SectionScreen({super.key,required this.title,required this.child,required this.onSwitch});
  final String title;
  final Widget child;
  final void Function(String) onSwitch;
  static const groups=[['Задания','Достижения','Аналитика'],['Календарь','Почта','Настройки']];
  @override Widget build(BuildContext context){
    final group=groups.firstWhere((g)=>g.contains(title));
    final art={'Задания':'training_art','Достижения':'collection_art','Аналитика':'training_art','Календарь':'festival_scene','Почта':'inventory_art','Настройки':'inventory_art'}[title]!;
    return Scaffold(body:Stack(fit:StackFit.expand,children:[
      Image.asset('assets/backgrounds/$art.jpg',fit:BoxFit.cover),const ColoredBox(color:Color(0xc019102c)),
      SafeArea(child:Padding(padding:const EdgeInsets.all(12),child:Column(children:[
        Row(children:[IconButton(tooltip:'Назад',onPressed:()=>Navigator.pop(context),icon:const Icon(Icons.arrow_back)),Expanded(child:Text(title.toUpperCase(),style:const TextStyle(color:Colors.white,fontSize:21,fontWeight:FontWeight.w900,letterSpacing:1)))]),
        Expanded(child:Row(children:[
          SizedBox(width:145,child:Column(children:[for(final entry in group) Padding(padding:const EdgeInsets.only(bottom:6),child:ListTile(selected:entry==title,selectedTileColor:const Color(0xff654681),shape:RoundedRectangleBorder(borderRadius:BorderRadius.circular(13)),title:Text(entry,style:const TextStyle(fontSize:13)),onTap:entry==title?null:()=>onSwitch(entry)))])),
          const SizedBox(width:12),Expanded(child:Container(decoration:BoxDecoration(color:const Color(0xdd26183e),borderRadius:BorderRadius.circular(20),border:Border.all(color:ValleyColors.border)),padding:const EdgeInsets.all(12),child:SingleChildScrollView(child:child))),
        ])),
      ]))),
    ]));
  }
}
