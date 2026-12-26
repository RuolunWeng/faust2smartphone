package com.allensmartfaust.faustapi;

import android.content.Intent;

interface ActiveShcuiRemote {
    static ActiveShcuiRemote create(MainActivity activity) {
        try {
            return (ActiveShcuiRemote) Class.forName(ActiveShcuiRemote.class.getPackage().getName() + ".ActiveShcuiRelay")
                    .getConstructor(MainActivity.class).newInstance(activity);
        } catch (ReflectiveOperationException unavailable) {
            return null;
        }
    }

    void settings();
    void activityResult(int request, int result, Intent data);
    void resume();
    void close();
    void write(String path, float value);
    void acceleration(float x, float y, float z);
    boolean remoteOnly();
    Float value(String path);
    Float meter(String path);
}
