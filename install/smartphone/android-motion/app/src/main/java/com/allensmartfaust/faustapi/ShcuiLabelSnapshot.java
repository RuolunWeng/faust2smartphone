package com.allensmartfaust.faustapi;

import org.json.JSONArray;
import org.json.JSONObject;

import java.nio.charset.StandardCharsets;
import java.util.Collections;
import java.util.HashMap;
import java.util.HashSet;
import java.util.Map;
import java.util.Set;

/** Display-only labels owned by one UI build; addresses remain the binding keys. */
final class ShcuiLabelSnapshot {
    private static final int MAX_JSON_CHARS = 1024 * 1024;
    private static final int MAX_JSON_DEPTH = 128;
    private static final int MAX_UI_DEPTH = 32;
    private static final int MAX_NODES = 4096;
    private static final int MAX_ADDRESS_CHARS = 4096;
    private static final int MAX_LABEL_CHARS = 1024;
    private final Map<String, String> labels;

    private ShcuiLabelSnapshot(Map<String, String> labels) {
        this.labels = Collections.unmodifiableMap(new HashMap<>(labels));
    }

    static ShcuiLabelSnapshot parse(String json) {
        Map<String, String> labels = new HashMap<>();
        try {
            if (!boundedJson(json)) return new ShcuiLabelSnapshot(labels);
            JSONArray ui = new JSONObject(json).getJSONArray("ui");
            visit(ui, labels, new HashSet<>(), new int[]{0}, 0);
        } catch (Exception invalid) {
            labels.clear();
        }
        return new ShcuiLabelSnapshot(labels);
    }

    String displayName(String address, String fallback) {
        String label = labels.get(address);
        return label == null ? fallback : label;
    }

    private static void visit(JSONArray items, Map<String, String> labels,
                              Set<String> seen, int[] count, int depth) throws Exception {
        if (depth > MAX_UI_DEPTH) throw new IllegalArgumentException("UI depth limit");
        for (int i = 0; i < items.length(); i++) {
            if (++count[0] > MAX_NODES) throw new IllegalArgumentException("UI node limit");
            JSONObject item = items.getJSONObject(i);
            if (item.has("items")) {
                visit(item.getJSONArray("items"), labels, seen, count, depth + 1);
            }
            Object rawAddress = item.opt("address");
            if (rawAddress == null) continue;
            if (!(rawAddress instanceof String)) throw new IllegalArgumentException("Invalid UI address");
            String address = (String)rawAddress;
            if (!address.startsWith("/") || address.length() > MAX_ADDRESS_CHARS)
                throw new IllegalArgumentException("Invalid UI address");
            // An ambiguous document must never select the first or last label.
            if (!seen.add(address)) throw new IllegalArgumentException("Duplicate UI address");
            Object rawLabel = item.opt("label");
            if (!(rawLabel instanceof String)) continue;
            String label = (String)rawLabel;
            if (!label.isEmpty() && label.length() <= MAX_LABEL_CHARS)
                labels.put(address, label);
        }
    }

    private static boolean boundedJson(String json) {
        if (json == null || json.length() > MAX_JSON_CHARS
                || json.getBytes(StandardCharsets.UTF_8).length > MAX_JSON_CHARS) return false;
        int depth = 0;
        boolean quoted = false;
        boolean escaped = false;
        // Bound nesting before org.json's recursive parser sees the document.
        for (int i = 0; i < json.length(); i++) {
            char c = json.charAt(i);
            if (quoted) {
                if (escaped) escaped = false;
                else if (c == '\\') escaped = true;
                else if (c == '"') quoted = false;
            } else if (c == '"') quoted = true;
            else if (c == '{' || c == '[') {
                if (++depth > MAX_JSON_DEPTH) return false;
            } else if ((c == '}' || c == ']') && --depth < 0) return false;
        }
        return !quoted && depth == 0;
    }
}
