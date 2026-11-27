#pragma once
#include <algorithm>
#include <cmath>

// Reference-relative rotation in fixed device axes, with Z-Y-X Euler angles.
class SHCMotionPose {
    double reference[4] = {};
    bool needsReference = true;

public:
    double rotation[4] = {}; // w, x, y, z
    double yaw = 0, pitch = 0, roll = 0;

    void reset() { needsReference = true; }

    bool update(double w, double x, double y, double z) {
        double norm = std::sqrt(w * w + x * x + y * y + z * z);
        if (!std::isfinite(norm) || norm < 1e-12) return false;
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
        if (rotation[0] < 0) for (double& value : rotation) value = -value;
        w = rotation[0]; x = rotation[1]; y = rotation[2]; z = rotation[3];
        roll = std::atan2(2 * (w * x + y * z), 1 - 2 * (x * x + y * y));
        pitch = std::asin(std::max(-1.0, std::min(1.0, 2 * (w * y - z * x))));
        yaw = std::atan2(2 * (w * z + x * y), 1 - 2 * (y * y + z * z));
        return true;
    }
};
