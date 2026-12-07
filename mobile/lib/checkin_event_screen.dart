import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'parallax_background.dart';
import 'app_theme.dart';
import 'effects.dart';
import 'model.dart';

/// Seven local daily gifts as a distinct event; no new expiry or reward rules.
class CheckinEventScreen extends StatelessWidget {
  const CheckinEventScreen({super.key,required this.state,required this.now,required this.play,required this.onSelectEvent});
  final ValleyState state;final DateTime now;final void Function(String) play;final ValueChanged<int> onSelectEvent;

  int get _daysSinceClaim {
    final last=DateTime.tryParse(state.checkinLast);
    if(last==null)return 999999;
    return DateTime.utc(now.year,now.month,now.day).difference(DateTime.utc(last.year,last.month,last.day)).inDays;
  }
  int get _claimedThrough {
    final difference=_daysSinceClaim;
    if(difference<=0 && difference>-999999)return state.checkinDay;
    if(difference==1 && state.checkinDay<7)return state.checkinDay;
    return 0;
  }
  @override Widget build(BuildContext context){
    final available=state.canClaimCheckin(now)?state.nextCheckinDay(now):null;
    final festival=FestivalWindow(now);
    final festivalReady=festival.active && state.festivalGames(now)>=3 && state.festivalClaimed!=festival.key;
    return Scaffold(body:Stack(fit:StackFit.expand,children:[
      ParallaxBackground(asset:'assets/backgrounds/quest_moon_valley.png',enabled:state.backgroundMotion),
      const DecoratedBox(decoration:BoxDecoration(gradient:LinearGradient(begin:Alignment.topCenter,end:Alignment.bottomCenter,colors:[Color(0x6622153c),Color(0x77262051),Color(0xa31b1237)]))),
      if(state.particles) const SparkleField(count:12,color:Color(0xffffe1b0)),
      SafeArea(child:Padding(padding:const EdgeInsets.symmetric(horizontal:10,vertical:6),child:Column(children:[
        SizedBox(height:40,child:Row(children:[
          const Icon(Icons.auto_awesome,color:ValleyColors.gold,size:21),const SizedBox(width:8),
          const Expanded(child:Text('СОБЫТИЯ',style:TextStyle(color:ValleyColors.gold,fontSize:17,fontWeight:FontWeight.w900))),
          IconButton(tooltip:'Закрыть',onPressed:()=>Navigator.pop(context),icon:const Icon(Icons.close,color:Colors.white)),
        ])),
        Expanded(child:LayoutBuilder(builder:(context,box){
          final side=math.min(160.0,math.max(105.0,box.maxWidth*.20));
          return Row(crossAxisAlignment:CrossAxisAlignment.stretch,children:[
            SizedBox(width:side,child:Container(decoration:BoxDecoration(gradient:const LinearGradient(begin:Alignment.topCenter,end:Alignment.bottomCenter,colors:[Color(0xdd3e2164),Color(0xdd1c1038)]),borderRadius:BorderRadius.circular(14),border:Border.all(color:const Color(0xffb697e5)),boxShadow:const [BoxShadow(color:Color(0x8809001a),blurRadius:9)]),child:ListView(padding:const EdgeInsets.all(5),children:[
              _tab(0,'Лунный фестиваль',Icons.nights_stay,festivalReady),
              _tab(1,'Звёздная неделя',Icons.auto_awesome,state.weeklyRewardReady(now)),
              _tab(2,'Семь подарков',Icons.card_giftcard,available!=null),
            ]))),
            const SizedBox(width:8),
            Expanded(child:LayoutBuilder(builder:(context,content){
              final heroWidth=content.maxWidth>=390?math.min(190.0,content.maxWidth*.29):0.0;
              return Row(crossAxisAlignment:CrossAxisAlignment.stretch,children:[
                if(heroWidth>0) SizedBox(width:heroWidth,child:Align(alignment:Alignment.bottomCenter,child:Image.asset('assets/ui/nova/nova_large.png',key:const ValueKey('checkin-nova'),fit:BoxFit.contain))),
                Expanded(child:SingleChildScrollView(padding:const EdgeInsets.fromLTRB(3,2,3,8),child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
                  const Center(child:Text('Семь подарков долины',textAlign:TextAlign.center,style:TextStyle(color:Colors.white,fontSize:21,fontWeight:FontWeight.w900,shadows:[Shadow(color:Colors.black,blurRadius:6)]))),
                  const SizedBox(height:2),
                  Center(child:Container(padding:const EdgeInsets.symmetric(horizontal:10,vertical:3),decoration:BoxDecoration(color:const Color(0xaa25133f),borderRadius:BorderRadius.circular(20),border:Border.all(color:const Color(0xffbd91dd))),child:Text(available!=null?'Сегодня доступен подарок · день $available':'Следующий подарок завтра · ${festivalCountdown(DateTime(now.year,now.month,now.day+1).difference(now))}',style:const TextStyle(color:Color(0xffffdf9e),fontSize:11,fontWeight:FontWeight.bold)))),
                  const Center(child:Text('Заходи каждый день: после пропуска цепочка начинается заново.',textAlign:TextAlign.center,style:TextStyle(color:Color(0xffe7dcf0),fontSize:10))),
                  const SizedBox(height:7),
                  LayoutBuilder(builder:(context,grid){
                    final cellHeight=math.max(70.0,math.min(100.0,(box.maxHeight-100)/2));
                    return SizedBox(height:cellHeight*2+6,child:Row(crossAxisAlignment:CrossAxisAlignment.stretch,children:[
                      Expanded(flex:3,child:Column(children:[
                        for(final base in [1,4]) ...[
                          if(base==4) const SizedBox(height:6),
                          SizedBox(height:cellHeight,child:Row(children:[for(var day=base;day<base+3;day++) ...[
                            if(day>base) const SizedBox(width:5),Expanded(child:_gift(day,available)),
                          ]])),
                        ],
                      ])),
                      const SizedBox(width:5),Expanded(child:_gift(7,available)),
                    ]));
                  }),
                  const SizedBox(height:5),
                  Text(available==null?'Сегодняшняя награда получена':'Коснись выделенной карточки, чтобы получить подарок.',style:const TextStyle(color:Colors.white,fontSize:11)),
                ]))),
              ]);
            })),
          ]);
        })),
      ]))),
    ]));
  }
  Widget _tab(int index,String title,IconData icon,bool hasReward){
    final selected=index==2;
    return Padding(padding:const EdgeInsets.only(bottom:5),child:Material(color:Colors.transparent,child:InkWell(
      key:ValueKey(index==0?'event-festival':index==1?'event-weekly':'event-checkin'),borderRadius:BorderRadius.circular(12),onTap:()=>onSelectEvent(index),
      child:Container(padding:const EdgeInsets.symmetric(horizontal:7,vertical:9),decoration:BoxDecoration(
        gradient:LinearGradient(colors:selected?[const Color(0xffffd991),const Color(0xffffb668)]:[const Color(0xaa4c2b74),const Color(0xaa24163e)]),
        borderRadius:BorderRadius.circular(12),border:Border.all(color:selected?const Color(0xffffe3aa):const Color(0xff9a72c6)),
        boxShadow:selected?const [BoxShadow(color:Color(0x66ffb96b),blurRadius:8)]:[]),child:Row(children:[
        Icon(icon,size:18,color:selected?const Color(0xff4b365b):ValleyColors.gold),const SizedBox(width:5),
        Expanded(child:Text(title,maxLines:2,style:TextStyle(fontSize:11,fontWeight:FontWeight.bold,color:selected?const Color(0xff392b4c):Colors.white))),
        if(hasReward) const _RewardMark(),
      ])),
    )));
  }
  Widget _gift(int day,int? available){
    final claimed=day<=_claimedThrough;final active=day==available;
    final epic=pets.where((p)=>p.rarity=='epic' && p.summonable && !state.owned.contains(p.id));
    final item=day==7?(epic.isEmpty?'assets/ui/summon/diamond.png':'assets/pets/reward/${epic.first.id}.png'):
      day.isOdd?'assets/ui/summon/diamond.png':'assets/ui/coin_icon.png';
    final value=switch(day){1=>'5 ♦',2=>'100 монет',3=>'10 ♦',4=>'150 монет',5=>'15 ♦',6=>'250 монет',_=>claimed?'Награда':epic.isEmpty?'20 ♦':'Эпический дух'};
    final status=claimed?'Получено':active?'Забрать':'День $day';
    return Semantics(button:active,enabled:active,label:'День $day, $value, $status',child:Material(color:Colors.transparent,child:InkWell(
      key:ValueKey('checkin-day-$day'),borderRadius:BorderRadius.circular(8),onTap:active?(){if(state.claimCheckin(now))play('reward');}:null,
      child:Container(decoration:BoxDecoration(
        gradient:LinearGradient(begin:Alignment.topCenter,end:Alignment.bottomCenter,colors:day==7?[const Color(0xffd49355),const Color(0xff704172)]:[const Color(0xff5a3985),const Color(0xff2a194e)]),
        borderRadius:BorderRadius.circular(10),border:Border.all(color:active||day==7?const Color(0xffffdc82):const Color(0xffa984da),width:active||day==7?2:1),
        boxShadow:active||day==7?const [BoxShadow(color:Color(0x66ffd27b),blurRadius:9)]:const [BoxShadow(color:Color(0x77390067),blurRadius:5)],
      ),child:Stack(children:[
        Padding(padding:const EdgeInsets.symmetric(horizontal:3,vertical:4),child:Column(children:[
          Text('День $day',style:const TextStyle(color:Colors.white,fontSize:10,fontWeight:FontWeight.bold)),
          Expanded(child:Opacity(opacity:claimed ? .45 : 1,child:day==7 && claimed?const Icon(Icons.card_giftcard,color:Colors.white,size:28):Image.asset(item,fit:BoxFit.contain))),
          FittedBox(fit:BoxFit.scaleDown,child:Text(value,style:const TextStyle(color:Colors.white,fontSize:11,fontWeight:FontWeight.w800))),
          Container(padding:const EdgeInsets.symmetric(horizontal:7,vertical:1),decoration:BoxDecoration(color:const Color(0x99301855),borderRadius:BorderRadius.circular(9),border:Border.all(color:const Color(0x999e79bd))),child:Text(status,style:TextStyle(color:active?const Color(0xffffe3a3):const Color(0xffe5dbec),fontSize:9,fontWeight:FontWeight.bold))),
        ])),
        if(active) Positioned(key:ValueKey('checkin-available-$day'),right:2,top:2,child:const _RewardMark()),
        if(claimed) Positioned(key:ValueKey('checkin-claimed-$day'),right:3,top:2,child:const Icon(Icons.check_circle,color:Color(0xffb8ead9),size:16)),
      ])),
    )));
  }
}
class _RewardMark extends StatelessWidget {
  const _RewardMark();
  @override Widget build(BuildContext context)=>Container(width:15,height:15,alignment:Alignment.center,decoration:const BoxDecoration(color:Color(0xffd8435e),shape:BoxShape.circle),child:const Text('!',style:TextStyle(color:Colors.white,fontSize:11,height:1,fontWeight:FontWeight.w900)));
}
