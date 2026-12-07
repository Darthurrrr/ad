import 'package:flutter/widgets.dart';
import 'model.dart';

/// Makes the saved motion preference available to art inside route dialogs.
class BackgroundMotionScope extends InheritedNotifier<ValleyState> {
  const BackgroundMotionScope({super.key, required ValleyState state, required super.child}) : super(notifier:state);

  static bool enabledOf(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<BackgroundMotionScope>()?.notifier?.backgroundMotion ?? false;
}
