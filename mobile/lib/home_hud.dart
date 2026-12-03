import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'model.dart';

const _homeArt='assets/ui/home/';

/// The art provides only the frame: avatar, name, level and progress are live.
class HomeProfile extends StatelessWidget {
  const HomeProfile({super.key,required this.state,required this.width,required this.onTap});
  final ValleyState state;final double width;final VoidCallback onTap;
  @override Widget build(BuildContext context){
    final height=width*250/455;
    final maxXp=100+state.playerLevel*25;
    final fraction=(state.playerXp/math.max(1,maxXp)).clamp(0.0,1.0).toDouble();
    return Tooltip(message:'Профиль',child:Semantics(button:true,label:'Профиль ${state.name}, уровень ${state.playerLevel}',child:GestureDetector(key:const ValueKey('profile-avatar'),onTap:onTap,child:SizedBox(width:width,height:height,child:Stack(children:[
      Positioned(left:width*44/455,top:height*51/250,width:width*152/455,height:height*152/250,child:ClipOval(child:Image.asset(state.avatar,fit:BoxFit.cover))),
      Positioned.fill(child:IgnorePointer(child:Image.asset('${_homeArt}profile.png',fit:BoxFit.contain))),
      Positioned(left:width*237/455,right:width*70/455,top:height*58/250,height:height*43/250,child:Align(alignment:Alignment.centerLeft,child:FittedBox(fit:BoxFit.scaleDown,alignment:Alignment.centerLeft,child:Text(state.name,maxLines:1,style:const TextStyle(color:Colors.white,fontSize:23,fontWeight:FontWeight.w800,shadows:[Shadow(color:Colors.black,blurRadius:4)]))))),
      Positioned(left:width*268/455,right:width*111/455,top:height*125/250,height:height*29/250,child:Center(child:FittedBox(fit:BoxFit.scaleDown,child:Text('Ур. ${state.playerLevel}',key:const ValueKey('player-level'),style:const TextStyle(color:Colors.white,fontSize:15,fontWeight:FontWeight.bold))))),
      Positioned(left:width*216/455,top:height*175/250,width:width*198/455,height:height*16/250,child:ClipRRect(borderRadius:BorderRadius.circular(8),child:Stack(children:[
        const Positioned.fill(child:ColoredBox(color:Color(0xff2c1656))),
        FractionallySizedBox(widthFactor:fraction,heightFactor:1,child:Container(decoration:const BoxDecoration(gradient:LinearGradient(colors:[Color(0xffedc4ff),Color(0xffab72fa)])))),
      ]))),
      Positioned(left:width*265/455,right:width*79/455,top:height*201/250,height:height*25/250,child:FittedBox(fit:BoxFit.scaleDown,child:Text('${state.playerXp} / $maxXp XP',key:const ValueKey('home-xp'),style:const TextStyle(color:Colors.white,fontSize:13)))),
    ])))));
  }
}

class HomeCurrency extends StatelessWidget {
  const HomeCurrency({super.key,required this.value,required this.isGems,required this.width,required this.onTap});
  final int value;final bool isGems;final double width;final VoidCallback onTap;
  @override Widget build(BuildContext context){
    final height=width*(isGems?120/286:120/296);
    return Semantics(button:true,label:'${isGems?'Алмазы':'Монеты'}: $value',child:GestureDetector(onTap:onTap,child:SizedBox(width:width,height:height,child:Stack(children:[
      Positioned.fill(child:Image.asset('$_homeArt${isGems?'gems':'coins'}.png',fit:BoxFit.contain)),
      Positioned(left:width*(isGems ? .43 : .40),right:width*(isGems ? .33 : .29),top:height*.31,height:height*.43,child:FittedBox(fit:BoxFit.scaleDown,child:Text('$value',key:ValueKey(isGems?'home-gems':'home-coins'),style:const TextStyle(color:Colors.white,fontSize:22,fontWeight:FontWeight.bold,shadows:[Shadow(color:Colors.black,blurRadius:3)])))),
    ]))));
  }
}

class HomeProgress extends StatelessWidget {
  const HomeProgress({super.key,required this.state,required this.width,required this.onTap});
  final ValleyState state;final double width;final VoidCallback onTap;
  @override Widget build(BuildContext context){
    final height=width*220/435;
    final accuracy=state.gamesPlayed==0?'—':'${state.lastAccuracy}%';
    return Semantics(button:true,label:'Аналитика: ${state.gamesPlayed} игр, точность $accuracy',child:GestureDetector(onTap:onTap,child:SizedBox(width:width,height:height,child:Stack(children:[
      Positioned.fill(child:Image.asset('${_homeArt}progress.png',fit:BoxFit.contain)),
      Positioned(left:width*171/435,right:width*48/435,top:height*101/220,height:height*44/220,child:FittedBox(fit:BoxFit.scaleDown,child:Text('${state.gamesPlayed} игр · $accuracy',key:const ValueKey('home-progress-value'),style:const TextStyle(color:Colors.white,fontSize:22,fontWeight:FontWeight.bold,shadows:[Shadow(color:Colors.black,blurRadius:3)])))),
    ]))));
  }
}

class HomeIcon extends StatelessWidget {
  const HomeIcon({super.key,required this.asset,required this.label,required this.width,required this.onTap,this.badge=false});
  final String asset,label;final double width;final VoidCallback onTap;final bool badge;
  @override Widget build(BuildContext context)=>Tooltip(message:label,child:Semantics(button:true,label:label,child:GestureDetector(onTap:onTap,child:SizedBox(width:width,height:width*.78,child:Stack(clipBehavior:Clip.none,children:[
    Positioned.fill(child:Image.asset('$_homeArt$asset.png',fit:BoxFit.contain)),
    if(badge) const Positioned(right:0,top:0,child:CircleAvatar(key:ValueKey('checkin-badge'),radius:7,backgroundColor:Colors.red,child:Text('!',style:TextStyle(color:Colors.white,fontSize:9,fontWeight:FontWeight.bold)))),
  ])))));
}

/// Promotional art uses the active event spirit.
class HomeSummonBanner extends StatelessWidget {
  const HomeSummonBanner({super.key,required this.featured,required this.width,required this.onTap});
  final String featured;final double width;final VoidCallback onTap;
  @override Widget build(BuildContext context)=>Semantics(button:true,label:'Открыть призыв, герой события ${pets.firstWhere((p)=>p.id==featured).name}',child:GestureDetector(onTap:onTap,child:SizedBox(width:width,height:width*290/685,child:featured=='stella'
    ? Image.asset('${_homeArt}event_banner.png',fit:BoxFit.contain)
    : Padding(padding:const EdgeInsets.all(3),child:ClipRRect(borderRadius:BorderRadius.circular(14),child:Stack(fit:StackFit.expand,children:[
        Image.asset('assets/backgrounds/${featured}_banner.jpg',fit:BoxFit.cover),
        Positioned(left:4,top:4,child:Container(padding:const EdgeInsets.symmetric(horizontal:6,vertical:3),decoration:BoxDecoration(color:const Color(0xdd2b164a),borderRadius:BorderRadius.circular(10)),child:Text('Событие · ${pets.firstWhere((p)=>p.id==featured).name}',style:const TextStyle(color:Colors.white,fontSize:10,fontWeight:FontWeight.bold)))),
        Positioned.fill(child:IgnorePointer(child:DecoratedBox(decoration:BoxDecoration(border:Border.all(color:const Color(0xffe7b8fa),width:2),borderRadius:BorderRadius.circular(14))))),
      ]))),
  )));
}
