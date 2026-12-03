import 'package:flutter/material.dart';

/// Decorative assets contain no player-specific text; values are real widgets.
class ProfileAvatarFrame extends StatelessWidget {
  const ProfileAvatarFrame({super.key, required this.avatar, this.size=60});
  final String avatar;
  final double size;
  @override Widget build(BuildContext context)=>SizedBox.square(dimension:size,child:Stack(alignment:Alignment.center,children:[
    ClipOval(child:Image.asset(avatar,width:size*.61,height:size*.61,fit:BoxFit.cover)),
    IgnorePointer(child:Image.asset('assets/ui/profile_frame_art.png',width:size,height:size,fit:BoxFit.contain)),
  ]));
}

class LevelBadge extends StatelessWidget {
  const LevelBadge({super.key,required this.level,this.width=130});
  final int level;final double width;
  @override Widget build(BuildContext context)=>SizedBox(width:width,height:width*.36,child:Stack(alignment:Alignment.center,children:[
    Positioned.fill(child:Image.asset('assets/ui/level_badge_art.png',fit:BoxFit.contain)),
    Padding(padding:EdgeInsets.symmetric(horizontal:width*.16),child:FittedBox(fit:BoxFit.scaleDown,child:Text('УРОВЕНЬ $level',maxLines:1,style:const TextStyle(color:Colors.white,fontSize:13,fontWeight:FontWeight.w800,shadows:[Shadow(color:Color(0xff9e74db),blurRadius:5)])))),
  ]));
}

class OrnateButton extends StatelessWidget {
  const OrnateButton({super.key,required this.label,required this.onTap,this.icon,this.width=145,this.height=48,this.enabled=true});
  final String label;final VoidCallback? onTap;final Widget? icon;final double width,height;final bool enabled;
  @override Widget build(BuildContext context)=>Semantics(button:true,enabled:enabled && onTap!=null,label:label,child:GestureDetector(
    behavior:HitTestBehavior.opaque,onTap:enabled?onTap:null,child:Opacity(opacity:enabled?1:.48,child:SizedBox(width:width,height:height,child:Stack(alignment:Alignment.center,children:[
      Positioned.fill(child:DecoratedBox(decoration:BoxDecoration(borderRadius:BorderRadius.circular(14),gradient:const LinearGradient(colors:[Color(0xff624183),Color(0xff36204f)]),border:Border.all(color:const Color(0xffc4a7de))))),
      Padding(padding:const EdgeInsets.symmetric(horizontal:15),child:Row(mainAxisAlignment:MainAxisAlignment.center,mainAxisSize:MainAxisSize.min,children:[if(icon!=null) ...[icon!,const SizedBox(width:4)],Flexible(child:Text(label,softWrap:false,overflow:TextOverflow.ellipsis,style:const TextStyle(color:Colors.white,fontWeight:FontWeight.w800,fontSize:13,shadows:[Shadow(color:Colors.black,blurRadius:4)])))])),
    ]))),
  ));
}

class DiamondIcon extends StatelessWidget {
  const DiamondIcon({super.key,this.size=22});
  final double size;
  @override Widget build(BuildContext context)=>Image.asset('assets/ui/summon/diamond.png',width:size,height:size,fit:BoxFit.contain);
}
