package com.example.lunar_valley;

import android.Manifest;
import android.app.AlarmManager;
import android.app.NotificationChannel;
import android.app.NotificationManager;
import android.app.PendingIntent;
import android.content.BroadcastReceiver;
import android.content.Context;
import android.content.Intent;
import android.content.SharedPreferences;
import android.content.pm.PackageManager;
import android.os.Build;
import androidx.core.app.NotificationCompat;
import androidx.core.app.NotificationManagerCompat;
import java.text.SimpleDateFormat;
import java.util.Calendar;
import java.util.Date;
import java.util.Locale;

/** Three bounded local reminders. Inexact alarms respect Android power policies. */
public class ReminderReceiver extends BroadcastReceiver {
    private static final String PREFS = "local_reminders";
    private static final String ACTION = "com.example.lunar_valley.REMINDER";
    private static final String CHANNEL = "game_reminders";
    private static final long HOUR = 3600000L;
    private static final String[] KINDS = {"daily", "streak", "mail"};

    static void sync(Context context, boolean enabled, String checkinDay, long streakDeadline, long mailDeadline) {
        SharedPreferences prefs=context.getSharedPreferences(PREFS,Context.MODE_PRIVATE);
        NotificationManager nm=(NotificationManager)context.getSystemService(Context.NOTIFICATION_SERVICE);
        if(!checkinDay.equals(prefs.getString("checkinDay",""))) nm.cancel(200);
        if(streakDeadline!=prefs.getLong("streak",0)) nm.cancel(201);
        if(mailDeadline!=prefs.getLong("mail",0)) nm.cancel(202);
        prefs.edit().putBoolean("enabled",enabled).putString("checkinDay",checkinDay)
            .putLong("streak",streakDeadline).putLong("mail",mailDeadline).apply();
        reschedule(context);
    }

    private static PendingIntent alarm(Context context, int index) {
        Intent intent=new Intent(context,ReminderReceiver.class).setAction(ACTION).putExtra("kind",KINDS[index]);
        return PendingIntent.getBroadcast(context, index, intent, PendingIntent.FLAG_UPDATE_CURRENT|PendingIntent.FLAG_IMMUTABLE);
    }

    static void reschedule(Context context) {
        SharedPreferences prefs=context.getSharedPreferences(PREFS,Context.MODE_PRIVATE);
        AlarmManager manager=(AlarmManager)context.getSystemService(Context.ALARM_SERVICE);
        for(int i=0;i<KINDS.length;i++) manager.cancel(alarm(context,i));
        if(!prefs.getBoolean("enabled",false)) {
            NotificationManager nm=(NotificationManager)context.getSystemService(Context.NOTIFICATION_SERVICE);
            for(int i=0;i<KINDS.length;i++) nm.cancel(200+i);
            return;
        }
        long now=System.currentTimeMillis();
        Calendar evening=Calendar.getInstance();
        evening.set(Calendar.HOUR_OF_DAY,19);evening.set(Calendar.MINUTE,0);evening.set(Calendar.SECOND,0);evening.set(Calendar.MILLISECOND,0);
        if(evening.getTimeInMillis()<=now) evening.add(Calendar.DAY_OF_MONTH,1);
        manager.setAndAllowWhileIdle(AlarmManager.RTC_WAKEUP,evening.getTimeInMillis(),alarm(context,0));
        for(int i=1;i<KINDS.length;i++) {
            long deadline=prefs.getLong(KINDS[i],0);
            if(deadline<=now+60000 || prefs.getLong("sent_"+KINDS[i],0)==deadline) continue;
            long at=Math.max(deadline-3*HOUR,now+60000);
            manager.setAndAllowWhileIdle(AlarmManager.RTC_WAKEUP,at,alarm(context,i));
        }
    }

    @Override public void onReceive(Context context, Intent intent) {
        if(!ACTION.equals(intent.getAction())) {reschedule(context);return;}
        SharedPreferences prefs=context.getSharedPreferences(PREFS,Context.MODE_PRIVATE);
        if(!prefs.getBoolean("enabled",false)) return;
        String kind=intent.getStringExtra("kind");
        int index="daily".equals(kind)?0:"streak".equals(kind)?1:"mail".equals(kind)?2:-1;
        if(index<0) return;
        long now=System.currentTimeMillis(),deadline=index==0?0:prefs.getLong(kind,0);
        String today=new SimpleDateFormat("yyyy-MM-dd",Locale.US).format(new Date(now));
        boolean eligible=index==0?Calendar.getInstance().get(Calendar.HOUR_OF_DAY)>=19 && !today.equals(prefs.getString("checkinDay","")) && !today.equals(prefs.getString("dailySent",""))
            :deadline>now && prefs.getLong("sent_"+kind,0)!=deadline;
        if(eligible && canNotify(context)) {
            show(context,index);
            if(index==0) prefs.edit().putString("dailySent",today).apply();
            else prefs.edit().putLong("sent_"+kind,deadline).apply();
        }
        // Next daily reminder is at the next local 19:00. Expired events are not replayed.
        reschedule(context);
    }

    static boolean canNotify(Context context) {
        NotificationManager manager=(NotificationManager)context.getSystemService(Context.NOTIFICATION_SERVICE);
        NotificationChannel channel=Build.VERSION.SDK_INT>=26?manager.getNotificationChannel(CHANNEL):null;
        return (Build.VERSION.SDK_INT<33 || context.checkSelfPermission(Manifest.permission.POST_NOTIFICATIONS)==PackageManager.PERMISSION_GRANTED)
            && NotificationManagerCompat.from(context).areNotificationsEnabled()
            && (channel==null || channel.getImportance()!=NotificationManager.IMPORTANCE_NONE);
    }

    static boolean showTest(Context context) {
        if(!canNotify(context)) return false;
        show(context,3);
        return true;
    }

    private static void show(Context context, int index) {
        NotificationManager manager=(NotificationManager)context.getSystemService(Context.NOTIFICATION_SERVICE);
        if(Build.VERSION.SDK_INT>=26) manager.createNotificationChannel(new NotificationChannel(CHANNEL,"Напоминания игры",NotificationManager.IMPORTANCE_DEFAULT));
        Intent open=new Intent(context,MainActivity.class).addFlags(Intent.FLAG_ACTIVITY_CLEAR_TOP|Intent.FLAG_ACTIVITY_SINGLE_TOP);
        PendingIntent tap=PendingIntent.getActivity(context,0,open,PendingIntent.FLAG_UPDATE_CURRENT|PendingIntent.FLAG_IMMUTABLE);
        String[] texts={"Ежедневный подарок ждёт тебя в событиях.","Серия входов скоро завершится. Загляни в игру, чтобы её сохранить.","В почте есть награда, срок которой скоро закончится.","Проверка: уведомления игры работают."};
        manager.notify(200+index,new NotificationCompat.Builder(context,CHANNEL)
            .setSmallIcon(android.R.drawable.ic_dialog_info).setContentTitle("Детектор внимания")
            .setContentText(texts[index]).setStyle(new NotificationCompat.BigTextStyle().bigText(texts[index]))
            .setContentIntent(tap).setAutoCancel(true).setPriority(NotificationCompat.PRIORITY_DEFAULT).build());
    }
}
