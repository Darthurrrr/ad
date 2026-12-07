import 'package:flutter/material.dart';
import 'parallax_background.dart';
import 'app_theme.dart';
import 'model.dart';
import 'ornate_ui.dart';

class ShopScreen extends StatefulWidget {
  const ShopScreen({super.key,required this.state});
  final ValleyState state;
  @override State<ShopScreen> createState()=>_ShopScreenState();
}
class _ShopScreenState extends State<ShopScreen> {
  int tab=0;
  String error='';
  final promo=TextEditingController();
  @override void dispose(){promo.dispose();super.dispose();}
  void action(bool ok,{bool coins=false}){setState(()=>error=ok?'':coins?'Недостаточно монет.':'Недостаточно алмазов.');}
  @override Widget build(BuildContext context)=>AnimatedBuilder(animation:widget.state,builder:(context,_){
    final s=widget.state;
    Widget item(Widget icon,String title,String subtitle,String actionText,VoidCallback action)=>Container(
      margin:const EdgeInsets.only(bottom:8),padding:const EdgeInsets.all(9),decoration:BoxDecoration(color:const Color(0xd034214b),borderRadius:BorderRadius.circular(14),border:Border.all(color:const Color(0x889f7cba))),
      child:Row(children:[SizedBox(width:38,height:38,child:Center(child:icon)),const SizedBox(width:9),Expanded(child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[Text(title,style:const TextStyle(fontWeight:FontWeight.bold)),Text(subtitle,style:const TextStyle(color:ValleyColors.muted,fontSize:11))])),
        FilledButton(onPressed:action,child:Text(actionText))]));
    return Scaffold(body:Stack(fit:StackFit.expand,children:[
      ParallaxBackground(asset:'assets/backgrounds/shop_art.jpg',enabled:s.backgroundMotion),const ColoredBox(color:Color(0xbb180e2b)),
      SafeArea(child:Padding(padding:const EdgeInsets.all(12),child:Column(children:[
        Row(children:[IconButton(tooltip:'Назад',onPressed:()=>Navigator.pop(context),icon:const Icon(Icons.arrow_back)),const Text('МАГАЗИН',style:TextStyle(fontSize:20,fontWeight:FontWeight.w900)),const Spacer(),const DiamondIcon(size:23),Text(' ${s.gems}  '),Image.asset('assets/ui/coin_icon.png',width:23,height:23,fit:BoxFit.contain),Text(' ${s.coins}')]),
        Expanded(child:Row(crossAxisAlignment:CrossAxisAlignment.start,children:[
          SizedBox(width:140,child:Column(children:[
            for(final entry in [(0,'Предметы',Icons.inventory_2),(1,'Обмен и промокоды',Icons.card_giftcard)]) Padding(padding:const EdgeInsets.only(bottom:5),child:ListTile(selected:tab==entry.$1,selectedTileColor:const Color(0xff654681),shape:RoundedRectangleBorder(borderRadius:BorderRadius.circular(12)),leading:Icon(entry.$3,color:ValleyColors.gold),title:Text(entry.$2,style:const TextStyle(fontSize:12)),onTap:()=>setState((){tab=entry.$1;error='';}))),
          ])),const SizedBox(width:10),
          Expanded(child:SingleChildScrollView(child:Column(crossAxisAlignment:CrossAxisAlignment.stretch,children:[
            Text(tab==0?'Предметы долины':'Обмен и промокоды',style:const TextStyle(fontSize:18,fontWeight:FontWeight.bold,color:ValleyColors.gold)),
            if(tab==1) const Text('Промокоды действуют один раз в этом сохранении.',style:TextStyle(color:ValleyColors.muted,fontSize:12)),
            if(error.isNotEmpty) Padding(padding:const EdgeInsets.all(8),child:Text(error,style:const TextStyle(color:Color(0xffffa9bc)))),
            const SizedBox(height:8),
            if(tab==0) ...[
              item(Image.asset('assets/ui/summon/egg.png',fit:BoxFit.contain),'Серебряное яйцо','Может улучшиться до мифического','60 ♦',()=>action(s.buyEgg())),
              item(const Icon(Icons.ac_unit,color:Colors.cyanAccent),'Заморозка серии','Защищает один пропущенный день','4000 монет',()=>action(s.buyItem('streakFreeze',4000,coinsCurrency:true),coins:true)),
              for(final e in [('xp15','Ускоритель ×1,5',4000),('xp2','Ускоритель ×2',7000),('xp3','Ускоритель ×3',12000)]) item(const Icon(Icons.bolt,color:ValleyColors.gold),e.$2,'Опыт игрока и питомца · 1 час','${e.$3} монет',()=>action(s.buyItem(e.$1,e.$3,coinsCurrency:true),coins:true)),
            ] else ...[
              Row(children:[Expanded(child:TextField(key:const ValueKey('promo-input'),controller:promo,decoration:const InputDecoration(labelText:'Промокод'),onSubmitted:(_)=>setState(()=>error=s.redeemPromo(promo.text)))),const SizedBox(width:8),FilledButton(key:const ValueKey('promo-submit'),onPressed:()=>setState(()=>error=s.redeemPromo(promo.text)),child:const Text('Применить'))]),
              const SizedBox(height:8),
              item(const Icon(Icons.swap_horiz,color:ValleyColors.gold),'Обмен алмазов','1 алмаз → 100 монет','Обменять',()=>action(s.exchangeGemsForCoins())),
            ],
          ]))),
        ])),
      ]))),
    ]));
  });
}
