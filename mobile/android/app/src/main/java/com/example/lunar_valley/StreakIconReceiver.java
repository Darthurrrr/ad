package com.example.lunar_valley;

import android.app.AlarmManager;
import android.app.PendingIntent;
import android.content.BroadcastReceiver;
import android.content.ComponentName;
import android.content.Context;
import android.content.Intent;
import android.content.pm.PackageManager;
import android.content.pm.ApplicationInfo;

/** Changes only launcher aliases; streak accounting remains in Flutter's save. */
public class StreakIconReceiver extends BroadcastReceiver {
    private static final String PREFS = "streak_launcher";
    private static final long HOUR = 3600000L;
    @Override public void onReceive(Context context, Intent intent) { refresh(context); }
    static void updateDeadline(Context context, long deadline) {
        context.getSharedPreferences(PREFS, Context.MODE_PRIVATE).edit().putLong("deadline", deadline).apply();
        refresh(context);
    }
    static void refresh(Context context) {
        // Debug has one permanent launcher activity and no aliases. Cancel any
        // alarm left by an older build before touching component settings.
        if ((context.getApplicationInfo().flags & ApplicationInfo.FLAG_DEBUGGABLE) != 0) {
            Intent intent = new Intent(context, StreakIconReceiver.class).setAction("com.example.lunar_valley.STREAK_TICK");
            PendingIntent alarm = PendingIntent.getBroadcast(context, 0, intent, PendingIntent.FLAG_UPDATE_CURRENT | PendingIntent.FLAG_IMMUTABLE);
            AlarmManager manager = (AlarmManager) context.getSystemService(Context.ALARM_SERVICE);
            manager.cancel(alarm);
            return;
        }
        long deadline = context.getSharedPreferences(PREFS, Context.MODE_PRIVATE).getLong("deadline", 0L);
        long left = deadline - System.currentTimeMillis();
        int stage = deadline == 0 || left > 24*HOUR ? 0 : left <= 0 ? 6 : left <= HOUR ? 5 : left <= 3*HOUR ? 4 : left <= 6*HOUR ? 3 : left <= 12*HOUR ? 2 : 1;
        PackageManager pm = context.getPackageManager();
        // Enable the replacement first, so the launcher always has an entry.
        for (int n=0; n<=6; n++) {
            if (n != stage) continue;
            pm.setComponentEnabledSetting(component(context,n), PackageManager.COMPONENT_ENABLED_STATE_ENABLED, PackageManager.DONT_KILL_APP);
        }
        for (int n=0; n<=6; n++) {
            if (n == stage) continue;
            pm.setComponentEnabledSetting(component(context,n), PackageManager.COMPONENT_ENABLED_STATE_DISABLED, PackageManager.DONT_KILL_APP);
        }
        Intent intent = new Intent(context, StreakIconReceiver.class).setAction("com.example.lunar_valley.STREAK_TICK");
        PendingIntent alarm = PendingIntent.getBroadcast(context, 0, intent, PendingIntent.FLAG_UPDATE_CURRENT | PendingIntent.FLAG_IMMUTABLE);
        AlarmManager manager = (AlarmManager) context.getSystemService(Context.ALARM_SERVICE);
        manager.cancel(alarm);
        long next = stage == 0 && deadline != 0 ? deadline-24*HOUR : stage == 1 ? deadline-12*HOUR : stage == 2 ? deadline-6*HOUR : stage == 3 ? deadline-3*HOUR : stage == 4 ? deadline-HOUR : stage == 5 ? deadline : 0L;
        if (next > 0) manager.setAndAllowWhileIdle(AlarmManager.RTC_WAKEUP, Math.max(next, System.currentTimeMillis()+1000), alarm);
    }
    private static ComponentName component(Context context, int stage) {
        return new ComponentName(context, context.getPackageName()+".Launcher"+stage);
    }
}
