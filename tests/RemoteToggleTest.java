package com.allensmartfaust.faustapi;

public final class RemoteToggleTest {
    public static void main(String[] args) {
        RemoteToggle toggle = new RemoteToggle();
        toggle.start(3);
        if (toggle.release(4, true) || !toggle.owns(3)) throw new AssertionError("wrong pointer");
        if (!toggle.release(3, true) || toggle.release(3, true)) throw new AssertionError("one release");
        toggle.start(5);
        if (toggle.release(5, false) || toggle.owns(5)) throw new AssertionError("release outside");
        toggle.start(8);
        toggle.cancel();
        if (toggle.release(8, true)) throw new AssertionError("canceled touch");
    }
}
