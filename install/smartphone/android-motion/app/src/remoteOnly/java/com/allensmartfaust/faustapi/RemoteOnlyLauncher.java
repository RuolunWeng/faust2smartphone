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
        addChoice(choices, "Play on this device", MainActivity.class);
        addChoice(choices, "Remote Only", RemoteOnlyActivity.class);
        setContentView(choices);
    }

    private void addChoice(LinearLayout choices, String text, Class<? extends Activity> target) {
        Button button = new Button(this);
        button.setText(text);
        button.setOnClickListener(view -> startActivity(new Intent(this, target)));
        choices.addView(button);
    }
}
