#pragma once
#include <cmath>

static inline double SHCKnobDrag(double start, double deltaY, double height, bool fine)
{
    if (!std::isfinite(start) || !std::isfinite(deltaY) || !std::isfinite(height)) return start;
    double sensitivity = fine ? 0.1 : 1.0;
    return std::fmin(std::fmax(start + deltaY / std::fmax(120.0, height) * sensitivity, 0.0), 1.0);
}

// Shared arithmetic for typed entry and step buttons; never returns NaN/Inf.
static inline bool SHCNumericValue(double value, double minimum, double maximum,
                                   double step, int direction, bool typed, double& result)
{
    if (!std::isfinite(value) || !std::isfinite(minimum) || !std::isfinite(maximum) ||
        !std::isfinite(step) || step <= 0 || maximum <= minimum ||
        direction < -1 || direction > 1 ||
        (typed && (value < minimum || value > maximum))) return false;
    double position = (value - minimum) / step;
    if (!std::isfinite(position)) return false;
    double snapped = minimum + std::round(position + direction) * step;
    if (!std::isfinite(snapped)) return false;
    result = std::fmin(std::fmax(snapped, minimum), maximum);
    return true;
}
