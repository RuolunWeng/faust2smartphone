package com.allensmartfaust.faustapi;

/** Tracks the pointer that may commit one latched checkbox action. */
final class RemoteToggle {
    private int pointer = -1;

    void start(int id) { pointer = id; }
    boolean owns(int id) { return pointer != -1 && id == pointer; }
    void cancel() { pointer = -1; }

    boolean release(int id, boolean inside) {
        if (!owns(id)) return false;
        cancel();
        return inside;
    }
}
