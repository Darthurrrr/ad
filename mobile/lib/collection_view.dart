import 'package:flutter/material.dart';
import 'app_theme.dart';
import 'model.dart';

class CollectionView extends StatefulWidget {
  const CollectionView({super.key,required this.state,required this.onChoose});
  final ValleyState state;
  final void Function(Pet) onChoose;
  @override State<CollectionView> createState()=>_CollectionViewState();
}
class _CollectionViewState extends State<CollectionView> {
  String availability='all',rarity='all';
  bool rareFirst=true;
  @override Widget build(BuildContext context)=>AnimatedBuilder(animation:widget.state,builder:(context,_){
    final s=widget.state;
    final visible=pets.where((p)=>(p.summonable || s.owned.contains(p.id)) &&
      (availability=='all' || (availability=='owned')==s.owned.contains(p.id)) &&
      (rarity=='all' || p.rarity==rarity)).toList();
    visible.sort((a,b){final byRarity=eggRarities.indexOf(a.rarity).compareTo(eggRarities.indexOf(b.rarity));return byRarity==0?a.name.compareTo(b.name):(rareFirst?-byRarity:byRarity);});
    return Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
      Wrap(spacing:5,runSpacing:2,children:[for(final item in [('all','Все'),('owned','Получены'),('missing','Не получены')]) ChoiceChip(label:Text(item.$2),selected:availability==item.$1,onSelected:(_)=>setState(()=>availability=item.$1))]),
      Wrap(spacing:5,runSpacing:2,children:[ChoiceChip(label:const Text('Все редкости'),selected:rarity=='all',onSelected:(_)=>setState(()=>rarity='all')),for(final r in eggRarities) ChoiceChip(label:Text(rarityNames[r]!),selected:rarity==r,onSelected:(_)=>setState(()=>rarity=r))]),
      TextButton.icon(onPressed:()=>setState(()=>rareFirst=!rareFirst),icon:const Icon(Icons.sort),label:Text(rareFirst?'Сначала редкие':'Сначала обычные')),
      if(visible.isEmpty) const Text('Нет питомцев для выбранных фильтров.'),
      Wrap(spacing:8,runSpacing:8,children:visible.map((p){
        final owned=s.owned.contains(p.id);final data=s.petData(p.id);
        final image=Image.asset(p.image(owned?(data['appearance'] as int? ?? data['stage'] as int? ?? 0):0),height:100,fit:BoxFit.contain);
        return SizedBox(width:150,child:Card(child:InkWell(onTap:owned?()=>widget.onChoose(p):null,child:Column(children:[
          if(owned) image else ColorFiltered(colorFilter:const ColorFilter.matrix([.2126,.7152,.0722,0,0,.2126,.7152,.0722,0,0,.2126,.7152,.0722,0,0,0,0,0,1,0]),child:Opacity(opacity:.55,child:image)),
          Text(p.name),Text(rarityNames[p.rarity]!,style:const TextStyle(color:ValleyColors.gold)),
          Text(owned?'Ур. ${data['level']} · форма ${(data['stage'] as int)+1}/${p.formCount}':'Пока не найден',style:const TextStyle(fontSize:11)),
          if(p.id==s.activePet) const Text('Выбран',style:TextStyle(color:Colors.amberAccent)),
        ]))));
      }).toList()),
    ]);
  });
}
