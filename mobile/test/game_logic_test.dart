import 'dart:math';
import 'package:flutter_test/flutter_test.dart';
import 'package:lunar_valley/game_logic.dart';

void main(){
  test('shade puzzles cycle through hue, saturation and brightness',(){
    final random=Random(42);
    for(var round=1;round<=30;round++){
      final p=ShadePuzzle.create(random,round);
      expect(p.oddIndex,inInclusiveRange(0,15));
      expect(p.difference,ShadeDifference.values[(round-1)%3]);
      expect(p.odd.toColor(),isNot(p.base.toColor()));
      switch(p.difference){
        case ShadeDifference.hue:
          expect(p.odd.hue,isNot(p.base.hue));
          expect(p.odd.saturation,p.base.saturation);
          expect(p.odd.value,p.base.value);
        case ShadeDifference.saturation:
          expect(p.odd.hue,p.base.hue);
          expect(p.odd.saturation,isNot(p.base.saturation));
          expect(p.odd.value,p.base.value);
        case ShadeDifference.brightness:
          expect(p.odd.hue,p.base.hue);
          expect(p.odd.saturation,p.base.saturation);
          expect(p.odd.value,isNot(p.base.value));
      }
    }
  });
  test('route grows by one of four cells at every stage and can reset',(){
    final route=CrystalSequence(Random(12));
    for(var length=1;length<=8;length++){
      route.advance();expect(route.steps.length,length);
      expect(route.steps.every((cell)=>cell>=0 && cell<4),isTrue);
    }
    expect(()=>route.steps.add(4),throwsUnsupportedError);
    route.reset();expect(route.steps,isEmpty);
  });
}
