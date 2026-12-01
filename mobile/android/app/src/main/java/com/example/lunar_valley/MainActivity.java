package com.example.lunar_valley;

import androidx.annotation.NonNull;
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
    }
}
