package ir.sharif.mp.s401105548;

import android.app.*;
import android.content.*;
import android.database.Cursor;
import android.database.sqlite.SQLiteDatabase;
import android.util.Log;
import java.time.*;
import java.time.temporal.TemporalAdjusters;
import org.json.*;

public class Reminder extends BroadcastReceiver {
    private static final int FLAGS = PendingIntent.FLAG_UPDATE_CURRENT | PendingIntent.FLAG_IMMUTABLE;

    static SQLiteDatabase open(Context context) {
        SQLiteDatabase db = context.openOrCreateDatabase("campus.db", Context.MODE_PRIVATE, null);
        db.execSQL("CREATE TABLE IF NOT EXISTS planner (id INTEGER PRIMARY KEY, data TEXT NOT NULL)");
        return db;
    }

    static String read(Context context) {
        try (SQLiteDatabase db = open(context);
             Cursor cursor = db.rawQuery("SELECT data FROM planner WHERE id = 1", null)) {
            return cursor.moveToFirst() ? cursor.getString(0) : null;
        }
    }

    // Keep a single alarm for the nearest group of reminders. Recompute after edits and reboot.
    static void schedule(Context context, String raw) {
        AlarmManager manager = context.getSystemService(AlarmManager.class);
        Intent intent = new Intent(context, Reminder.class);
        manager.cancel(PendingIntent.getBroadcast(context, 0, intent, FLAGS));
        if (raw == null) return;
        try {
            JSONObject root = new JSONObject(raw);
            if (!root.getBoolean("alerts")) return;
            JSONObject term = root.getJSONArray("terms").getJSONObject(0);
            LocalDateTime now = LocalDateTime.now();
            java.util.TreeMap<LocalDateTime,String> alerts = new java.util.TreeMap<>();
            JSONArray items = term.getJSONArray("items");
            for (int i = 0; i < items.length(); i++) {
                JSONObject item = items.getJSONObject(i);
                int lead = item.getInt("reminder");
                if (item.getBoolean("done") || lead < 0) continue;
                JSONArray history = item.getJSONArray("extensions");
                String date = history.length() == 0 ? item.getString("original") :
                    history.getJSONArray(history.length()-1).getString(0);
                LocalDateTime due = LocalDateTime.parse(date);
                LocalDateTime when = due.minusMinutes(lead);
                if (when.isAfter(now)) alerts.merge(when, item.getString("title") + " • " + due.toLocalTime(), (a,b) -> a + " / " + b);
            }
            LocalDate start = LocalDateTime.parse(term.getString("start")).toLocalDate();
            LocalDate end = LocalDateTime.parse(term.getString("end")).toLocalDate();
            JSONArray courses = term.getJSONArray("courses");
            for (int i = 0; i < courses.length(); i++) {
                JSONObject course = courses.getJSONObject(i);
                JSONArray sessions = course.getJSONArray("sessions");
                for (int j = 0; j < sessions.length(); j++) {
                    JSONObject session = sessions.getJSONObject(j);
                    LocalDate base = start.isAfter(now.toLocalDate()) ? start : now.toLocalDate();
                    LocalDateTime lesson = base.with(TemporalAdjusters.nextOrSame(DayOfWeek.of(session.getInt("day"))))
                        .atStartOfDay().plusMinutes(session.getInt("start"));
                    if (!lesson.minusMinutes(15).isAfter(now)) lesson = lesson.plusWeeks(1);
                    if (!lesson.toLocalDate().isAfter(end)) alerts.merge(lesson.minusMinutes(15),
                        course.getString("title") + " • " + lesson.toLocalTime() + " • " + session.getString("room"), (a,b) -> a + " / " + b);
                }
            }
            if (alerts.isEmpty()) return;
            intent.putExtra("text", alerts.firstEntry().getValue());
            manager.setAndAllowWhileIdle(AlarmManager.RTC_WAKEUP,
                alerts.firstKey().atZone(ZoneId.systemDefault()).toInstant().toEpochMilli(),
                PendingIntent.getBroadcast(context, 0, intent, FLAGS));
        } catch (Exception e) {
            Log.w("CampusLife", "Unable to schedule reminder", e);
        }
    }

    @Override public void onReceive(Context context, Intent intent) {
        String text = intent.getStringExtra("text");
        NotificationManager manager = context.getSystemService(NotificationManager.class);
        if (text != null && manager.areNotificationsEnabled()) {
            manager.createNotificationChannel(new NotificationChannel("campus", "CampusLife", NotificationManager.IMPORTANCE_HIGH));
            PendingIntent open = PendingIntent.getActivity(context, 0, new Intent(context, MainActivity.class), FLAGS);
            manager.notify((int) System.currentTimeMillis(), new Notification.Builder(context, "campus")
                .setSmallIcon(android.R.drawable.ic_popup_reminder).setContentTitle("CampusLife")
                .setContentText(text).setContentIntent(open).setAutoCancel(true).build());
        }
        schedule(context, read(context));
    }
}
