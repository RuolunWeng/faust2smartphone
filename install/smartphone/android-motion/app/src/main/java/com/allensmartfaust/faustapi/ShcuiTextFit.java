package com.allensmartfaust.faustapi;

import android.graphics.Paint;
import android.graphics.Rect;

/** Canvas-only glyph and line-height fitting. Never mutates a View layout. */
final class ShcuiTextFit {
    static float size(Paint paint, String text, float width, float height, float preferred) {
        if (text.isEmpty() || width <= 0 || height <= 0) return 0;
        Rect glyph = new Rect();
        float low = 0, high = Math.min(height * 2, preferred);
        for (int i = 0; i < 24; i++) {
            float middle = (low + high) * .5f;
            paint.setTextSize(middle);
            paint.getTextBounds(text, 0, text.length(), glyph);
            float measuredWidth = Math.max(paint.measureText(text), glyph.width());
            float measuredHeight = Math.max(paint.descent() - paint.ascent(), glyph.height());
            if (measuredWidth <= width && measuredHeight <= height) low = middle;
            else high = middle;
        }
        paint.setTextSize(low);
        return low;
    }
}
