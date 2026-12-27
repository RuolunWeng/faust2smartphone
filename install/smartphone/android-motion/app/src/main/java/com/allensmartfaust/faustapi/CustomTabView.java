package com.allensmartfaust.faustapi;

import android.content.Context;
import android.graphics.Color;
import android.graphics.Typeface;
import android.graphics.drawable.GradientDrawable;
import android.graphics.drawable.StateListDrawable;
import android.util.AttributeSet;
import android.view.Gravity;
import android.view.View;
import android.view.ViewGroup;
import android.widget.FrameLayout;
import android.widget.HorizontalScrollView;
import android.widget.LinearLayout;
import android.widget.TextView;

import java.util.ArrayList;
import java.util.Collections;
import java.util.Comparator;
import java.util.HashMap;
import java.util.List;
import java.util.Map;

public class CustomTabView extends LinearLayout {
    private final Map<String, FrameLayout> contentLayouts = new HashMap<>();
    private final List<TextView> tabButtons = new ArrayList<>();
    private final FrameLayout contentLayout;
    private final LinearLayout tabLayout;
    private final HorizontalScrollView tabScroll;
    private String selectedTab;
    private Runnable onSelectionChanged;

    String getSelectedTab() { return selectedTab; }
    void setOnSelectionChanged(Runnable listener) { onSelectionChanged = listener; }

    public CustomTabView(Context context) {
        this(context, null);
    }

    public CustomTabView(Context context, AttributeSet attrs) {
        super(context, attrs);
        setOrientation(VERTICAL);
        tabLayout = new LinearLayout(context);
        tabScroll = new HorizontalScrollView(context);
        tabScroll.setFillViewport(true);
        tabScroll.addView(tabLayout, new FrameLayout.LayoutParams(
                LayoutParams.WRAP_CONTENT, LayoutParams.WRAP_CONTENT));
        addView(tabScroll, new LayoutParams(LayoutParams.MATCH_PARENT, LayoutParams.WRAP_CONTENT));

        contentLayout = new FrameLayout(context);
        addView(contentLayout, new LayoutParams(LayoutParams.MATCH_PARENT, 0, 1f));
    }

    public void addTab(String title, View contentView) {
        FrameLayout page = contentLayouts.get(title);
        if (page == null) {
            page = new PercentPage(getContext());
            page.setVisibility(INVISIBLE);
            contentLayouts.put(title, page);
            contentLayout.addView(page, new FrameLayout.LayoutParams(
                    LayoutParams.MATCH_PARENT, LayoutParams.MATCH_PARENT));
            tabButtons.add(createTabButton(title));
        }
        page.addView(contentView);
    }

    void addControl(String title, View control, int[] rect) {
        control.setLayoutParams(new PercentLayoutParams(rect));
        addTab(title, control);
    }

    private TextView createTabButton(final String title) {
        TextView button = new TextView(getContext());
        button.setText(title);
        button.setGravity(Gravity.CENTER);
        button.setSingleLine(true);
        button.setTextSize(16);
        button.setTypeface(Typeface.DEFAULT, Typeface.BOLD);
        button.setTextColor(Color.WHITE);
        button.setPadding(dp(16), dp(8), dp(16), dp(8));
        button.setMinWidth(dp(80));
        button.setMinHeight(dp(48));

        StateListDrawable background = new StateListDrawable();
        background.addState(new int[]{android.R.attr.state_selected}, tabBackground(Color.rgb(122, 0, 0)));
        background.addState(new int[]{}, tabBackground(Color.rgb(50, 50, 50)));
        button.setBackground(background);
        button.setOnClickListener(view -> selectTab(button));
        return button;
    }

    private GradientDrawable tabBackground(int color) {
        GradientDrawable background = new GradientDrawable();
        background.setCornerRadius(dp(8));
        background.setColor(color);
        return background;
    }

    private int dp(int value) {
        return Math.round(value * getResources().getDisplayMetrics().density);
    }

    public void setupTabButtons() {
        setupTabButtons(null);
    }

    void setupTabButtons(final String generated) {
        if (tabButtons.isEmpty()) return;
        Collections.sort(tabButtons, new Comparator<TextView>() {
            @Override
            public int compare(TextView a, TextView b) {
                String left = a.getText().toString();
                String right = b.getText().toString();
                return ShcuiExtraPage.compareTabs(left, right, generated);
            }
        });
        tabLayout.removeAllViews();
        for (TextView button : tabButtons) {
            tabLayout.addView(button, new LayoutParams(LayoutParams.WRAP_CONTENT, LayoutParams.WRAP_CONTENT, 1));
        }
        showContentView(selectedTab == null ? tabButtons.get(0).getText().toString() : selectedTab);
    }

    private void selectTab(TextView button) {
        showContentView(button.getText().toString());
        tabScroll.smoothScrollTo(button.getLeft() - (tabScroll.getWidth() - button.getWidth()) / 2, 0);
    }

    void selectTabNamed(String title) {
        for (TextView button : tabButtons) {
            if (title.contentEquals(button.getText())) {
                selectTab(button);
                return;
            }
        }
    }

    public void showContentView(String title) {
        if (!contentLayouts.containsKey(title)) return;
        boolean changed = !title.equals(selectedTab);
        selectedTab = title;
        for (Map.Entry<String, FrameLayout> entry : contentLayouts.entrySet()) {
            // Keep offscreen pages measured so controls can initialize before their first tap.
            entry.getValue().setVisibility(entry.getKey().equals(title) ? VISIBLE : INVISIBLE);
        }
        for (TextView button : tabButtons) {
            button.setSelected(title.contentEquals(button.getText()));
        }
        if (changed && onSelectionChanged != null) onSelectionChanged.run();
    }

    public Map<String, FrameLayout> getContentLayouts() {
        return contentLayouts;
    }

    private static final class PercentLayoutParams extends FrameLayout.LayoutParams {
        final int[] rect;

        PercentLayoutParams(int[] rect) {
            super(0, 0, Gravity.TOP | Gravity.LEFT);
            this.rect = rect;
        }
    }

    private static final class PercentPage extends FrameLayout {
        PercentPage(Context context) {
            super(context);
        }

        @Override
        protected void onMeasure(int widthSpec, int heightSpec) {
            int width = MeasureSpec.getSize(widthSpec);
            int height = MeasureSpec.getSize(heightSpec);
            for (int index = 0; index < getChildCount(); index++) {
                ViewGroup.LayoutParams params = getChildAt(index).getLayoutParams();
                if (!(params instanceof PercentLayoutParams)) continue;
                PercentLayoutParams control = (PercentLayoutParams) params;
                control.leftMargin = ShcuiGeometry.pixels(control.rect[0], width);
                control.topMargin = ShcuiGeometry.pixels(control.rect[1], height);
                control.width = ShcuiGeometry.pixels(control.rect[2], width) - control.leftMargin;
                control.height = ShcuiGeometry.pixels(control.rect[3], height) - control.topMargin;
            }
            super.onMeasure(widthSpec, heightSpec);
        }
    }
}
