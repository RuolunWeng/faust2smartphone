package com.allensmartfaust.faustapi;

/** Linear relative drag policy in density-independent coordinates. */
final class ShcuiKnobPolicy {
    static double drag(double start, double deltaY, double height, boolean fine) {
        if (!ShcuiNumberPolicy.isFinite(start) || !ShcuiNumberPolicy.isFinite(deltaY) || !ShcuiNumberPolicy.isFinite(height)) return start;
        return Math.min(1, Math.max(0, start + deltaY / Math.max(120, height) * (fine ? .1 : 1)));
    }
}
