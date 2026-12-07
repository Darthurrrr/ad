import 'dart:async';
import 'dart:ui' show Offset;
import 'package:flutter/services.dart';

/// One broadcast channel is shared by every visible background and pet.
abstract final class MotionSensor {
  static const EventChannel _channel = EventChannel('lunar_valley/background_motion');
  static final Stream<dynamic> samples = _channel.receiveBroadcastStream();

  /// Ignores malformed, non-finite and unsupported platform events.
  static Offset? parse(dynamic event) {
    Offset value;
    if (event is Offset) {
      value = event;
    } else if (event is List && event.length >= 2 && event[0] is num && event[1] is num) {
      value = Offset((event[0] as num).toDouble(), (event[1] as num).toDouble());
    } else {
      return null;
    }
    return value.dx.isFinite && value.dy.isFinite ? value : null;
  }
}
