package com.example.lunar_valley;

import androidx.annotation.NonNull;
import android.Manifest;
import android.content.Context;
import android.content.Intent;
import android.net.Uri;
import android.provider.Settings;
import android.content.pm.PackageManager;
import android.os.Build;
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
    private MethodChannel.Result permissionResult;
    private static final int NOTIFICATION_PERMISSION=918;
    @Override public void onRequestPermissionsResult(int requestCode, @NonNull String[] permissions, @NonNull int[] grantResults) {
        super.onRequestPermissionsResult(requestCode,permissions,grantResults);
        if(requestCode==NOTIFICATION_PERMISSION && permissionResult!=null) {
            MethodChannel.Result result=permissionResult; permissionResult=null;
            result.success(grantResults.length>0 && grantResults[0]==PackageManager.PERMISSION_GRANTED && ReminderReceiver.canNotify(this));
        }
    }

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
        new MethodChannel(engine.getDartExecutor().getBinaryMessenger(), "lunar_valley/reminders")
            .setMethodCallHandler((call,result) -> {
                if(call.method.equals("requestPermission") || call.method.equals("requestInitialPermission")) {
                    if(call.method.equals("requestInitialPermission") && (Build.VERSION.SDK_INT<33 || checkSelfPermission(Manifest.permission.POST_NOTIFICATIONS)==PackageManager.PERMISSION_GRANTED)) {
                        result.success(null);return;
                    }
                    if(Build.VERSION.SDK_INT>=33 && checkSelfPermission(Manifest.permission.POST_NOTIFICATIONS)!=PackageManager.PERMISSION_GRANTED) {
                        if(permissionResult!=null) {result.error("busy","Permission request already in progress",null);return;}
                        permissionResult=result;
                        requestPermissions(new String[]{Manifest.permission.POST_NOTIFICATIONS},NOTIFICATION_PERMISSION);
                    } else result.success(ReminderReceiver.canNotify(this));
                } else if(call.method.equals("testNotification")) {
                    result.success(ReminderReceiver.showTest(this));
                } else if(call.method.equals("openSettings")) {
                    Intent intent;
                    if(Build.VERSION.SDK_INT>=26) intent=new Intent(Settings.ACTION_APP_NOTIFICATION_SETTINGS).putExtra(Settings.EXTRA_APP_PACKAGE,getPackageName());
                    else intent=new Intent(Settings.ACTION_APPLICATION_DETAILS_SETTINGS,Uri.parse("package:"+getPackageName()));
                    startActivity(intent);result.success(null);
                } else if(call.method.equals("sync")) {
                    Boolean enabled=call.argument("enabled");String checkin=call.argument("checkinDay");
                    Number streak=call.argument("streakDeadline"),mail=call.argument("mailDeadline");
                    ReminderReceiver.sync(this,Boolean.TRUE.equals(enabled),checkin==null?"":checkin,
                        streak==null?0L:streak.longValue(),mail==null?0L:mail.longValue());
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
