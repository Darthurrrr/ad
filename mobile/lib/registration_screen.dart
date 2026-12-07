import 'package:flutter/material.dart';
import 'parallax_background.dart';
import 'app_theme.dart';
import 'effects.dart';
import 'model.dart';

/// This is an offline profile, not an account or authentication service.
class RegistrationScreen extends StatefulWidget {
  const RegistrationScreen({super.key,required this.state});
  final ValleyState state;
  @override State<RegistrationScreen> createState()=>_RegistrationScreenState();
}
class _RegistrationScreenState extends State<RegistrationScreen> {
  final name=TextEditingController();
  String? error;
  @override void dispose(){name.dispose();super.dispose();}
  void register(){
    final value=name.text.trim();
    if(value.isEmpty){setState(()=>error='Введи имя, чтобы начать');return;}
    widget.state.name=value;widget.state.profileRegistered=true;widget.state.update();
  }
  @override Widget build(BuildContext context)=>Scaffold(body:Stack(fit:StackFit.expand,children:[
    ParallaxBackground(asset:'assets/backgrounds/sakura_valley.jpg',enabled:widget.state.backgroundMotion),
    Container(color:const Color(0x88180b30)),
    if(widget.state.particles) const SparkleField(count:14),
    SafeArea(child:Center(child:SingleChildScrollView(padding:const EdgeInsets.all(16),child:ConstrainedBox(constraints:const BoxConstraints(maxWidth:650),child:ValleyPanel(child:LayoutBuilder(builder:(context,box){
      final art=Image.asset('assets/pets/shadow_cat_form1.png',height:150,fit:BoxFit.contain);
      final form=Column(crossAxisAlignment:CrossAxisAlignment.stretch,mainAxisSize:MainAxisSize.min,children:[
        const Text('ДОБРО ПОЖАЛОВАТЬ',style:TextStyle(color:ValleyColors.gold,fontSize:12,letterSpacing:2,fontWeight:FontWeight.bold)),
        const Text('Твоя история в долине',style:TextStyle(color:ValleyColors.text,fontSize:24,fontWeight:FontWeight.bold)),
        const SizedBox(height:5),const Text('Как тебя будут звать духи?',style:TextStyle(color:ValleyColors.muted)),const SizedBox(height:12),
        TextField(controller:name,maxLength:18,textCapitalization:TextCapitalization.words,textInputAction:TextInputAction.done,onSubmitted:(_)=>register(),decoration:InputDecoration(labelText:'Имя игрока',errorText:error)),
        FilledButton(onPressed:register,child:const Text('Начать путешествие')),
        const SizedBox(height:5),const Text('Локальный профиль на этом устройстве. Входа через интернет пока нет.',style:TextStyle(color:ValleyColors.muted,fontSize:11)),
      ]);
      return box.maxWidth<420 ? Column(mainAxisSize:MainAxisSize.min,children:[art,form]) : Row(children:[SizedBox(width:150,child:art),const SizedBox(width:20),Expanded(child:form)]);
    })))))),
  ]));
}
