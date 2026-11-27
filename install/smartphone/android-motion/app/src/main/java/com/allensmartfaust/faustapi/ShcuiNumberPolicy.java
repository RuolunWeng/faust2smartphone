package com.allensmartfaust.faustapi;

/** Pure nentry policy; has no UI, DSP handle, or parameter index ownership. */
final class ShcuiNumberPolicy {
    static boolean isFinite(double value) {
        return !Double.isNaN(value) && !Double.isInfinite(value);
    }

    private final double min, max, step;

    ShcuiNumberPolicy(double min, double max, double step) {
        if (!ShcuiNumberPolicy.isFinite(min) || !ShcuiNumberPolicy.isFinite(max) || !ShcuiNumberPolicy.isFinite(step)
                || max <= min || step <= 0 || !ShcuiNumberPolicy.isFinite(max - min)) {
            throw new IllegalArgumentException("Invalid nentry range or step");
        }
        this.min = min;
        this.max = max;
        this.step = step;
    }

    double edit(String input) {
        String text = input == null ? "" : input.trim();
        // Complete decimal/scientific input; never Java suffixes, hex or commas.
        if (!text.matches("[+-]?(?:[0-9]+(?:\\.[0-9]*)?|\\.[0-9]+)(?:[eE][+-]?[0-9]+)?")) {
            throw new IllegalArgumentException("Enter a complete decimal number");
        }
        double value = Double.parseDouble(text);
        if (!ShcuiNumberPolicy.isFinite(value) || value < min || value > max) {
            throw new IllegalArgumentException("Number is outside the nentry range");
        }
        return snap((value - min) / step);
    }

    double increment(double current, int direction) {
        if (!ShcuiNumberPolicy.isFinite(current) || (direction != -1 && direction != 1)) {
            throw new IllegalArgumentException("Invalid increment");
        }
        return snap((current - min) / step + direction);
    }

    private double snap(double units) {
        // Match C round(): half away from zero, including below-min decrements.
        double rounded = Math.copySign(Math.floor(Math.abs(units) + 0.5), units);
        double result = min + rounded * step;
        if (!ShcuiNumberPolicy.isFinite(units) || !ShcuiNumberPolicy.isFinite(result)) {
            throw new IllegalArgumentException("Nentry arithmetic overflow");
        }
        return Math.min(max, Math.max(min, result));
    }
}
