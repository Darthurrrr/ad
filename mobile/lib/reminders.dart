import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'model.dart';

/// Plans local Android reminders from saved game state. No network or accounts.
class ReminderPlan {
  const ReminderPlan({required this.enabled, required this.checkinDay, required this.streakDeadline, required this.mailDeadline});
  final bool enabled;
  final String checkinDay;
  final DateTime? streakDeadline, mailDeadline;

  factory ReminderPlan.fromState(ValleyState state, DateTime now) {
    final pending=state.availableMail.where((m)=>!state.mailRewardClaimed(m.id))
      .map(state.mailDeadline).where((deadline)=>deadline.isAfter(now)).toList()..sort();
    final streak=state.streakDeadline;
    return ReminderPlan(enabled:state.remindersEnabled,checkinDay:state.checkinLast.length>=10?state.checkinLast.substring(0,10):'',
      streakDeadline:streak!=null && streak.isAfter(now)?streak:null,mailDeadline:pending.isEmpty?null:pending.first);
  }
  Map<String,Object> toMap()=>{'enabled':enabled,'checkinDay':checkinDay,
    'streakDeadline':streakDeadline?.millisecondsSinceEpoch ?? 0,
    'mailDeadline':mailDeadline?.millisecondsSinceEpoch ?? 0};
}

class ReminderService {
  static const _channel=MethodChannel('lunar_valley/reminders');
  static bool get supported => !kIsWeb && defaultTargetPlatform==TargetPlatform.android;
  static Future<bool> requestPermission() async {
    if(!supported) return false;
    try {return await _channel.invokeMethod<bool>('requestPermission') ?? false;}
    on PlatformException {return false;} on MissingPluginException {return false;}
  }
  /// Null means no system prompt was necessary (older Android or already granted).
  static Future<bool?> requestInitialPermission() async {
    if(!supported) return null;
    try {return await _channel.invokeMethod<bool>('requestInitialPermission');}
    on PlatformException {return null;} on MissingPluginException {return null;}
  }
  static Future<bool> testNotification() async {
    if(!supported) return false;
    try {return await _channel.invokeMethod<bool>('testNotification') ?? false;}
    on PlatformException {return false;} on MissingPluginException {return false;}
  }
  static Future<void> openSettings() async {
    if(!supported) return;
    try {await _channel.invokeMethod<void>('openSettings');}
    on PlatformException catch (_) {} on MissingPluginException catch (_) {}
  }
  static Future<void> sync(ValleyState state) async {
    if(!supported) return;
    try {await _channel.invokeMethod<void>('sync',ReminderPlan.fromState(state,DateTime.now()).toMap());}
    on PlatformException catch (_) {} on MissingPluginException catch (_) {}
  }
}
