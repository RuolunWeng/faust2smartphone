package com.allensmartfaust.faustapi;

import android.content.Context;
import android.graphics.Canvas;
import android.graphics.Color;
import android.graphics.Paint;
import android.graphics.Rect;
import android.graphics.RectF;
import android.util.AttributeSet;
import android.util.Log;
import android.view.MotionEvent;
import android.view.View;
import android.view.ViewTreeObserver;

import androidx.core.graphics.ColorUtils;

import java.util.ArrayList;

public class CustomButton extends View {
    interface ParameterGesture { void write(String path, float value); }
    ParameterGesture parameterGesture;
    java.util.function.BooleanSupplier performanceActive;

    private void writeGesture(String path, float value) {
        if (parameterGesture != null) parameterGesture.write(path, value);
        else dspFaust.setParamValue(path, value);
    }
    interface DoubleAction { void accept(double value); }
    interface IntAction { void accept(int value); }
    interface TipAction { void accept(String message); }

    public void forceRedraw() { invalidate(); }


    public String customButtonType;
    private String nameForButton;
    public String pathForButton;
    public int tag;
    private int touchOwner = -1;
    private int selectedColor, newGrayColor, newbgColor, newSelectedColor;
    private int lineWidth = 6;
    private boolean selected = false;
    private boolean padPressed = false;
    private Paint paint, padPaint;
    private RectF rectF;
    private OnCustomClickListener onClickListener;
    private OnTouchListener onTouchListener;
    private RectF horizontalLine, verticalLine;
    private Float normalizedHorizontalFill;
    private Float normalizedVerticalFill;
    private android.graphics.Shader meterGradient;
    private int gradientWidth, gradientHeight, gradientColor;
    private float gradientLevel = Float.NaN;
    private boolean gradientInitial, initialHorizontalGradient, initialVerticalGradient;
    private ArrayList<Float> initValues;
    private ShcuiStyle.Meter meterStyle = ShcuiStyle.Meter.ORIGINAL;
    private float meterValue, meterNormalized;
    private String meterUnit = "";
    private IntAction numberAction;
    String shcuiTab;
    private TipAction counterTipListener;
    void setCounterTipListener(TipAction listener) { counterTipListener = listener; }
    private void showCounterTip(float value) {
        String message = String.format(java.util.Locale.ROOT, "Counter_%s: %.2f", nameForButton, value);
        if (counterTipListener != null) counterTipListener.accept(message);
        else if (MainActivity.tips != null) MainActivity.tips.setText(message);
    }
    private ShcuiStyleDescriptor menuStyle;
    private Runnable menuAction;
    private String choiceText;
    private final java.util.LinkedHashMap<String, Float> meterTextSizes = new java.util.LinkedHashMap<>();
    private boolean knobStyle;
    private float knobMin, knobMax;
    private double knobPosition;
    private int knobOwner = -1;
    private final java.util.HashSet<Integer> knobPointers = new java.util.HashSet<>();
    private float knobLastY, knobDownX, knobDownY, knobTapX, knobTapY;
    private long knobTapTime;
    private boolean knobMoved;
    private DoubleAction knobAction;
    private Runnable knobEdit;

    void configureKnob(float min, float max, String unit, DoubleAction action,
                       Runnable edit) {
        knobStyle = true;
        knobMin = min;
        knobMax = max;
        meterUnit = unit == null ? "" : unit;
        knobAction = action;
        knobEdit = edit;
    }

    boolean hasKnobStyle() { return knobStyle; }

    void displayKnobValue(float value) {
        if (!ShcuiNumberPolicy.isFinite(value)) return;
        meterValue = value;
        if (knobOwner == -1) knobPosition = Math.min(1, Math.max(0,
                ((double)value - knobMin) / ((double)knobMax - knobMin)));
        setContentDescription(nameForButton + " " + value + " " + meterUnit);
        invalidate();
    }

    void cancelKnobInput() {
        knobOwner = -1;
        knobPointers.clear();
        knobTapTime = 0;
        if (knobStyle && getParent() != null) getParent().requestDisallowInterceptTouchEvent(false);
    }

    private boolean knobTouch(MotionEvent event) {
        int index = event.getActionIndex(), id = event.getPointerId(index);
        int action = event.getActionMasked();
        float slop = android.view.ViewConfiguration.get(getContext()).getScaledTouchSlop();
        if (action == MotionEvent.ACTION_DOWN) {
            if (knobTapTime != 0 && event.getEventTime() - knobTapTime <= android.view.ViewConfiguration.getDoubleTapTimeout()
                    && Math.hypot(event.getX() - knobTapX, event.getY() - knobTapY)
                    <= android.view.ViewConfiguration.get(getContext()).getScaledDoubleTapSlop()) {
                cancelKnobInput();
                knobEdit.run();
                return true;
            }
            knobTapTime = 0;
            knobOwner = id;
            knobPointers.clear();
            knobPointers.add(id);
            knobDownX = event.getX();
            knobDownY = knobLastY = event.getY();
            knobMoved = false;
            if (getParent() != null) getParent().requestDisallowInterceptTouchEvent(true);
        } else if (action == MotionEvent.ACTION_POINTER_DOWN && knobOwner != -1) {
            if (event.getX(index) >= 0 && event.getX(index) <= getWidth()
                    && event.getY(index) >= 0 && event.getY(index) <= getHeight()) knobPointers.add(id);
        } else if (action == MotionEvent.ACTION_MOVE && knobOwner != -1) {
            int ownerIndex = event.findPointerIndex(knobOwner);
            if (ownerIndex < 0) { cancelKnobInput(); return true; }
            float y = event.getY(ownerIndex);
            float density = getResources().getDisplayMetrics().density;
            knobPosition = ShcuiKnobPolicy.drag(knobPosition, (knobLastY - y) / density,
                    getHeight() / density, knobPointers.size() > 1);
            knobLastY = y;
            if (Math.hypot(event.getX(ownerIndex) - knobDownX, y - knobDownY) > slop) knobMoved = true;
            knobAction.accept(knobPosition);
        } else if ((action == MotionEvent.ACTION_UP || action == MotionEvent.ACTION_POINTER_UP) && knobOwner != -1) {
            knobPointers.remove(id);
            if (id == knobOwner) {
                boolean tap = !knobMoved && action == MotionEvent.ACTION_UP;
                cancelKnobInput();
                if (tap) {
                    knobTapTime = event.getEventTime();
                    knobTapX = event.getX(index);
                    knobTapY = event.getY(index);
                }
            }
        } else if (action == MotionEvent.ACTION_CANCEL) {
            cancelKnobInput();
        }
        return true;
    }
    private ShcuiStyleDescriptor radioStyle;
    private android.widget.LinearLayout radioSurface;
    private final ArrayList<android.widget.RadioButton> radioOptions = new ArrayList<>();

    View createRadioSurface(ShcuiStyleDescriptor style, DoubleAction action) {
        radioStyle = style;
        boolean horizontal = "hslider".equals(customButtonType);
        radioSurface = new android.widget.LinearLayout(getContext());
        radioSurface.setOrientation(android.widget.LinearLayout.VERTICAL);
        radioSurface.setLayoutParams(getLayoutParams());
        android.widget.TextView title = new android.widget.TextView(getContext());
        title.setText(nameForButton);
        title.setTextColor(Color.BLACK);
        title.setTextSize(14);
        title.setGravity(android.view.Gravity.CENTER);
        title.setMaxLines(1);
        title.setEllipsize(android.text.TextUtils.TruncateAt.END);
        title.setTypeface(android.graphics.Typeface.DEFAULT, android.graphics.Typeface.NORMAL);
        radioSurface.addView(title);
        android.widget.LinearLayout options = new android.widget.LinearLayout(getContext());
        options.setOrientation(horizontal ? android.widget.LinearLayout.HORIZONTAL : android.widget.LinearLayout.VERTICAL);
        android.widget.FrameLayout scroll = horizontal
                ? new android.widget.HorizontalScrollView(getContext())
                : new android.widget.ScrollView(getContext());
        if (horizontal) ((android.widget.HorizontalScrollView)scroll).setFillViewport(true);
        else ((android.widget.ScrollView)scroll).setFillViewport(true);
        scroll.addView(options);
        radioSurface.addView(scroll, new android.widget.LinearLayout.LayoutParams(
                android.view.ViewGroup.LayoutParams.MATCH_PARENT, 0, 1f));
        float density = getResources().getDisplayMetrics().density;
        for (ShcuiStyleDescriptor.Option option : style.options) {
            android.widget.RadioButton row = new android.widget.RadioButton(getContext());
            row.setText(option.label);
            row.setAllCaps(false);
            row.setMinHeight((int)(48 * density));
            row.setMinWidth((int)(88 * density));
            row.setGravity(android.view.Gravity.CENTER);
            row.setTypeface(android.graphics.Typeface.DEFAULT, android.graphics.Typeface.NORMAL);
            row.setMaxLines(2);
            row.setEllipsize(android.text.TextUtils.TruncateAt.END);
            int textColor = Color.BLACK;
            androidx.core.widget.CompoundButtonCompat.setButtonTintList(row,
                    android.content.res.ColorStateList.valueOf(textColor));
            row.setTextColor(textColor);
            row.setOnClickListener(v -> {
                // RadioButton toggles itself first; undo that optimistic visual change.
                // Only a guarded native write followed by polling determines selection.
                row.setChecked(row.isSelected());
                if (!radioSurface.isAttachedToWindow() || !radioSurface.isShown()) return;
                action.accept(option.value);
            });
            options.addView(row, new android.widget.LinearLayout.LayoutParams(
                    horizontal ? android.view.ViewGroup.LayoutParams.WRAP_CONTENT : android.view.ViewGroup.LayoutParams.MATCH_PARENT,
                    android.view.ViewGroup.LayoutParams.WRAP_CONTENT));
            radioOptions.add(row);
        }
        scroll.addOnLayoutChangeListener((view, left, top, right, bottom, oldLeft, oldTop, oldRight, oldBottom) -> {
            int count = radioOptions.size();
            if (count == 0 || view.getWidth() == 0 || view.getHeight() == 0) return;
            int cellWidth = horizontal ? Math.max((int)(88 * density), view.getWidth() / count)
                    : view.getWidth();
            int cellHeight = Math.max((int)(48 * density),
                    horizontal ? view.getHeight() : view.getHeight() / count);
            for (android.widget.RadioButton row : radioOptions) {
                android.view.ViewGroup.LayoutParams lp = row.getLayoutParams();
                if (lp.width != cellWidth || lp.height != cellHeight) {
                    lp.width = cellWidth;
                    lp.height = cellHeight;
                    row.setLayoutParams(lp);
                }
                float textSize = Math.max(1f, Math.min(cellHeight * .30f, cellWidth * .22f));
                float available = Math.max(1, cellWidth - row.getCompoundPaddingLeft() - row.getCompoundPaddingRight());
                fitNativeTextOnce(row, textSize, available, .94f);
            }
        });
        radioSurface.addOnLayoutChangeListener((view, left, top, right, bottom, oldLeft, oldTop, oldRight, oldBottom) -> {
            int headingHeight = Math.max(1, (int)(view.getHeight() * .18f));
            android.view.ViewGroup.LayoutParams lp = title.getLayoutParams();
            if (lp.height != headingHeight) { lp.height = headingHeight; title.setLayoutParams(lp); }
            float textSize = Math.max(1, Math.min(headingHeight * .76f, view.getWidth() * .14f));
            fitNativeTextOnce(title, textSize, view.getWidth() * .94f, 1f);
        });
        return radioSurface;
    }

    private static void fitNativeTextOnce(android.widget.TextView view, float preferred,
                                          float available, float shrinkPadding) {
        // Measure off-view: assigning preferred then fitted sizes can oscillate layout.
        Paint measure = new Paint(view.getPaint());
        measure.setTextSize(preferred);
        float width = measure.measureText(view.getText().toString());
        float fitted = width > Math.max(1, available)
                ? Math.max(1, preferred * Math.max(1, available) / width * shrinkPadding) : preferred;
        if (Math.abs(view.getTextSize() - fitted) > .1f) {
            view.setTextSize(android.util.TypedValue.COMPLEX_UNIT_PX, fitted);
        }
    }

    boolean hasRadioStyle() { return radioStyle != null; }

    void displayRadioValue(float value) {
        if (radioStyle == null) return;
        String current = "Unmatched";
        for (int i = 0; i < radioOptions.size(); i++) {
            ShcuiStyleDescriptor.Option option = radioStyle.options.get(i);
            android.widget.RadioButton row = radioOptions.get(i);
            boolean match = ShcuiNumberPolicy.isFinite(value) && value == (float)option.value;
            row.setSelected(match);
            row.setChecked(match);
            row.setBackgroundColor(match ? selectedColor : newGrayColor);
            row.setContentDescription(option.label + " " + option.value);
            if (match) current = option.label;
        }
        radioSurface.setContentDescription(nameForButton + " " + current + " " + value);
    }

    void cancelRadioInput() {
        for (android.widget.RadioButton row : radioOptions) {
            if (android.os.Build.VERSION.SDK_INT >= 19) row.cancelPendingInputEvents();
            row.setPressed(false);
        }
    }

    void configureMenu(ShcuiStyleDescriptor style, Runnable action) {
        menuStyle = style;
        menuAction = action;
        meterStyle = ShcuiStyle.Meter.NUMERICAL;
    }
    boolean hasMenuStyle() { return menuStyle != null; }
    void displayMenuValue(float value) {
        if (menuStyle == null) return;
        choiceText = "Unmatched";
        for (ShcuiStyleDescriptor.Option option : menuStyle.options) {
            if (ShcuiNumberPolicy.isFinite(value) && value == (float) option.value) { choiceText = option.label; break; }
        }
        setContentDescription((nameForButton == null ? "" : nameForButton) + " " + choiceText + " " + value);
        invalidate();
    }
    int baseColor() { return selectedColor; }

    void setNumberAction(IntAction action) { numberAction = action; }
    void displayNumber(float value) {
        meterStyle = ShcuiStyle.Meter.NUMERICAL;
        meterValue = value;
        setContentDescription((nameForButton == null ? "" : nameForButton) + " " + value + " " + meterUnit);
        invalidate();
    }

    void setMeterStyle(ShcuiStyle style, String unit) {
        meterStyle = style.meter;
        meterUnit = unit == null ? "" : unit;
    }

    private long lastMeterAccessibilityUpdate;

    void updateStyledMeter(float value, float min, float max) {
        if (!ShcuiNumberPolicy.isFinite(value) || !ShcuiNumberPolicy.isFinite(min) || !ShcuiNumberPolicy.isFinite(max)) return;
        meterValue = value;
        meterNormalized = max > min ? Math.max(0f, Math.min(1f, (value - min) / (max - min))) : 0f;
        // Keep visual updates at the DSP polling rate while publishing useful,
        // discrete accessibility snapshots for continuously changing sensor values.
        long now = android.os.SystemClock.uptimeMillis();
        if (lastMeterAccessibilityUpdate == 0 || now - lastMeterAccessibilityUpdate >= 1500) {
            String name = nameForButton == null ? "" : nameForButton;
            setContentDescription(name + " " + value + (meterUnit.isEmpty() ? "" : " " + meterUnit));
            lastMeterAccessibilityUpdate = now;
        }
        invalidate();
    }

    private final com.DspFaust.DspFaust dspFaust = MainActivity.dspFaust;

    public CustomButton(Context context) {
        super(context);
        init();
    }

    public CustomButton(Context context, AttributeSet attrs) {
        super(context, attrs);
        init();
    }

    private void init() {
        paint = new Paint();
        padPaint = new Paint();
        paint.setAntiAlias(true);
        paint.setStyle(Paint.Style.FILL);
        rectF = new RectF();
    }

    public void setCustomButtonType(String buttonType) { customButtonType = buttonType; }
    public void setNameForButton(String name) { nameForButton = name; setContentDescription(name); }
    public String getDisplayName() {
        return nameForButton == null || nameForButton.isEmpty() ? pathForButton : nameForButton;
    }
    public void setPathForButton(String path) { pathForButton = path; }
    public void setTag(int buttonTag) { tag = buttonTag; }
    int paramIndex() { return tag; }
    public void setInitValuesForButton(ArrayList<Float> inits) { initValues = inits; }

    public void setSelectedColor(int color) {
        selectedColor = color;
        int originalAlpha = Color.alpha(color);
        newGrayColor = ColorUtils.setAlphaComponent(Color.GRAY, originalAlpha);
        newbgColor = ColorUtils.setAlphaComponent(selectedColor, 50);
        newSelectedColor = ColorUtils.setAlphaComponent(selectedColor, 255);

        switch (customButtonType) {
            case "button":
            case "trigCue":
            case "nextCue":
            case "initCue":
            case "prevCue":
            case "trigCounter":
            case "setRef":
                padPaint.setColor(color);
                paint.setColor(color);
                break;
            case "pad":
                paint.setColor(color);
                padPaint.setColor(Color.BLACK);
                break;
            case "checkbox":
                paint.setColor(selected ? selectedColor : newGrayColor);
                break;
            case "vslider":
            case "hslider":
            case "vbargraph":
            case "hbargraph":
                padPaint.setColor(color);
                paint.setColor(newGrayColor);
                break;
            default:
                break;
        }
    }

    public void updateButtonSelectedColor(boolean sel) {
        selected = sel;
        setSelected(sel);
        paint.setColor(sel ? selectedColor : newGrayColor);
        invalidate();
    }

    void displayGateValue(boolean on) {
        if (touchOwner != -1 || isSelected() == on) return;
        setSelected(on);
        if ("checkbox".equals(customButtonType)) {
            updateButtonSelectedColor(on);
        } else {
            padPaint.setColor(on ? selectedColor : Color.BLACK);
            padPaint.setStrokeWidth(on ? 6 : 0);
            invalidate();
        }
    }

    void displaySliderValue(float value) {
        if (touchOwner != -1) return;
        if ("hslider".equals(customButtonType)) {
            if (normalizedHorizontalFill == null || normalizedHorizontalFill != value)
                updateVumeterXButton(value);
        } else if (normalizedVerticalFill == null || normalizedVerticalFill != value) {
            updateVumeterYButton(value);
        }
    }

    void displayPadValue(boolean on, float x, float y) {
        if (touchOwner != -1) return;
        if (padPressed != on) {
            padPressed = on;
            setSelected(on);
            invalidate();
        }
        updatePadButton(x, y);
    }

    public void setLineWidth(int width) { lineWidth = width; }

    @Override
    protected void onSizeChanged(int w, int h, int oldw, int oldh) {
        super.onSizeChanged(w, h, oldw, oldh);
        rebuildStoredFillRects();
    }

    @Override
    protected void onDraw(Canvas canvas) {
        super.onDraw(canvas);
        rebuildStoredFillRects();
        rectF.set(lineWidth, lineWidth, getWidth() - lineWidth, getHeight() - lineWidth);
        if (knobStyle) {
            drawKnob(canvas);
            return;
        }
        if (menuStyle != null || ("nentry".equals(customButtonType) && numberAction != null)) {
            drawValueInput(canvas);
            return;
        }
        if (meterStyle != ShcuiStyle.Meter.ORIGINAL) {
            paint.setColor(selectedColor);
            if (meterStyle == ShcuiStyle.Meter.LED) {
                // Brightness derives from the original RGBA; no replacement palette.
                paint.setAlpha(Math.round(Color.alpha(selectedColor) * meterNormalized));
                float radius = Math.max(0f, Math.min(getWidth(), getHeight()) * 0.35f);
                canvas.drawCircle(rectF.centerX(), rectF.centerY(), radius, paint);
                float side = Math.min(getWidth(), getHeight()) * .48f;
                drawMeterText(canvas, nameForButton == null ? "" : nameForButton,
                        new RectF(rectF.centerX() - side * .5f, rectF.centerY() - side * .5f,
                                rectF.centerX() + side * .5f, rectF.centerY() + side * .5f),
                        Color.argb(Color.alpha(selectedColor), 0, 0, 0),
                        Math.min(side * .54f, 24f * getResources().getDisplayMetrics().scaledDensity));
                return;
            } else {
                // Shared cross-platform numerical surface; color belongs to levels/LEDs.
                paint.setColor(Color.rgb(64, 64, 64));
                canvas.drawRoundRect(rectF, 10, 10, paint);
            }
            String text = choiceText != null ? choiceText : String.format(java.util.Locale.ROOT, "%.4g", meterValue)
                    + (meterUnit.isEmpty() ? "" : " " + meterUnit);
            String name = nameForButton == null ? "" : nameForButton;
            float w = getWidth(), h = getHeight();
            RectF content = new RectF(0, 0, w, h);
            float shortEdge = Math.min(w, h), sp = getResources().getDisplayMetrics().scaledDensity;
            int textColor = meterStyle == ShcuiStyle.Meter.NUMERICAL ? Color.BLACK
                    : Color.argb(Color.alpha(selectedColor), 0, 0, 0);
            drawMeterText(canvas, name, new RectF(content.left + content.width() * .05f,
                    content.top + content.height() * .09f, content.right - content.width() * .05f,
                    content.top + content.height() * .45f), textColor, Math.min(shortEdge * .26f, 24f * sp));
            drawMeterText(canvas, text, new RectF(content.left + content.width() * .05f,
                    content.top + content.height() * .55f, content.right - content.width() * .05f,
                    content.top + content.height() * .91f), textColor, Math.min(shortEdge * .28f, 28f * sp));
            return;
        }

        // Restore paint color at the start of each draw — onDraw sets paint to BLACK
        // for text rendering, which persists across invalidate() calls if setSelectedColor
        // or updateVumeter* is not called first.
        switch (customButtonType != null ? customButtonType : "") {
            case "vbargraph": case "hbargraph":
                paint.setColor(Color.rgb(64, 64, 64)); break;
            case "vslider": case "hslider":
                paint.setColor(newGrayColor); break;
            case "checkbox":
                paint.setColor(selected ? selectedColor : newGrayColor); break;
            case "pad":
                paint.setColor(padPressed ? newbgColor : selectedColor); break;
            default:
                paint.setColor(selectedColor); break;
        }

        canvas.drawRoundRect(rectF, 10, 10, paint);

        switch (customButtonType) {
            case "button":
            case "trigCue":
            case "nextCue":
            case "initCue":
            case "prevCue":
            case "trigCounter":
            case "setRef":
                padPaint.setStyle(Paint.Style.STROKE);
                canvas.drawRoundRect(rectF, 10, 10, padPaint);
                break;
            case "vbargraph": case "hbargraph":
                drawBargraphGradient(canvas);
                break;
            case "vslider":
                padPaint.setStyle(Paint.Style.FILL);
                if (horizontalLine != null) canvas.drawRoundRect(horizontalLine, 10, 10, padPaint);
                break;
            case "hslider":
                padPaint.setStyle(Paint.Style.FILL);
                if (verticalLine != null) canvas.drawRoundRect(verticalLine, 10, 10, padPaint);
                break;
            case "pad":
                padPaint.setStyle(Paint.Style.FILL);
                padPaint.setColor(padPressed ? newSelectedColor : Color.BLACK);
                if (horizontalLine != null) canvas.drawRect(horizontalLine, padPaint);
                if (verticalLine != null) canvas.drawRect(verticalLine, padPaint);
                break;
            default:
                break;
        }

        if ("hbargraph".equals(customButtonType) || "vbargraph".equals(customButtonType)) {
            drawMeterText(canvas, nameForButton == null ? "" : nameForButton,
                    new RectF(getWidth() * .05f, getHeight() * .28f,
                            getWidth() * .95f, getHeight() * .72f), Color.BLACK,
                    Math.min(Math.min(getWidth(), getHeight()) * .28f,
                            24f * getResources().getDisplayMetrics().scaledDensity));
            return;
        }
        paint.setColor(Color.BLACK);
        paint.setTextAlign(Paint.Align.CENTER);
        paint.setFakeBoldText(false);
        paint.setTextSkewX(0);
        paint.setTextSize(Math.min(getWidth() * 0.3f, getHeight() * 0.3f));

        String buttonText = nameForButton != null ? nameForButton : "";
        float textWidth = paint.measureText(buttonText);
        float availableWidth = getWidth();

        if (textWidth > availableWidth) {
            float widthTextSize = paint.getTextSize() * availableWidth / textWidth;
            paint.setTextSize(widthTextSize);
            float heightTextSize = getMaxTextSizeThatFitsHeight(buttonText, paint, getHeight());
            paint.setTextSize(Math.min(widthTextSize, heightTextSize) * 0.95f);
        } else {
            float currentTextSize = paint.getTextSize();
            float heightTextSize = getMaxTextSizeThatFitsHeight(buttonText, paint, getHeight());
            paint.setTextSize(Math.min(currentTextSize, heightTextSize) * 0.95f);
        }

        paint.setFakeBoldText(false);
        float x = getWidth() / 2.0f;
        float y = getHeight() / 2.0f - ((paint.descent() + paint.ascent()) / 2);
        canvas.drawText(buttonText, x, y, paint);
    }

    private void drawMeterText(Canvas canvas, String text, RectF area, int color, float preferred) {
        if (text.isEmpty() || area.width() <= 0 || area.height() <= 0) return;
        paint.setStyle(Paint.Style.FILL);
        paint.setFakeBoldText(false);
        paint.setTextSkewX(0);
        paint.setTextAlign(Paint.Align.LEFT);
        paint.setColor(Color.BLACK);
        String key = text + "\n" + area.width() + ":" + area.height() + ":" + preferred;
        Float size = meterTextSizes.get(key);
        if (size == null) {
            size = ShcuiTextFit.size(paint, text, area.width(), area.height(), preferred);
            if (meterTextSizes.size() >= 16) meterTextSizes.clear();
            meterTextSizes.put(key, size);
        }
        paint.setTextSize(size);
        Rect glyph = new Rect();
        paint.getTextBounds(text, 0, text.length(), glyph);
        float x = area.centerX() - (glyph.left + glyph.right) * .5f;
        float y = area.centerY() - (glyph.top + glyph.bottom) * .5f;
        int save = canvas.save();
        canvas.clipRect(area);
        canvas.drawText(text, x, y, paint);
        canvas.restoreToCount(save);
        paint.setFakeBoldText(false);
    }

    private void drawBargraphGradient(Canvas canvas) {
        boolean horizontal = "hbargraph".equals(customButtonType);
        Float stored = horizontal ? normalizedHorizontalFill : normalizedVerticalFill;
        if (stored == null || !ShcuiNumberPolicy.isFinite(stored) || getWidth() <= 0 || getHeight() <= 0) return;
        float level = Math.max(0, Math.min(1, stored));
        boolean initial = horizontal ? initialHorizontalGradient : initialVerticalGradient;
        if (meterGradient == null || gradientWidth != getWidth() || gradientHeight != getHeight()
                || gradientColor != selectedColor || gradientLevel != level || gradientInitial != initial) {
            int alpha = Math.min(255, Math.round(Color.alpha(selectedColor) * level + (initial ? 25.5f : 0)));
            int endColor = ColorUtils.setAlphaComponent(selectedColor, alpha);
            meterGradient = level >= 1
                    ? new android.graphics.LinearGradient(0, 0, 0, getHeight(), endColor, endColor,
                            android.graphics.Shader.TileMode.CLAMP)
                    : new android.graphics.LinearGradient(horizontal ? getWidth() : 0, 0,
                            0, horizontal ? 0 : getHeight(),
                            new int[]{Color.argb(0, 64, 64, 64), endColor},
                            new float[]{0, 1 - level}, android.graphics.Shader.TileMode.CLAMP);
            gradientWidth = getWidth();
            gradientHeight = getHeight();
            gradientColor = selectedColor;
            gradientLevel = level;
            gradientInitial = initial;
        }
        padPaint.setStyle(Paint.Style.FILL);
        padPaint.setColor(Color.WHITE);
        padPaint.setShader(meterGradient);
        canvas.drawRoundRect(rectF, 10, 10, padPaint);
        padPaint.setShader(null);
        padPaint.setColor(selectedColor);
    }

    private void drawValueInput(Canvas canvas) {
        float w = getWidth(), h = getHeight();
        if (w <= 2 * lineWidth || h <= 2 * lineWidth) return;
        paint.setStyle(Paint.Style.FILL);
        paint.setColor(selectedColor);
        canvas.drawRoundRect(rectF, 10, 10, paint);
        float top = h * .32f;
        String name = nameForButton == null ? "" : nameForButton;
        drawInputText(canvas, name, w * .5f, h * .16f, w - 4 * lineWidth,
                h * .20f, false, menuStyle != null);
        paint.setColor(Color.argb(Color.alpha(selectedColor), 0, 0, 0));
        paint.setStyle(Paint.Style.STROKE);
        paint.setStrokeWidth(Math.max(1f, getResources().getDisplayMetrics().density));
        if (menuStyle != null) {
            canvas.drawRoundRect(new RectF(lineWidth, top, w - lineWidth, h - lineWidth), 6, 6, paint);
            float x = w * .92f, y = top + (h - top) * .5f;
            float r = Math.min(w * .025f, h * .06f);
            canvas.drawLine(x - r, y - r * .5f, x, y + r * .5f, paint);
            canvas.drawLine(x, y + r * .5f, x + r, y - r * .5f, paint);
            drawMenuChoice(canvas, new RectF(w * .05f, top + h * .04f, w * .85f, h * .94f));
        } else {
            // Borders and symbols use the same quarter/half/quarter hit regions.
            canvas.drawRoundRect(new RectF(lineWidth, top, w - lineWidth, h - lineWidth), 6, 6, paint);
            canvas.drawLine(w * .25f, top, w * .25f, h - lineWidth, paint);
            canvas.drawLine(w * .75f, top, w * .75f, h - lineWidth, paint);
            float centerY = top + (h - top) * .5f;
            String value = String.format(java.util.Locale.ROOT, "%.4g", meterValue)
                    + (meterUnit.isEmpty() ? "" : " " + meterUnit);
            drawInputText(canvas, "-", w * .125f, centerY, w * .18f, (h - top) * .45f, true, false);
            drawInputText(canvas, value, w * .5f, centerY, w * .44f, (h - top) * .40f, true, false);
            drawInputText(canvas, "+", w * .875f, centerY, w * .18f, (h - top) * .45f, true, false);
        }
        paint.setTextSkewX(0f);
        paint.setFakeBoldText(false);
        paint.setStyle(Paint.Style.FILL);
    }

    private void drawInputText(Canvas canvas, String text, float x, float y,
                               float width, float size, boolean bold, boolean italic) {
        paint.setStyle(Paint.Style.FILL);
        paint.setColor(Color.BLACK);
        paint.setTextAlign(Paint.Align.CENTER);
        paint.setFakeBoldText(false);
        paint.setTextSkewX(0);
        if (knobStyle) {
            paint.setTextSize(Math.max(1f, Math.min(size,
                    20f * getResources().getDisplayMetrics().scaledDensity)));
        } else {
            paint.setTextSize(Math.max(1f, Math.min(size,
                    (menuStyle != null && italic ? 16f : 28f) * getResources().getDisplayMetrics().scaledDensity)));
        }
        float measured = paint.measureText(text);
        if (measured > Math.max(1f, width)) paint.setTextSize(paint.getTextSize() * Math.max(1f, width) / measured);
        canvas.drawText(text, x, y - (paint.ascent() + paint.descent()) * .5f, paint);
    }

    private void drawMenuChoice(Canvas canvas, RectF area) {
        if (area.width() <= 0 || area.height() <= 0) return;
        android.text.TextPaint text = new android.text.TextPaint(Paint.ANTI_ALIAS_FLAG);
        text.setColor(Color.BLACK);
        text.setTypeface(android.graphics.Typeface.DEFAULT);
        text.setTextSize(18 * getResources().getDisplayMetrics().scaledDensity);
        int lines = Math.max(1, (int)(area.height() / text.getFontSpacing()));
        String label = choiceText == null ? "Unmatched" : choiceText;
        android.text.StaticLayout layout = android.text.StaticLayout.Builder.obtain(label, 0,
                label.length(), text, Math.max(1, (int)area.width()))
                .setAlignment(android.text.Layout.Alignment.ALIGN_CENTER).setIncludePad(false)
                .setMaxLines(lines).setEllipsize(android.text.TextUtils.TruncateAt.END).build();
        int save = canvas.save();
        canvas.clipRect(area);
        canvas.translate(area.left, area.top + Math.max(0, (area.height() - layout.getHeight()) * .5f));
        layout.draw(canvas);
        canvas.restoreToCount(save);
    }

    private void drawKnob(Canvas canvas) {
        float w = getWidth(), h = getHeight();
        if (w <= 2 * lineWidth || h <= 2 * lineWidth) return;
        paint.setStyle(Paint.Style.FILL);
        paint.setColor(newGrayColor);
        canvas.drawRoundRect(rectF, 10, 10, paint);
        float diameter = Math.min(w * .94f, h * .64f);
        float thickness = Math.max(1, diameter * .20f);
        float radius = Math.max(0, (diameter - thickness) * .5f);
        RectF arc = new RectF(w * .5f - radius, h * .52f - radius,
                w * .5f + radius, h * .52f + radius);
        paint.setStyle(Paint.Style.STROKE);
        paint.setStrokeWidth(thickness);
        paint.setStrokeCap(Paint.Cap.ROUND);
        paint.setColor(selectedColor);
        canvas.drawArc(arc, 135, (float)(270 * knobPosition), false, paint);
        paint.setStrokeCap(Paint.Cap.BUTT);
        drawInputText(canvas, nameForButton == null ? "" : nameForButton,
                w * .5f, h * .10f, w * .94f,
                Math.min(h * .18f, 16f * getResources().getDisplayMetrics().scaledDensity), false, false);
        drawInputText(canvas, String.format(java.util.Locale.ROOT, "%.4g", meterValue)
                + (meterUnit.isEmpty() ? "" : " " + meterUnit),
                w * .5f, h * .92f, w * .94f, h * .14f, false, false);
        paint.setFakeBoldText(false);
        paint.setTextSkewX(0);
    }

    @Override
    protected void onVisibilityChanged(View changedView, int visibility) {
        super.onVisibilityChanged(changedView, visibility);
        if (visibility != View.VISIBLE && knobPointers != null) cancelInput();
        if (visibility == View.VISIBLE) {
            setSelectedColor(selectedColor);
            rebuildStoredFillRects();
            invalidate();
        }
    }

    @Override
    protected void onDetachedFromWindow() {
        cancelInput();
        super.onDetachedFromWindow();
    }

    void cancelInput() {
        cancelKnobInput();
        cancelRadioInput();
        if (touchOwner == -1) return;
        touchOwner = -1;
        if (dspFaust == MainActivity.dspFaust && dspFaust != null &&
                ("button".equals(customButtonType) || "pad".equals(customButtonType))) {
            writeGesture(pathForButton, 0);
        }
        padPressed = false;
        if ("hslider".equals(customButtonType) || "vslider".equals(customButtonType)) {
            paint.setColor(newGrayColor);
            padPaint.setColor(selectedColor);
        } else {
            paint.setColor(selectedColor);
            padPaint.setColor(Color.BLACK);
            padPaint.setStrokeWidth(0);
        }
        invalidate();
    }

    @Override
    public boolean onTouchEvent(MotionEvent event) {
        if (dspFaust == null || dspFaust != MainActivity.dspFaust
                || !(performanceActive == null ? dspFaust.isRunning() : performanceActive.getAsBoolean())
                || customButtonType.endsWith("bargraph")) return false;
        if (knobStyle) return knobTouch(event);
        if (menuStyle != null) {
            if (event.getActionMasked() == MotionEvent.ACTION_DOWN && menuAction != null) menuAction.run();
            return true;
        }
        if ("nentry".equals(customButtonType)) {
            if (event.getActionMasked() == MotionEvent.ACTION_DOWN && numberAction != null) {
                numberAction.accept(event.getX() < getWidth() * .25f ? -1
                        : event.getX() > getWidth() * .75f ? 1 : 0);
            }
            return true;
        }
        switch (event.getActionMasked()) {
            case MotionEvent.ACTION_DOWN:
                touchOwner = event.getPointerId(0);
                if (onTouchListener != null) onTouchListener.onTouchDown(event, this);
                switch (customButtonType) {
                    case "checkbox":
                        updateButtonSelectedColor(selected);
                        break;
                    case "button":
                    case "trigCue":
                    case "nextCue":
                    case "initCue":
                    case "prevCue":
                    case "trigCounter":
                    case "setRef":
                        padPaint.setStrokeWidth(6);
                        paint.setColor(newbgColor);
                        break;
                    case "pad":
                        padPressed = true;
                        paint.setColor(newbgColor);
                        padPaint.setColor(newSelectedColor);
                        break;
                    case "vslider":
                    case "hslider":
                        paint.setColor(newGrayColor);
                        padPaint.setColor(selectedColor);
                        break;
                }
                break;

            case MotionEvent.ACTION_POINTER_UP:
            case MotionEvent.ACTION_UP:
                int released = event.getActionIndex();
                if (event.getPointerId(released) != touchOwner) break;
                if (event.getX(released) < 0 || event.getX(released) >= getWidth()
                        || event.getY(released) < 0 || event.getY(released) >= getHeight()) {
                    cancelInput();
                    break;
                }
                touchOwner = -1;
                if (onClickListener != null) onClickListener.onClick(this);
                switch (customButtonType) {
                    case "checkbox":
                        selected = !selected;
                        updateButtonSelectedColor(selected);
                        break;
                    case "button":
                    case "trigCue":
                    case "nextCue":
                    case "initCue":
                    case "prevCue":
                    case "trigCounter":
                    case "setRef":
                        paint.setColor(selectedColor);
                        padPaint.setStrokeWidth(0);
                        break;
                    case "pad":
                        padPressed = false;
                        paint.setColor(selectedColor);
                        padPaint.setColor(Color.BLACK);
                        break;
                    case "vslider":
                    case "hslider":
                        paint.setColor(newGrayColor);
                        padPaint.setColor(selectedColor);
                        break;
                }
                if (onTouchListener != null) onTouchListener.onTouchUp(event, this);
                break;

            case MotionEvent.ACTION_CANCEL:
                cancelInput();
                break;

            case MotionEvent.ACTION_MOVE:
                if (touchOwner == -1) break;
                if (onTouchListener != null) onTouchListener.onTouchMove(event, this);
                float touchX = event.getX();
                float touchY = event.getY();
                switch (customButtonType) {
                    case "checkbox":
                        updateButtonSelectedColor(selected);
                        break;
                    case "button":
                    case "trigCue":
                    case "nextCue":
                    case "initCue":
                    case "prevCue":
                    case "trigCounter":
                    case "setRef":
                        paint.setColor(newbgColor);
                        padPaint.setStrokeWidth(6);
                        break;
                    case "hslider":
                        paint.setColor(newGrayColor);
                        padPaint.setColor(selectedColor);
                        touchX = Math.max(0, Math.min(getWidth(), touchX));
                        verticalLine = new RectF(0 + (lineWidth * 2 / 2), 0 + (lineWidth * 2 / 2),
                                touchX - (lineWidth * 2 / 2), getHeight() - (lineWidth * 2 / 2));
                        invalidate();
                        break;
                    case "vslider":
                        paint.setColor(newGrayColor);
                        padPaint.setColor(selectedColor);
                        touchY = Math.max(0, Math.min(getHeight(), touchY));
                        horizontalLine = new RectF(0 + (lineWidth * 2 / 2), touchY + (lineWidth * 2 / 2),
                                getWidth() - (lineWidth * 2 / 2), getHeight() - (lineWidth * 2 / 2));
                        invalidate();
                        break;
                    case "pad":
                        padPressed = true;
                        paint.setColor(newbgColor);
                        padPaint.setColor(newSelectedColor);
                        touchX = Math.max(0, Math.min(getWidth(), touchX));
                        touchY = Math.max(0, Math.min(getHeight(), touchY));
                        horizontalLine = new RectF(0, touchY - (lineWidth / 2), getWidth(), touchY + lineWidth / 2);
                        verticalLine = new RectF(touchX - lineWidth / 2, 0, touchX + lineWidth / 2, getHeight());
                        invalidate();
                        break;
                }
                break;
        }
        invalidate();
        return true;
    }

    public void setOnCustomClickListener(OnCustomClickListener listener) { onClickListener = listener; }
    public void setOnTouchListener(OnTouchListener listener) { onTouchListener = listener; }

    public interface OnCustomClickListener {
        void onClick(CustomButton button);
    }

    public interface OnTouchListener {
        void onTouchDown(MotionEvent event, CustomButton button);
        void onTouchUp(MotionEvent event, CustomButton button);
        void onTouchMove(MotionEvent event, CustomButton button);
    }

    // ── Setup methods ────────────────────────────────────────────

    public void setupToggleButton() {
        setSelectedColor(selectedColor);
        selected = (initValues != null && !initValues.isEmpty() && initValues.get(0) >= 0.5f);
        updateButtonSelectedColor(selected);
        setOnTouchListener(new OnTouchListener() {
            @Override public void onTouchDown(MotionEvent e, CustomButton b) {}
            @Override public void onTouchUp(MotionEvent e, CustomButton b) {
                if (dspFaust != null)
                    writeGesture(pathForButton, selected ? 1 : 0);
            }
            @Override public void onTouchMove(MotionEvent e, CustomButton b) {}
        });
    }

    public void setupTrigCueButton()   {  }
    public void setupNextCueButton()   {  }
    public void setupPrevCueButton()   {  }
    public void setupInitCueButton()   {  }
    public void setupSetRefButton()    {  }

    public void setupTrigCounterButton() {
        setupTrigCounterButtonWithValue(null);
    }

    /**
     * Init trigCounter with an explicit saved value (bypasses DSP read).
     * Pass null to read from DSP (legacy behaviour).
     */
    public void setupTrigCounterButtonWithValue(Float savedValue) {
        if (dspFaust == null) return;
        float minValue = dspFaust.getParamMin(pathForButton);
        float maxValue = dspFaust.getParamMax(pathForButton);
        float step = dspFaust.getParamStep(tag);
        // Prefer the explicitly supplied saved value; fall back to live DSP read
        float initialValue = (savedValue != null) ? savedValue : dspFaust.getParamValue(pathForButton);
        final CustomCounter counter = new CustomCounter(minValue, maxValue, step, initialValue);
        counter.reset();
        float currentValue = counter.getCurrentValue();
        // Write back so DSP matches the counter state
        dspFaust.setParamValue(pathForButton, currentValue);
        android.util.Log.i("SHCdyna", "setupTrigCounterButton: " + nameForButton
                + " saved=" + savedValue + " initial=" + initialValue + " current=" + currentValue);
        showCounterTip(currentValue);
        setOnCustomClickListener(button -> {
            counter.increment();
            float val = counter.getCurrentValue();
            if (dspFaust != null) dspFaust.setParamValue(pathForButton, val);
            showCounterTip(val);
        });
    }

    /** Same as setupTrigCounterButton but does NOT update tips (caller handles tips). */
    public void setupTrigCounterButtonSilent() {
        if (dspFaust == null) return;
        float minValue = dspFaust.getParamMin(pathForButton);
        float maxValue = dspFaust.getParamMax(pathForButton);
        float step = dspFaust.getParamStep(tag);
        float initialValue = dspFaust.getParamValue(pathForButton);
        final CustomCounter counter = new CustomCounter(minValue, maxValue, step, initialValue);
        counter.reset();
        float currentValue = counter.getCurrentValue();
        dspFaust.setParamValue(pathForButton, currentValue);
        setOnCustomClickListener(button -> {
            counter.increment();
            float val = counter.getCurrentValue();
            if (dspFaust != null) dspFaust.setParamValue(pathForButton, val);
            showCounterTip(val);
        });
    }

    public void setupTouchScreenXButton() {
        getViewTreeObserver().addOnGlobalLayoutListener(new ViewTreeObserver.OnGlobalLayoutListener() {
            @Override public void onGlobalLayout() {
                getViewTreeObserver().removeOnGlobalLayoutListener(this);
                updateVumeterXButton(initValues != null ? initValues.get(0) : 0);
            }
        });
        setOnTouchListener(new OnTouchListener() {
            @Override public void onTouchDown(MotionEvent e, CustomButton b) {
                applyHorizontalSliderTouch(e);
            }
            @Override public void onTouchUp(MotionEvent e, CustomButton b) {
                applyHorizontalSliderTouch(e);
            }
            @Override public void onTouchMove(MotionEvent e, CustomButton b) {
                applyHorizontalSliderTouch(e);
            }
        });
    }

    public void setupTouchScreenYButton() {
        getViewTreeObserver().addOnGlobalLayoutListener(new ViewTreeObserver.OnGlobalLayoutListener() {
            @Override public void onGlobalLayout() {
                getViewTreeObserver().removeOnGlobalLayoutListener(this);
                updateVumeterYButton(initValues != null ? initValues.get(0) : 0);
            }
        });
        setOnTouchListener(new OnTouchListener() {
            @Override public void onTouchDown(MotionEvent e, CustomButton b) {
                applyVerticalSliderTouch(e);
            }
            @Override public void onTouchUp(MotionEvent e, CustomButton b) {
                applyVerticalSliderTouch(e);
            }
            @Override public void onTouchMove(MotionEvent e, CustomButton b) {
                applyVerticalSliderTouch(e);
            }
        });
    }

    private void applyHorizontalSliderTouch(MotionEvent e) {
        if (dspFaust == null || getWidth() <= 0) return;
        float normX = clampValue(e.getX() / getWidth(), 0, 1);
        updateVumeterXButton(normX);
        float scaledX = scaleValue(normX,
                dspFaust.getParamMin(pathForButton), dspFaust.getParamMax(pathForButton));
        writeGesture(pathForButton, scaledX);
    }

    private void applyVerticalSliderTouch(MotionEvent e) {
        if (dspFaust == null || getHeight() <= 0) return;
        float normY = clampValue(1 - (e.getY() / getHeight()), 0, 1);
        updateVumeterYButton(normY);
        float scaledY = scaleValue(normY,
                dspFaust.getParamMin(pathForButton), dspFaust.getParamMax(pathForButton));
        writeGesture(pathForButton, scaledY);
    }

    public void setupPadButton() {
        getViewTreeObserver().addOnGlobalLayoutListener(new ViewTreeObserver.OnGlobalLayoutListener() {
            @Override public void onGlobalLayout() {
                getViewTreeObserver().removeOnGlobalLayoutListener(this);
                updatePadButton(
                        initValues != null ? initValues.get(0) : 0,
                        initValues != null ? initValues.get(1) : 0);
            }
        });
        setOnTouchListener(new OnTouchListener() {
            @Override public void onTouchDown(MotionEvent e, CustomButton b) {
                if (dspFaust != null) writeGesture(pathForButton, 1);
            }
            @Override public void onTouchUp(MotionEvent e, CustomButton b) {
                if (dspFaust != null) writeGesture(pathForButton, 0);
            }
            @Override public void onTouchMove(MotionEvent e, CustomButton b) {
                if (dspFaust == null) return;
                float nx = clampValue(e.getX() / getWidth(), 0, 1);
                float ny = clampValue(1 - (e.getY() / getHeight()), 0, 1);
                updatePadButton(nx, ny);
                writeGesture(pathForButton + "_X",
                        scaleValue(nx, dspFaust.getParamMin(pathForButton + "_X"), dspFaust.getParamMax(pathForButton + "_X")));
                writeGesture(pathForButton + "_Y",
                        scaleValue(ny, dspFaust.getParamMin(pathForButton + "_Y"), dspFaust.getParamMax(pathForButton + "_Y")));
            }
        });
    }

    public void updatePadButton(float normX, float normY) {
        if (getWidth() <= 0 || getHeight() <= 0) return;
        float lx = mapValue(clampValue(normX, 0, 1), 0, 1, 0, getWidth());
        float ly = mapValue(clampValue(normY, 0, 1), 0, 1, getHeight(), 0);
        if (horizontalLine != null && verticalLine != null && horizontalLine.top == ly
                && horizontalLine.right == getWidth() && verticalLine.left == lx
                && verticalLine.bottom == getHeight()) return;
        horizontalLine = new RectF(0, ly, getWidth(), ly + lineWidth);
        verticalLine = new RectF(lx, 0, lx + lineWidth, getHeight());
        invalidate();
    }

    public void setupButton() {
        setOnTouchListener(new OnTouchListener() {
            @Override public void onTouchDown(MotionEvent e, CustomButton b) {
                if (dspFaust != null) writeGesture(pathForButton, 1);
            }
            @Override public void onTouchUp(MotionEvent e, CustomButton b) {
                if (dspFaust != null) writeGesture(pathForButton, 0);
            }
            @Override public void onTouchMove(MotionEvent e, CustomButton b) {}
        });
    }

    public void setupVumeterXButton() {
        paint.setColor(newGrayColor);
        padPaint.setColor(selectedColor);
        getViewTreeObserver().addOnGlobalLayoutListener(new ViewTreeObserver.OnGlobalLayoutListener() {
            @Override public void onGlobalLayout() {
                getViewTreeObserver().removeOnGlobalLayoutListener(this);
                updateVumeterXButton(initValues != null ? initValues.get(0) : 0);
                initialHorizontalGradient = true;
            }
        });
    }

    public void updateVumeterXButton(float value) {
        initialHorizontalGradient = false;
        normalizedHorizontalFill = clampValue(value, 0, 1);
        paint.setColor(newGrayColor);
        padPaint.setColor(selectedColor);
        rebuildStoredFillRects();
        invalidate();
    }

    public void setupVumeterYButton() {
        paint.setColor(newGrayColor);
        padPaint.setColor(selectedColor);
        getViewTreeObserver().addOnGlobalLayoutListener(new ViewTreeObserver.OnGlobalLayoutListener() {
            @Override public void onGlobalLayout() {
                getViewTreeObserver().removeOnGlobalLayoutListener(this);
                updateVumeterYButton(initValues != null ? initValues.get(0) : 0);
                initialVerticalGradient = true;
            }
        });
    }

    public void updateVumeterYButton(float value) {
        initialVerticalGradient = false;
        normalizedVerticalFill = clampValue(value, 0, 1);
        paint.setColor(newGrayColor);
        padPaint.setColor(selectedColor);
        rebuildStoredFillRects();
        invalidate();
    }

    private void rebuildStoredFillRects() {
        if (getWidth() <= 0 || getHeight() <= 0) return;
        if (normalizedHorizontalFill != null) {
            float lx = mapValue(normalizedHorizontalFill, 0, 1, 0, getWidth());
            verticalLine = new RectF(lineWidth, lineWidth, lx - lineWidth, getHeight() - lineWidth);
        }
        if (normalizedVerticalFill != null) {
            float ly = mapValue(normalizedVerticalFill, 0, 1, getHeight(), 0);
            horizontalLine = new RectF(lineWidth, ly + lineWidth,
                    getWidth() - lineWidth, getHeight() - lineWidth);
        }
    }

    // ── Utility ──────────────────────────────────────────────────

    public static float mapValue(float value, float fromLow, float fromHigh, float toLow, float toHigh) {
        return toLow + (value - fromLow) * (toHigh - toLow) / (fromHigh - fromLow);
    }

    public static float clampValue(float value, float min, float max) {
        return Math.max(min, Math.min(max, value));
    }

    public float scaleValue(float value, float min, float max) {
        return min + (max - min) * value;
    }

    private float getMaxTextSizeThatFitsHeight(String text, Paint p, float maxHeight) {
        float textSize = p.getTextSize();
        while (getTextHeight(text, p) > maxHeight && textSize > 0) {
            textSize--;
            p.setTextSize(textSize);
        }
        return textSize;
    }

    private float getTextHeight(String text, Paint p) {
        Rect textBounds = new Rect();
        p.getTextBounds(text, 0, text.length(), textBounds);
        return textBounds.height();
    }
}
