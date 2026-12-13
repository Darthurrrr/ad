import 'dart:async';
import 'package:flutter/material.dart';
import 'parallax_background.dart';
import 'app_theme.dart';
import 'model.dart';
import 'ornate_ui.dart';

/// Local system mailbox: letters and claimed attachments survive app restarts.
class MailScreen extends StatefulWidget {
  const MailScreen({super.key,required this.state});
  final ValleyState state;
  @override State<MailScreen> createState()=>_MailScreenState();
}
class _MailScreenState extends State<MailScreen> with WidgetsBindingObserver {
  String? selected;
  Timer? _clock;
  @override void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _clock=Timer.periodic(const Duration(minutes:1),(_){if(mounted) setState((){});});
    final letters=widget.state.availableMail;
    if(letters.isNotEmpty) {
      selected=letters.first.id;
      WidgetsBinding.instance.addPostFrameCallback((_){if(mounted && selected!=null) widget.state.markMailRead(selected!);});
    }
  }
  @override void didChangeAppLifecycleState(AppLifecycleState state) {
    if(state==AppLifecycleState.resumed && mounted) setState((){});
  }
  @override void dispose(){_clock?.cancel();WidgetsBinding.instance.removeObserver(this);super.dispose();}
  void select(String id){setState(()=>selected=id);widget.state.markMailRead(id);}
  @override Widget build(BuildContext context)=>AnimatedBuilder(animation:widget.state,builder:(context,_){
    final s=widget.state;
    final letters=s.availableMail;
    final found=letters.where((m)=>m.id==selected);
    final current=found.isNotEmpty?found.first:(letters.isEmpty?null:letters.first);
    if(selected!=current?.id) {
      final next=current?.id;
      WidgetsBinding.instance.addPostFrameCallback((_){
        if(!mounted || selected==next) return;
        setState(()=>selected=next);
        if(next!=null) s.markMailRead(next);
      });
    }
    return Scaffold(body:Stack(fit:StackFit.expand,children:[
      ParallaxBackground(asset:'assets/backgrounds/inventory_art.jpg',enabled:s.backgroundMotion),const ColoredBox(color:Color(0xdc160d2b)),
      SafeArea(child:Padding(padding:const EdgeInsets.all(12),child:Column(children:[
        Row(children:[IconButton(tooltip:'Назад',onPressed:()=>Navigator.pop(context),icon:const Icon(Icons.arrow_back)),const Text('ПОЧТА',style:TextStyle(color:ValleyColors.gold,fontSize:20,fontWeight:FontWeight.w900)),const Spacer(),Text('Писем: ${letters.length}',style:const TextStyle(color:ValleyColors.muted))]),
        Expanded(child:Row(crossAxisAlignment:CrossAxisAlignment.stretch,children:[
          Expanded(flex:5,child:ListView.builder(itemCount:letters.length,itemBuilder:(context,index){
            final mail=letters[index];
            final active=mail.id==current?.id,read=s.readMail.contains(mail.id),claimed=s.mailRewardClaimed(mail.id);
            return Padding(padding:const EdgeInsets.only(bottom:5),child:Material(color:active?const Color(0xdd715994):const Color(0xaa271a3d),borderRadius:BorderRadius.circular(10),child:InkWell(key:ValueKey('mail-${mail.id}'),borderRadius:BorderRadius.circular(10),onTap:()=>select(mail.id),child:Padding(padding:const EdgeInsets.all(8),child:Row(children:[
              Icon(read?Icons.mark_email_read_outlined:Icons.mark_email_unread_outlined,color:ValleyColors.gold,size:24),const SizedBox(width:8),Expanded(child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[Text(mail.title,maxLines:2,overflow:TextOverflow.ellipsis,style:const TextStyle(fontWeight:FontWeight.bold,fontSize:12)),Text(claimed?'Награда получена':'${mail.gems} алмазов',style:const TextStyle(fontSize:11,color:ValleyColors.muted))])),
              if(!claimed) const Icon(Icons.card_giftcard,color:Color(0xffffd495),size:18),
            ])))));
          })),
          const SizedBox(width:10),
          Expanded(flex:6,child:Container(key:const ValueKey('mail-detail'),padding:const EdgeInsets.all(12),decoration:BoxDecoration(color:const Color(0xc8291a41),borderRadius:BorderRadius.circular(12),border:Border.all(color:ValleyColors.border)),child:current==null
            ? const Center(child:Text('Писем нет',style:TextStyle(color:ValleyColors.muted)))
            : Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
              Text(current.title,key:const ValueKey('mail-title'),style:const TextStyle(color:ValleyColors.gold,fontSize:16,fontWeight:FontWeight.bold)),
              const SizedBox(height:3),Text('От: ${current.sender}',style:const TextStyle(color:ValleyColors.muted,fontSize:11)),
              Text('Осталось: ${festivalCountdown(s.mailDeadline(current).difference(s.mailNow))}',key:const ValueKey('mail-remaining'),style:const TextStyle(color:ValleyColors.gold,fontSize:11)),const Divider(),
              Expanded(child:SingleChildScrollView(child:Text(current.body,style:const TextStyle(color:Colors.white,fontSize:13)))),
              const SizedBox(height:5),Row(children:[const DiamondIcon(size:20),Text(' ${current.gems}'),const Spacer(),Flexible(child:FilledButton(key:const ValueKey('mail-claim'),onPressed:s.mailRewardClaimed(current.id)?null:()=>s.claimMail(current.id),child:Text(s.mailRewardClaimed(current.id)?'Получено':'Получить')))]),
            ]))),
        ])),
        const SizedBox(height:6),Row(children:[
          Flexible(child:OutlinedButton(key:const ValueKey('mail-claim-all'),onPressed:s.hasMailReward?s.claimAllMail:null,child:const Text('Получить всё'))),const SizedBox(width:8),
          Flexible(child:OutlinedButton(key:const ValueKey('mail-delete-read'),onPressed:(){s.deleteReadMail();if(selected!=null && s.deletedMail.contains(selected)) {final remaining=s.availableMail;setState(()=>selected=remaining.isEmpty?null:remaining.first.id);if(selected!=null)s.markMailRead(selected!);}},child:const Text('Удалить прочитанные'))),
        ]),
      ]))),
    ]));
  });
}
