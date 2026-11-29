package com.allensmartfaust.faustapi;

import android.app.Activity;
import android.content.Intent;
import android.os.Bundle;
import android.widget.Button;
import android.widget.LinearLayout;

public final class RemoteOnlyLauncher extends Activity {
    @Override public void onCreate(Bundle state) {
        super.onCreate(state);
        LinearLayout choices = new LinearLayout(this);
        choices.setOrientation(LinearLayout.VERTICAL);
        choices.setGravity(android.view.Gravity.CENTER);
        addChoice(choices, "Play on this device", new Intent(this, MainActivity.class));
        addChoice(choices, "Remote Only", new Intent(this, RemoteOnlyActivity.class));
        if (LocalRemoteInstrument.packagedRevision(this) != null) {
            addChoice(choices, "Local + Remote", new Intent(this, RemoteOnlyActivity.class)
                    .putExtra(RemoteOnlyActivity.LOCAL_AUDIO, true));
        }
        setContentView(choices);
    }

    private void addChoice(LinearLayout choices, String text, Intent target) {
        Button button = new Button(this);
        button.setText(text);
        button.setOnClickListener(view -> startActivity(target));
        choices.addView(button);
    }
}
