import 'package:flutter/material.dart';

/// The avatar is shown without the decorative ornamental frame.
class ProfileAvatarFrame extends StatelessWidget {
  const ProfileAvatarFrame({super.key, required this.avatar, this.size=60});
  final String avatar;
  final double size;
  @override Widget build(BuildContext context)=>SizedBox.square(dimension:size,child:ClipOval(child:Image.asset(avatar,fit:BoxFit.cover)));
}

/// Player level stays live, but no ornamental plaque is drawn around it.
class LevelBadge extends StatelessWidget {
  const LevelBadge({super.key,required this.level,this.width=130});
  final int level;final double width;
  @override Widget build(BuildContext context)=>SizedBox(width:width,height:width*.25,child:Center(child:FittedBox(fit:BoxFit.scaleDown,child:Text('УРОВЕНЬ $level',maxLines:1,style:const TextStyle(color:Colors.white,fontSize:13,fontWeight:FontWeight.w800)))));
}

class OrnateButton extends StatelessWidget {
  const OrnateButton({super.key,required this.label,required this.onTap,this.icon,this.width=145,this.height=48,this.enabled=true});
  final String label;final VoidCallback? onTap;final Widget? icon;final double width,height;final bool enabled;
  @override Widget build(BuildContext context)=>Semantics(button:true,enabled:enabled && onTap!=null,label:label,child:GestureDetector(
    behavior:HitTestBehavior.opaque,onTap:enabled?onTap:null,child:Opacity(opacity:enabled?1:.48,child:SizedBox(width:width,height:height,child:Stack(alignment:Alignment.center,children:[
      Positioned.fill(child:DecoratedBox(decoration:BoxDecoration(borderRadius:BorderRadius.circular(14),gradient:const LinearGradient(begin:Alignment.topLeft,end:Alignment.bottomRight,colors:[Color(0xbb9c7bb0),Color(0xaa312447)]),border:Border.all(color:const Color(0xbbe8c76b)),boxShadow:const [BoxShadow(color:Color(0x6608001a),blurRadius:7,offset:Offset(0,3))]))),
      Padding(padding:const EdgeInsets.symmetric(horizontal:15),child:Row(mainAxisAlignment:MainAxisAlignment.center,mainAxisSize:MainAxisSize.min,children:[if(icon!=null) ...[icon!,const SizedBox(width:4)],Flexible(child:Text(label,softWrap:false,overflow:TextOverflow.ellipsis,style:const TextStyle(color:Colors.white,fontWeight:FontWeight.w800,fontSize:13,shadows:[Shadow(color:Colors.black,blurRadius:4)])))])),
    ]))),
  ));
}

class DiamondIcon extends StatelessWidget {
  const DiamondIcon({super.key,this.size=22});
  final double size;
  @override Widget build(BuildContext context)=>Image.asset('assets/ui/summon/diamond.png',width:size,height:size,fit:BoxFit.contain);
}

/// Pulses behind, never over, the supplied button artwork.
class GoldenBreath extends StatefulWidget {
  const GoldenBreath({super.key,required this.child,required this.enabled});
  final Widget child;final bool enabled;
  @override State<GoldenBreath> createState()=>_GoldenBreathState();
}
class _GoldenBreathState extends State<GoldenBreath> with SingleTickerProviderStateMixin {
  late final AnimationController motion;
  @override void initState(){super.initState();motion=AnimationController(vsync:this,duration:const Duration(milliseconds:1800))..repeat(reverse:true);}
  @override void dispose(){motion.dispose();super.dispose();}
  @override Widget build(BuildContext context)=>AnimatedBuilder(animation:motion,child:widget.child,builder:(context,child)=>DecoratedBox(decoration:BoxDecoration(borderRadius:BorderRadius.circular(20),boxShadow:widget.enabled?[BoxShadow(color:const Color(0xffffd878).withValues(alpha:.10+motion.value*.20),blurRadius:8+motion.value*10,spreadRadius:motion.value*2)]:[]),child:child));
}
