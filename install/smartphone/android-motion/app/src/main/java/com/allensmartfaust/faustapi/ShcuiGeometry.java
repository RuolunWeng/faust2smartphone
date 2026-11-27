package com.allensmartfaust.faustapi;

/** Intersect authored percentage rectangles before conversion to pixels. */
final class ShcuiGeometry {
    static int[] percentRect(int x, int y, int width, int height) {
        if (width <= 0 || height <= 0) return null;
        long left = Math.max(0L, x), top = Math.max(0L, y);
        long right = Math.min(100L, (long)x + width);
        long bottom = Math.min(100L, (long)y + height);
        if (right <= left || bottom <= top) return null;
        return new int[]{(int)left, (int)top, (int)right, (int)bottom};
    }

    static int pixels(int edge, int length) {
        return (int)((long)edge * length / 100);
    }
}
