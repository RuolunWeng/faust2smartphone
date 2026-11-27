package com.allensmartfaust.faustapi;

/** Reference-relative rotation in fixed device axes, with Z-Y-X Euler angles. */
final class ShcMotionPose {
    static final float STANDARD_GRAVITY = 9.80665f;

    private final double[] reference = new double[4];
    final double[] rotation = new double[4]; // w, x, y, z
    double yaw, pitch, roll;
    private boolean needsReference = true;

    void reset() {
        needsReference = true;
    }

    /** Returns false for invalid samples, leaving the last valid result intact. */
    boolean update(double w, double x, double y, double z) {
        double norm = Math.sqrt(w * w + x * x + y * y + z * z);
        if (!ShcuiNumberPolicy.isFinite(norm) || norm < 1e-12) return false;
        w /= norm;
        x /= norm;
        y /= norm;
        z /= norm;
        if (needsReference) {
            reference[0] = w;
            reference[1] = x;
            reference[2] = y;
            reference[3] = z;
            needsReference = false;
        }
        double a = reference[0], b = -reference[1], c = -reference[2], d = -reference[3];
        rotation[0] = w * a - x * b - y * c - z * d;
        rotation[1] = w * b + x * a + y * d - z * c;
        rotation[2] = w * c - x * d + y * a + z * b;
        rotation[3] = w * d + x * c - y * b + z * a;
        if (rotation[0] < 0) for (int i = 0; i < 4; i++) rotation[i] = -rotation[i];
        w = rotation[0]; x = rotation[1]; y = rotation[2]; z = rotation[3];
        roll = Math.atan2(2 * (w * x + y * z), 1 - 2 * (x * x + y * y));
        pitch = Math.asin(Math.max(-1, Math.min(1, 2 * (w * y - z * x))));
        yaw = Math.atan2(2 * (w * z + x * y), 1 - 2 * (y * y + z * z));
        return true;
    }
}
