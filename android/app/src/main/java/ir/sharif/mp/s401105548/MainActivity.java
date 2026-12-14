package ir.sharif.mp.s401105548;

import android.Manifest;
import android.app.NotificationManager;
import android.content.Intent;
import android.content.pm.PackageManager;
import android.database.Cursor;
import android.database.sqlite.SQLiteDatabase;
import android.os.Build;
import java.io.*;
import java.nio.charset.StandardCharsets;
import io.flutter.embedding.android.FlutterActivity;
import io.flutter.embedding.engine.FlutterEngine;
import io.flutter.plugin.common.MethodChannel;

public class MainActivity extends FlutterActivity {
    private MethodChannel.Result pending;
    private String exportData;

    @Override public void configureFlutterEngine(FlutterEngine engine) {
        super.configureFlutterEngine(engine);
        new MethodChannel(engine.getDartExecutor().getBinaryMessenger(), "campus/offline")
            .setMethodCallHandler((call, result) -> {
                try {
                    switch (call.method) {
                        case "load":
                            result.success(Reminder.read(this));
                            break;
                        case "save":
                            String json = (String) call.arguments;
                            try (SQLiteDatabase db = Reminder.open(this)) {
                                db.execSQL("INSERT OR REPLACE INTO planner VALUES (1, ?)", new Object[]{json});
                            }
                            Reminder.schedule(this, json);
                            result.success(null);
                            break;
                        case "permission":
                            if (Build.VERSION.SDK_INT >= 33 && checkSelfPermission(Manifest.permission.POST_NOTIFICATIONS) != PackageManager.PERMISSION_GRANTED) {
                                pending = result;
                                requestPermissions(new String[]{Manifest.permission.POST_NOTIFICATIONS}, 71);
                            } else {
                                result.success(getSystemService(NotificationManager.class).areNotificationsEnabled());
                            }
                            break;
                        case "export":
                        case "import":
                            pending = result;
                            exportData = (String) call.arguments;
                            Intent intent = new Intent(exportData == null ? Intent.ACTION_OPEN_DOCUMENT : Intent.ACTION_CREATE_DOCUMENT);
                            intent.addCategory(Intent.CATEGORY_OPENABLE);
                            intent.setType(exportData == null ? "*/*" : "application/json");
                            if (exportData != null) intent.putExtra(Intent.EXTRA_TITLE, "CampusLife.json");
                            startActivityForResult(intent, 72);
                            break;
                        default: result.notImplemented();
                    }
                } catch (Exception error) {
                    result.error("offline", error.getMessage(), null);
                }
            });
    }

    @Override public void onRequestPermissionsResult(int code, String[] permissions, int[] grants) {
        super.onRequestPermissionsResult(code, permissions, grants);
        if (code == 71 && pending != null) {
            pending.success(grants.length > 0 && grants[0] == PackageManager.PERMISSION_GRANTED);
            pending = null;
        }
    }

    @Override protected void onActivityResult(int request, int code, Intent data) {
        super.onActivityResult(request, code, data);
        if (request != 72 || pending == null) return;
        try {
            if (code != RESULT_OK || data == null || data.getData() == null) {
                pending.success(null);
            } else if (exportData != null) {
                try (OutputStream stream = getContentResolver().openOutputStream(data.getData(), "wt")) {
                    stream.write(exportData.getBytes(StandardCharsets.UTF_8));
                }
                pending.success("ok");
            } else {
                try (InputStream stream = getContentResolver().openInputStream(data.getData());
                     ByteArrayOutputStream bytes = new ByteArrayOutputStream()) {
                    byte[] chunk = new byte[8192];
                    int count;
                    while ((count = stream.read(chunk)) != -1) {
                        if (bytes.size() + count > 8 * 1024 * 1024) throw new IOException("Backup too large");
                        bytes.write(chunk, 0, count);
                    }
                    pending.success(bytes.toString("UTF-8"));
                }
            }
        } catch (Exception e) {
            pending.error("file", e.getMessage(), null);
        } finally {
            pending = null;
            exportData = null;
        }
    }
}
