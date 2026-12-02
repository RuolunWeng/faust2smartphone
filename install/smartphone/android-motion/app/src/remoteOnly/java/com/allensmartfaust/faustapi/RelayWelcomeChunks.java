package com.allensmartfaust.faustapi;

import org.json.JSONException;
import org.json.JSONObject;

final class RelayWelcomeChunks {
    private static final int MAX_WELCOME_LENGTH = 4 * 1024 * 1024;
    private static final int MAX_PARTS = 4096;
    private StringBuilder data;
    private long id;
    private int count;
    private int next;

    JSONObject accept(JSONObject frame) throws JSONException {
        if (!"chunk".equals(frame.getString("type"))) {
            if (data != null) throw new JSONException("Interrupted Relay welcome");
            return frame;
        }

        long frameId = index(frame, "id", 9_007_199_254_740_991L);
        int part = (int) index(frame, "part", MAX_PARTS);
        int total = (int) index(frame, "of", MAX_PARTS);
        String payload = frame.getString("data");
        if (part >= total || payload.isEmpty()) {
            throw new JSONException("Invalid Relay chunk");
        }
        if (data == null && part == 0) {
            data = new StringBuilder();
            id = frameId;
            count = total;
            next = 0;
        }
        if (data == null || frameId != id || total != count || part != next ||
                payload.length() > MAX_WELCOME_LENGTH - data.length()) {
            throw new JSONException("Invalid Relay chunk sequence");
        }
        data.append(payload);
        if (++next < count) return null;

        String message = data.toString();
        data = null;
        JSONObject welcome = new JSONObject(message);
        if (!"welcome".equals(welcome.getString("type"))) throw new JSONException("Expected a Relay welcome");
        return welcome;
    }

    private static long index(JSONObject frame, String field, long maximum) throws JSONException {
        Object value = frame.get(field);
        if (!(value instanceof Number)) throw new JSONException("Invalid Relay chunk index");
        Number number = (Number) value;
        long index = number.longValue();
        if (index < 0 || index > maximum || number.doubleValue() != index) {
            throw new JSONException("Invalid Relay chunk index");
        }
        return index;
    }
}
