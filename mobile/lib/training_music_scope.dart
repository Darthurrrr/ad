import 'package:flutter/widgets.dart';

/// Optional bridge between a training screen and the app's music controller.
/// A game can also be embedded without a music player (e.g. in widget tests).
class TrainingMusicScope extends InheritedWidget {
  const TrainingMusicScope({super.key,required this.onTrainingChanged,this.onShopChanged,this.onPianoChanged,required super.child});
  final ValueChanged<bool> onTrainingChanged;
  final ValueChanged<bool>? onShopChanged;
  final ValueChanged<bool>? onPianoChanged;
  static TrainingMusicScope? maybeOf(BuildContext context)=>context.dependOnInheritedWidgetOfExactType<TrainingMusicScope>();
  @override bool updateShouldNotify(TrainingMusicScope oldWidget)=>oldWidget.onTrainingChanged!=onTrainingChanged || oldWidget.onShopChanged!=onShopChanged || oldWidget.onPianoChanged!=onPianoChanged;
}
