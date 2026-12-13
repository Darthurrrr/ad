import 'package:flutter/material.dart';
import 'app_theme.dart';
import 'model.dart';
import 'parallax_background.dart';
import 'ranking.dart';

class NovaTopic {
  const NovaTopic(this.id,this.question);
  final String id,question;
}
const novaTopics = <NovaTopic>[
  NovaTopic('progress','Как я справляюсь?'),
  NovaTopic('ranking','Как устроен рейтинг?'),
  NovaTopic('games','Как тренироваться?'),
  NovaTopic('journey','Что дальше на Пути?'),
  NovaTopic('pets','Как растут питомцы?'),
  NovaTopic('story','Расскажи о себе'),
];

String novaAnswer(String topic,ValleyState state) {
  switch(topic) {
    case 'progress':
      if(state.gamesPlayed==0) return '${state.name}, ты ещё не завершил ни одной тренировки. Выбери испытание на Пути — начнём вместе!';
      final recent=state.history.whereType<Map>().where((h)=>h['accuracy'] is num).toList();
      final average=recent.isEmpty?null:(recent.map((h)=>(h['accuracy'] as num).toDouble()).reduce((a,b)=>a+b)/recent.length).round();
      final avgText=average==null?'История пока недоступна.':'Средняя точность за последние ${recent.length} тренировок — $average%.';
      return '${state.name}, завершено тренировок: ${state.gamesPlayed}. Последняя точность — ${state.lastAccuracy}%. $avgText Не торопись: регулярность важнее идеального результата.';
    case 'ranking':
      return 'В тренировочном рейтинге соперники — боты, а не реальные игроки. За каждую завершённую тренировку ты получаешь 10 очков. Сейчас у тебя ${rankingScore(state)} очков и ${rankingPlace(state)} место из ${rankingBots.length+1}. При равенстве ты выше бота.';
    case 'games':
      return 'Нажми «Начать игру» на главном экране и выбери доступный узел Пути. Перед испытанием появятся правила. Можно тренироваться в своём темпе и попробовать разные задания.';
    case 'journey':
      return 'На Пути пройдено узлов: ${state.journeyCompleted}. Двигайся к следующему открытому испытанию; каждые четыре узла открывают следующий остров.';
    case 'pets':
      return 'Выбранный питомец — ${state.pet.name}. Тренировки дают ему опыт, а новые формы открываются на нужном уровне с камнем эволюции. Его день рождения можно посмотреть в коллекции.';
    case 'story':
      return 'Я Нова, твой проводник в Лунной долине. Я встретил тебя после пробуждения и помог найти первое яйцо. Давай и дальше исследовать острова вместе!';
    default:
      return 'Выбери один из вопросов, и я постараюсь помочь.';
  }
}

class _Message {
  const _Message(this.text,{this.player=false});
  final String text;
  final bool player;
}

/// Scripted, offline conversation; the transcript lives only while open.
class NovaChatScreen extends StatefulWidget {
  const NovaChatScreen({super.key,required this.state});
  final ValleyState state;
  @override State<NovaChatScreen> createState()=>_NovaChatScreenState();
}
class _NovaChatScreenState extends State<NovaChatScreen> {
  final _scroll=ScrollController();
  final _messages=<_Message>[const _Message('Привет! Выбери вопрос — расскажу о наших приключениях и твоих тренировках.')];
  @override void dispose(){_scroll.dispose();super.dispose();}
  void _ask(NovaTopic topic) {
    setState(() {
      _messages.add(_Message(topic.question,player:true));
      _messages.add(_Message(novaAnswer(topic.id,widget.state)));
      if(_messages.length>31) _messages.removeRange(0,_messages.length-31);
    });
    WidgetsBinding.instance.addPostFrameCallback((_){
      if(mounted && _scroll.hasClients) _scroll.jumpTo(_scroll.position.maxScrollExtent);
    });
  }
  @override Widget build(BuildContext context)=>Scaffold(body:Stack(fit:StackFit.expand,children:[
    ParallaxBackground(asset:'assets/backgrounds/prologue_world.png',enabled:widget.state.backgroundMotion),
    const ColoredBox(color:Color(0xc51c1033)),
    SafeArea(child:Padding(padding:const EdgeInsets.all(8),child:Column(children:[
      Row(children:[IconButton(tooltip:'Назад',onPressed:()=>Navigator.pop(context),icon:const Icon(Icons.arrow_back)),
        const Expanded(child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[Text('Разговор с Новой',style:TextStyle(color:ValleyColors.gold,fontSize:18,fontWeight:FontWeight.bold)),Text('Готовые вопросы · без сети',style:TextStyle(color:ValleyColors.muted,fontSize:11))]))]),
      Expanded(child:Row(crossAxisAlignment:CrossAxisAlignment.stretch,children:[
        SizedBox(width:100,child:Image.asset('assets/ui/nova/nova_happy.png',fit:BoxFit.contain,alignment:Alignment.bottomCenter)),
        const SizedBox(width:8),
        Expanded(child:Column(crossAxisAlignment:CrossAxisAlignment.stretch,children:[
          Expanded(child:Container(decoration:BoxDecoration(color:const Color(0xd027193d),borderRadius:BorderRadius.circular(14),border:Border.all(color:ValleyColors.border)),child:ListView.builder(
            key:const ValueKey('nova-chat-messages'),controller:_scroll,padding:const EdgeInsets.all(8),itemCount:_messages.length,itemBuilder:(context,index){
              final message=_messages[index];
              return Align(alignment:message.player?Alignment.centerRight:Alignment.centerLeft,child:Container(
                constraints:const BoxConstraints(maxWidth:520),margin:const EdgeInsets.only(bottom:6),padding:const EdgeInsets.symmetric(horizontal:10,vertical:7),
                decoration:BoxDecoration(color:message.player?const Color(0xff624779):const Color(0xff3c2a57),borderRadius:BorderRadius.circular(12)),
                child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[Text(message.player?'Вы':'Нова',style:const TextStyle(fontSize:11,color:ValleyColors.gold,fontWeight:FontWeight.bold)),Text(message.text,style:const TextStyle(color:Colors.white,fontSize:13))])));
            }))),
          const SizedBox(height:5),
          SizedBox(height:48,child:ListView.separated(scrollDirection:Axis.horizontal,itemCount:novaTopics.length,separatorBuilder:(_,_)=>const SizedBox(width:5),itemBuilder:(context,index){
            final topic=novaTopics[index];
            return OutlinedButton(key:ValueKey('nova-topic-${topic.id}'),onPressed:()=>_ask(topic),child:Text(topic.question));
          })),
        ])),
      ])),
    ]))),
  ]));
}
