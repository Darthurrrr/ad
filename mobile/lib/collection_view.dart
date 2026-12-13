import 'package:flutter/material.dart';
import 'app_theme.dart';
import 'model.dart';
import 'pet_rarity.dart';

class CollectionView extends StatefulWidget {
  const CollectionView({super.key,required this.state,required this.onChoose});
  final ValleyState state;
  final void Function(Pet) onChoose;
  @override State<CollectionView> createState()=>_CollectionViewState();
}
class _CollectionViewState extends State<CollectionView> {
  String availability='all',rarity='all';
  bool rareFirst=true;
  String? expandedPet;
  String _date(dynamic value) {
    final date=value is String ? DateTime.tryParse(value)?.toLocal() : null;
    if(date==null) return 'дата не сохранена';
    return '${date.day.toString().padLeft(2,'0')}.${date.month.toString().padLeft(2,'0')}.${date.year}';
  }
  @override Widget build(BuildContext context)=>AnimatedBuilder(animation:widget.state,builder:(context,_){
    final s=widget.state;
    final visible=pets.where((p)=>(p.summonable || s.owned.contains(p.id)) &&
      (availability=='all' || (availability=='owned')==s.owned.contains(p.id)) &&
      (rarity=='all' || p.rarity==rarity)).toList();
    visible.sort((a,b){final byRarity=eggRarities.indexOf(a.rarity).compareTo(eggRarities.indexOf(b.rarity));return byRarity==0?a.name.compareTo(b.name):(rareFirst?-byRarity:byRarity);});
    return Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
      Wrap(spacing:5,runSpacing:2,children:[for(final item in [('all','Все'),('owned','Получены'),('missing','Не получены')]) ChoiceChip(label:Text(item.$2),selected:availability==item.$1,onSelected:(_)=>setState(()=>availability=item.$1))]),
      Wrap(spacing:5,runSpacing:2,children:[ChoiceChip(label:const Text('Все редкости'),selected:rarity=='all',onSelected:(_)=>setState(()=>rarity='all')),for(final r in eggRarities) ChoiceChip(label:Text(rarityNames[r]!),selected:rarity==r,selectedColor:petRarityColor(r).withValues(alpha:.3),onSelected:(_)=>setState(()=>rarity=r))]),
      TextButton.icon(onPressed:()=>setState(()=>rareFirst=!rareFirst),icon:const Icon(Icons.sort),label:Text(rareFirst?'Сначала редкие':'Сначала обычные')),
      if(visible.isEmpty) const Text('Нет питомцев для выбранных фильтров.'),
      Wrap(spacing:8,runSpacing:8,children:visible.map((p){
        final owned=s.owned.contains(p.id);final data=s.petData(p.id);final accent=petRarityColor(p.rarity);
        final stage=(data['stage'] as int? ?? 0).clamp(0,p.formCount-1).toInt();
        final dates=data['evolutionDates'] is Map ? data['evolutionDates'] as Map : const {};
        final image=Image.asset(p.image(owned?(data['appearance'] as int? ?? stage):0),height:100,fit:BoxFit.contain);
        return SizedBox(width:150,child:Container(key:ValueKey('collection-${p.id}'),decoration:BoxDecoration(
          borderRadius:BorderRadius.circular(16),border:Border.all(color:accent.withValues(alpha:owned ? .8 : .4)),
          gradient:LinearGradient(begin:Alignment.topCenter,end:Alignment.bottomCenter,colors:[Color.alphaBlend(accent.withValues(alpha:owned ? .20 : .10),const Color(0xff2e2044)),const Color(0xff20172f)]),
          boxShadow:owned?[BoxShadow(color:accent.withValues(alpha:.14),blurRadius:10)]:[]),
          child:Column(children:[
            InkWell(borderRadius:BorderRadius.circular(16),onTap:owned?()=>widget.onChoose(p):null,child:Column(children:[
              const SizedBox(height:5),if(owned) image else ColorFiltered(colorFilter:const ColorFilter.matrix([.2126,.7152,.0722,0,0,.2126,.7152,.0722,0,0,.2126,.7152,.0722,0,0,0,0,0,1,0]),child:Opacity(opacity:.55,child:image)),
              Text(p.name,textAlign:TextAlign.center,style:const TextStyle(fontWeight:FontWeight.bold)),
              Text(rarityNames[p.rarity]!,style:TextStyle(color:accent,fontSize:12,fontWeight:FontWeight.bold)),
              Text('День рождения: ${birthdayLabel(p.id)}',style:const TextStyle(fontSize:10,color:ValleyColors.muted)),
              Text(owned?'Ур. ${data['level']} · форма ${stage+1}/${p.formCount}':'Пока не найден',style:const TextStyle(fontSize:11)),
              if(p.id==s.activePet && owned) const Text('Выбран',style:TextStyle(color:Colors.amberAccent,fontSize:11)),
            ])),
            if(owned && stage>0) TextButton(key:ValueKey('collection-history-${p.id}'),onPressed:()=>setState(()=>expandedPet=expandedPet==p.id?null:p.id),child:Text(expandedPet==p.id?'Скрыть историю':'История форм',style:const TextStyle(fontSize:11))),
            if(owned && expandedPet==p.id) Padding(padding:const EdgeInsets.fromLTRB(8,0,8,8),child:Column(children:[for(var i=1;i<=stage;i++) Text('Форма ${i+1}: ${_date(dates['$i'])}',textAlign:TextAlign.center,style:const TextStyle(fontSize:10,color:ValleyColors.muted))])),
            const SizedBox(height:4),
          ])));
      }).toList()),
    ]);
  });
}
