import 'package:flutter/material.dart';
import 'parallax_background.dart';
import 'app_theme.dart';
import 'model.dart';
import 'ornate_ui.dart';

class ProfileDialog extends StatefulWidget {
  const ProfileDialog({super.key,required this.state});
  final ValleyState state;
  @override State<ProfileDialog> createState()=>_ProfileDialogState();
}
class _ProfileDialogState extends State<ProfileDialog> {
  late final TextEditingController name;
  late String avatar;
  @override void initState(){super.initState();name=TextEditingController(text:widget.state.name);avatar=widget.state.avatar;}
  @override void dispose(){name.dispose();super.dispose();}
  @override Widget build(BuildContext context) {
    final choices=['assets/streak/main_avatar.png',...pets.where((p)=>widget.state.owned.contains(p.id)).map((p)=>p.image())];
    return Dialog(backgroundColor:Colors.transparent,insetPadding:const EdgeInsets.symmetric(horizontal:24,vertical:12),child:ConstrainedBox(constraints:const BoxConstraints(maxWidth:780),child:RoundedGameFrame(
      radius:22,color:ValleyColors.border,borderWidth:2,
      child:Stack(children:[Positioned.fill(child:IgnorePointer(child:AnimatedBuilder(animation:widget.state,builder:(context,_)=>ParallaxBackground(key:const ValueKey('profile-background-art'),asset:'assets/backgrounds/collection_art.jpg',enabled:widget.state.backgroundMotion)))),const Positioned.fill(child:ColoredBox(color:Color(0xee211432))),
        Padding(padding:const EdgeInsets.all(14),child:Column(mainAxisSize:MainAxisSize.min,children:[
          Row(children:[const Expanded(child:Text('ПРОФИЛЬ',style:TextStyle(color:ValleyColors.gold,fontSize:20,fontWeight:FontWeight.w900))),IconButton(tooltip:'Закрыть',onPressed:()=>Navigator.pop(context),icon:const Icon(Icons.close))]),
          Flexible(child:SingleChildScrollView(child:Row(crossAxisAlignment:CrossAxisAlignment.start,children:[
            SizedBox(width:160,child:Column(children:[ProfileAvatarFrame(avatar:avatar,size:110),Text(name.text.isEmpty?'Путник долины':name.text,overflow:TextOverflow.ellipsis,style:const TextStyle(color:Colors.white,fontSize:17,fontWeight:FontWeight.bold)),LevelBadge(level:widget.state.playerLevel,width:145),Text('${widget.state.playerXp} / ${100+widget.state.playerLevel*25} XP',style:const TextStyle(color:ValleyColors.muted,fontSize:12))])),
            const SizedBox(width:12),Expanded(child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
              TextField(controller:name,maxLength:18,onChanged:(_)=>setState((){}),decoration:const InputDecoration(labelText:'Имя игрока'),textInputAction:TextInputAction.done),
              const Text('Выбери аватар',style:TextStyle(color:ValleyColors.gold,fontWeight:FontWeight.bold)),const SizedBox(height:6),
              Wrap(spacing:6,runSpacing:6,children:choices.map((path)=>Semantics(button:true,selected:avatar==path,label:'Аватар',child:GestureDetector(onTap:()=>setState(()=>avatar=path),child:Stack(alignment:Alignment.center,children:[ProfileAvatarFrame(avatar:path,size:58),if(avatar==path) const Positioned(right:1,bottom:1,child:Icon(Icons.check_circle,color:Color(0xffffd988),size:16))])))).toList()),
              const SizedBox(height:8),OrnateButton(key:const ValueKey('profile-save'),label:'Сохранить',onTap:(){final value=name.text.trim();if(value.isNotEmpty)widget.state.name=value;widget.state.avatar=avatar;widget.state.update();Navigator.pop(context);}),
            ])),
          ]))),
        ])),
      ]),
    )));
  }
}
