package com.allensmartfaust.faustapi;

import android.app.Activity;
import android.app.AlertDialog;
import android.content.Intent;
import android.os.Bundle;

public final class RemoteOnlyLauncher extends Activity {
    @Override public void onCreate(Bundle state) {
        super.onCreate(state);
        String[] choices = LocalRemoteInstrument.packagedRevision(this) == null
                ? new String[]{"Remote Only"} : new String[]{"Remote Only", "Local + Remote"};
        new AlertDialog.Builder(this).setTitle("Remote")
                .setItems(choices, (dialog, index) -> {
                    startActivity(new Intent(this, RemoteOnlyActivity.class)
                            .putExtra(RemoteOnlyActivity.LOCAL_AUDIO, index == 1));
                    finish();
                })
                .setNegativeButton(android.R.string.cancel, (dialog, index) -> finish())
                .setOnCancelListener(dialog -> finish())
                .show();
    }
}
