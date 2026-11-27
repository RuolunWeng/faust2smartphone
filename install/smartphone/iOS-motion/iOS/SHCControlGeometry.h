#pragma once
#include <CoreGraphics/CoreGraphics.h>
#include <cmath>

// Intersect the authored rectangle with the 0..100 content canvas.
inline CGRect SHCControlPercentRect(double x, double y, double width, double height) {
    if (!std::isfinite(x) || !std::isfinite(y) || !std::isfinite(width) ||
        !std::isfinite(height) || width <= 0 || height <= 0) return CGRectZero;
    double left = fmax(0, fmin(100, x));
    double top = fmax(0, fmin(100, y));
    double right = fmax(0, fmin(100, x + width));
    double bottom = fmax(0, fmin(100, y + height));
    return CGRectMake(left / 100, top / 100, fmax(0, right - left) / 100,
                      fmax(0, bottom - top) / 100);
}

inline CGRect SHCControlFrame(CGRect normalized, CGSize canvas) {
    return CGRectMake(normalized.origin.x * canvas.width, normalized.origin.y * canvas.height,
                      normalized.size.width * canvas.width, normalized.size.height * canvas.height);
}
