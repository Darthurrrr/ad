import 'package:flutter/widgets.dart';

/// Optional bridge between a training screen and the app's music controller.
/// A game can also be embedded without a music player (e.g. in widget tests).
class TrainingMusicScope extends InheritedWidget {
  const TrainingMusicScope({super.key,required this.onTrainingChanged,this.onShopChanged,required super.child});
  final ValueChanged<bool> onTrainingChanged;
  final ValueChanged<bool>? onShopChanged;
  static TrainingMusicScope? maybeOf(BuildContext context)=>context.dependOnInheritedWidgetOfExactType<TrainingMusicScope>();
  @override bool updateShouldNotify(TrainingMusicScope oldWidget)=>oldWidget.onTrainingChanged!=onTrainingChanged || oldWidget.onShopChanged!=onShopChanged;
}
