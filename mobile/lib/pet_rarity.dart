import 'package:flutter/material.dart';

/// Shared, readable accent colours for rarity throughout the collection.
const petRarityColors = <String, Color>{
  'common': Color(0xffb9c7d6),
  'rare': Color(0xff79cfff),
  'epic': Color(0xffd6a4ff),
  'legendary': Color(0xffffd47b),
  'mythic': Color(0xffff98ba),
};
Color petRarityColor(String rarity) => petRarityColors[rarity] ?? petRarityColors['common']!;

const petFormNames = ['Первая форма', 'Пробуждённая форма', 'Расцветшая форма'];
const petFormDescriptions = ['Начало пути питомца.', 'Питомец открыл новую силу.', 'Питомец достиг своей последней формы.'];
