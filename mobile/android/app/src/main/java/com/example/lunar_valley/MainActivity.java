package com.example.lunar_valley;

import androidx.annotation.NonNull;
import android.content.Context;
import android.hardware.Sensor;
import android.hardware.SensorEvent;
import android.hardware.SensorEventListener;
import android.hardware.SensorManager;
import android.view.Surface;
import java.util.Arrays;
import io.flutter.plugin.common.EventChannel;
import io.flutter.embedding.android.FlutterActivity;
import io.flutter.embedding.engine.FlutterEngine;
import io.flutter.plugin.common.MethodChannel;

public class MainActivity extends FlutterActivity {
    @Override public void configureFlutterEngine(@NonNull FlutterEngine engine) {
        super.configureFlutterEngine(engine);
        new MethodChannel(engine.getDartExecutor().getBinaryMessenger(), "lunar_valley/streak_icon")
            .setMethodCallHandler((call, result) -> {
                if (call.method.equals("setDeadline")) {
                    Number deadline = call.argument("deadline");
                    StreakIconReceiver.updateDeadline(this, deadline == null ? 0L : deadline.longValue());
                    result.success(null);
                } else result.notImplemented();
            });
        new EventChannel(engine.getDartExecutor().getBinaryMessenger(), "lunar_valley/background_motion")
            .setStreamHandler(new EventChannel.StreamHandler() {
                private SensorManager manager;
                private SensorEventListener listener;

                @Override public void onListen(Object arguments, EventChannel.EventSink events) {
                    manager = (SensorManager) getSystemService(Context.SENSOR_SERVICE);
                    if (manager == null) { events.error("no_sensor", "Motion sensor unavailable", null); return; }
                    Sensor sensor = manager.getDefaultSensor(Sensor.TYPE_GRAVITY);
                    if (sensor == null) sensor = manager.getDefaultSensor(Sensor.TYPE_ACCELEROMETER);
                    if (sensor == null) { events.error("no_sensor", "Motion sensor unavailable", null); return; }
                    listener = new SensorEventListener() {
                        @Override public void onSensorChanged(SensorEvent event) {
                            float x = event.values[0], y = event.values[1];
                            // Convert device-natural axes to the current screen orientation.
                            switch (getWindowManager().getDefaultDisplay().getRotation()) {
                                case Surface.ROTATION_90: events.success(Arrays.asList((double)-y, (double)x)); break;
                                case Surface.ROTATION_180: events.success(Arrays.asList((double)-x, (double)-y)); break;
                                case Surface.ROTATION_270: events.success(Arrays.asList((double)y, (double)-x)); break;
                                default: events.success(Arrays.asList((double)x, (double)y));
                            }
                        }
                        @Override public void onAccuracyChanged(Sensor ignored, int accuracy) {}
                    };
                    if (!manager.registerListener(listener, sensor, SensorManager.SENSOR_DELAY_UI)) {
                        listener = null;
                        events.error("no_sensor", "Motion sensor could not start", null);
                    }
                }
                @Override public void onCancel(Object arguments) {
                    if (manager != null && listener != null) manager.unregisterListener(listener);
                    listener = null; manager = null;
                }
            });
    }
}
