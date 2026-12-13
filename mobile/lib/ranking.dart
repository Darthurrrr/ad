import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'app_theme.dart';
import 'model.dart';

/// Offline training ladder: scores are fixed targets, not real players.
class RankingEntry {
  const RankingEntry(this.name, this.score, {this.isPlayer=false});
  final String name;
  final int score;
  final bool isPlayer;
}

const rankingBots = <RankingEntry>[
  RankingEntry('Лунный след', 600),
  RankingEntry('Искорка', 440),
  RankingEntry('Северный ветер', 310),
  RankingEntry('Звёздочка', 200),
  RankingEntry('Лисёнок', 120),
  RankingEntry('Туман', 60),
  RankingEntry('Капелька', 20),
];

int rankingScore(ValleyState state) => math.max(0,state.gamesPlayed)*10;
List<RankingEntry> rankingEntries(ValleyState state) {
  final entries=[...rankingBots,RankingEntry(state.name,rankingScore(state),isPlayer:true)];
  entries.sort((a,b) {
    final byScore=b.score.compareTo(a.score);
    if(byScore!=0) return byScore;
    if(a.isPlayer!=b.isPlayer) return a.isPlayer ? -1 : 1;
    return a.name.compareTo(b.name);
  });
  return entries;
}
int rankingPlace(ValleyState state) => rankingEntries(state).indexWhere((e)=>e.isPlayer)+1;

class RankingBoard extends StatelessWidget {
  const RankingBoard({super.key,required this.state});
  final ValleyState state;
  @override Widget build(BuildContext context) {
    final entries=rankingEntries(state);
    return Column(crossAxisAlignment:CrossAxisAlignment.stretch,children:[
      const Text('Тренировочный рейтинг',style:TextStyle(color:ValleyColors.gold,fontSize:18,fontWeight:FontWeight.bold)),
      const Text('Соперники — боты с постоянными результатами, не реальные игроки. За каждую завершённую тренировку — 10 очков. При равенстве вы выше бота.',style:TextStyle(color:ValleyColors.muted,fontSize:12)),
      const SizedBox(height:8),
      Text('Ваше место: ${rankingPlace(state)} / ${entries.length} · Очки: ${rankingScore(state)}',key:const ValueKey('ranking-summary'),style:const TextStyle(color:Colors.white,fontWeight:FontWeight.bold)),
      const SizedBox(height:5),
      for(var i=0;i<entries.length;i++) Card(
        key:ValueKey(entries[i].isPlayer?'ranking-player':'ranking-bot-$i'),
        color:entries[i].isPlayer?const Color(0xff624678):null,
        child:ListTile(dense:true,leading:CircleAvatar(backgroundColor:const Color(0xff503367),child:Text('${i+1}',style:const TextStyle(color:ValleyColors.gold))),
          title:Text(entries[i].isPlayer?'${entries[i].name} · Вы':'${entries[i].name} · бот',overflow:TextOverflow.ellipsis),
          trailing:Text('${entries[i].score}',style:const TextStyle(color:ValleyColors.gold,fontWeight:FontWeight.bold))),
      ),
    ]);
  }
}
