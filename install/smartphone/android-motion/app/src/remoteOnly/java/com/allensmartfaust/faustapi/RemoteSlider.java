package com.allensmartfaust.faustapi;

/** Maps remote slider gestures without consulting a local DSP instance. */
final class RemoteSlider {
    final boolean vertical;
    private final double min, span, step;

    RemoteSlider(boolean vertical, double min, double max, double step) {
        this.vertical = vertical;
        this.min = min;
        this.span = max - min;
        this.step = step;
        if (!Double.isFinite(span) || span <= 0 || !Double.isFinite(step) ||
                step < 0 || (step > 0 && !Double.isFinite(span / step)))
            throw new IllegalArgumentException("Invalid slider range or step");
    }

    float fraction(double value) {
        return (float)Math.max(0, Math.min(1, (value - min) / span));
    }

    double value(double position, int size) {
        if (size <= 0 || !Double.isFinite(position))
            throw new IllegalArgumentException("Invalid slider position");
        double t = Math.max(0, Math.min(1, position / size));
        double normalized = vertical ? 1 - t : t;
        if (normalized == 0) return min;
        if (normalized == 1) return min + span;
        double delta = normalized * span;
        if (step > 0) delta = Math.floor(delta / step + 0.5) * step;
        return min + Math.min(span, delta);
    }
}
