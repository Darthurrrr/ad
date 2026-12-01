import 'dart:math';
import 'package:flutter/material.dart';

/// Each puzzle differs along exactly one HSV component.
enum ShadeDifference { hue, saturation, brightness }

class ShadePuzzle {
  const ShadePuzzle({required this.base,required this.odd,required this.oddIndex,required this.difference});
  final HSVColor base,odd;
  final int oddIndex;
  final ShadeDifference difference;
  static ShadePuzzle create(Random random,int round) {
    final difference=ShadeDifference.values[(round-1)%3];
    // Keep away from HSV limits so every difference remains visible.
    final base=HSVColor.fromAHSV(1,random.nextDouble()*360,.52+random.nextDouble()*.12,.60+random.nextDouble()*.13);
    final difficulty=min(1.0,(round-1)/9);
    final odd=switch(difference) {
      ShadeDifference.hue => base.withHue((base.hue+32-difficulty*10)%360),
      ShadeDifference.saturation => base.withSaturation(base.saturation+.28-difficulty*.08),
      ShadeDifference.brightness => base.withValue(base.value+.26-difficulty*.07),
    };
    return ShadePuzzle(base:base,odd:odd,oddIndex:random.nextInt(16),difference:difference);
  }
}

/// Append one step per completed stage; the four cells are numbered 0..3.
class CrystalSequence {
  CrystalSequence(this.random);
  final Random random;
  final List<int> _steps=[];
  List<int> get steps => List.unmodifiable(_steps);
  void advance() => _steps.add(random.nextInt(4));
  void reset() => _steps.clear();
}
