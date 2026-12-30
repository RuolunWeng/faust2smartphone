package com.allensmartfaust.faustapi;

public final class RemoteSliderTest {
    static void check(double actual, double expected) {
        if (!(Math.abs(actual - expected) < 1e-6)) throw new AssertionError(actual);
    }
    public static void main(String[] args) {
        RemoteSlider h = new RemoteSlider(false, 80, 1200, 1);
        check(h.value(-1, 100), 80);
        check(h.value(101, 100), 1200);
        check(h.value(32.16, 100), 440);
        check(h.fraction(640), .5);
        RemoteSlider gain = new RemoteSlider(false, 0, .2, .001);
        check(gain.value(40.12, 100), .08);
        check(gain.fraction(.08), .4);
        RemoteSlider v = new RemoteSlider(true, -2, 2, .25);
        check(v.value(0, 100), 2);
        check(v.value(100, 100), -2);
        check(v.value(31, 100), .75);
        check(new RemoteSlider(false, 0, 1, 0).value(13, 100), .13);
        RemoteSlider uneven = new RemoteSlider(false, 0, 1, .3);
        check(uneven.value(100, 100), 1);
        check(uneven.value(93, 100), .9);
        check(new RemoteSlider(true, -1, 1, .3).value(0, 100), 1);
        for (double bad : new double[]{-1, Double.NaN, Double.POSITIVE_INFINITY}) {
            try { new RemoteSlider(false, 0, 1, bad); throw new AssertionError(); }
            catch (IllegalArgumentException expected) {}
        }
    }
}
