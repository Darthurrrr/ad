import 'package:flutter/material.dart';
import 'app_theme.dart';
import 'model.dart';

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
    return ValleyDialog(title:'Профиль',child:Column(crossAxisAlignment:CrossAxisAlignment.stretch,children:[
      Row(children:[Container(width:64,height:64,decoration:BoxDecoration(shape:BoxShape.circle,border:Border.all(color:ValleyColors.gold,width:2)),child:ClipOval(child:Image.asset(avatar,fit:BoxFit.cover))),const SizedBox(width:16),const Expanded(child:Text('Выбери аватар и имя игрока',style:TextStyle(color:ValleyColors.muted)))]),
      const SizedBox(height:12),
      TextField(controller:name,maxLength:18,decoration:const InputDecoration(labelText:'Имя игрока'),textInputAction:TextInputAction.done),
      const Text('Аватар',style:TextStyle(fontWeight:FontWeight.bold)),const SizedBox(height:8),
      Wrap(spacing:8,runSpacing:8,children:choices.map((path)=>InkWell(
        onTap:()=>setState(()=>avatar=path),borderRadius:BorderRadius.circular(30),
        child:Container(width:56,height:56,decoration:BoxDecoration(shape:BoxShape.circle,border:Border.all(color:avatar==path?ValleyColors.gold:ValleyColors.border,width:avatar==path?2:1)),child:ClipOval(child:Image.asset(path,fit:BoxFit.cover))),
      )).toList()),
      const SizedBox(height:16),
      FilledButton(onPressed:(){final value=name.text.trim();if(value.isNotEmpty) widget.state.name=value;widget.state.avatar=avatar;widget.state.update();Navigator.pop(context);},child:const Text('Сохранить')),
    ]));
  }
}
