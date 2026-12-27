package com.allensmartfaust.faustapi;

import org.json.JSONArray;
import org.json.JSONObject;
import org.json.JSONException;
import java.util.Collections;
import java.util.HashSet;
import java.util.LinkedHashMap;
import java.util.Map;
import java.util.Set;

/** Presentation only. Never add controls to the relay descriptor or rewrite the DSP. */
final class ShcuiExtraPage {
    private final Set<String> seen = new HashSet<>();
    private final Set<String> tabs = new HashSet<>();
    private final Map<String, String> rows = new LinkedHashMap<>();
    private int count;

    static int compareTabs(String left, String right, String generated) {
        boolean a = left.equals(generated), b = right.equals(generated);
        if (a != b) return a ? 1 : -1;
        int order = left.compareToIgnoreCase(right);
        return order != 0 ? order : left.compareTo(right);
    }

    static Map<String, String> plan(String json) {
        if (!ShcuiLabelSnapshot.boundedJson(json)) throw new IllegalArgumentException("Invalid UI size or depth");
        ShcuiExtraPage page = new ShcuiExtraPage();
        try {
            page.visit(new JSONObject(json).getJSONArray("ui"), 0, false);
        } catch (JSONException invalid) {
            throw new IllegalArgumentException("Invalid UI description", invalid);
        }
        String title = "Extra";
        for (int n = 2; page.tabs.contains(title); n++) title = "Extra" + n;
        int y = 4;
        for (Map.Entry<String, String> row : page.rows.entrySet()) {
            row.setValue(title + " hslider 6 " + y + " 88 19 80 160 160 255");
            y += 24;
        }
        return Collections.unmodifiableMap(page.rows);
    }

    private void visit(JSONArray items, int depth, boolean restricted) throws JSONException {
        if (depth > 32) throw new IllegalArgumentException("UI groups too deep");
        for (int i = 0; i < items.length(); i++) {
            if (++count > 4096) throw new IllegalArgumentException("Too many UI entries");
            JSONObject item = items.getJSONObject(i);
            JSONArray meta = item.has("meta") ? item.getJSONArray("meta") : null;
            boolean annotated = meta != null && meta.length() > 0;
            if (item.has("items")) {
                visit(item.getJSONArray("items"), depth + 1, restricted || annotated);
                continue;
            }
            String path = item.getString("address");
            if (!path.startsWith("/") || path.length() < 2 || !seen.add(path))
                throw new IllegalArgumentException("Invalid or duplicate control address");
            for (int j = 0; annotated && j < meta.length(); j++) {
                JSONObject entry = meta.getJSONObject(j);
                if (entry.has("SHCUI")) tabs.add(entry.getString("SHCUI").trim().split("\\s+")[0]);
            }
            // No inferred presentation for hidden, motion, pad or locally restricted controls.
            if (restricted || annotated || !"hslider".equals(item.getString("type")) ||
                    path.endsWith("_X") || path.endsWith("_Y")) continue;
            double lo = item.getDouble("min"), hi = item.getDouble("max");
            double step = item.getDouble("step"), init = item.getDouble("init");
            if (!(lo >= -Float.MAX_VALUE && hi <= Float.MAX_VALUE && lo < hi &&
                    init >= lo && init <= hi && step > 0 && step <= hi - lo))
                throw new IllegalArgumentException("Invalid slider range or step");
            if (rows.size() >= 4) throw new IllegalArgumentException("Extra page supports up to four sliders");
            rows.put(path, "");
        }
    }
}
