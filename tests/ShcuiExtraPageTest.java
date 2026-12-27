package com.allensmartfaust.faustapi;

import java.util.Map;
import org.json.JSONArray;
import org.json.JSONObject;

public final class ShcuiExtraPageTest {
    static JSONObject slider(String path) throws Exception {
        return new JSONObject().put("address", path).put("type", "hslider")
                .put("min", -1).put("max", 1).put("step", 0.1).put("init", 0);
    }

    static String ui(JSONArray items) throws Exception {
        return new JSONObject().put("ui", items).toString();
    }

    static void reject(String json) {
        try {
            ShcuiExtraPage.plan(json);
            throw new AssertionError("Expected rejection");
        } catch (IllegalArgumentException expected) {
            // No partial page.
        }
    }

    public static void main(String[] args) throws Exception {
        JSONArray controls = new JSONArray();
        for (String key : new String[]{"SHCUI", "acc", "remote", "hidden"}) {
            String value = key.equals("SHCUI") ? "Extra hslider 1 2 80 15 0 0 0 255" : "off";
            controls.put(slider("/" + key).put("meta", new JSONArray().put(new JSONObject().put(key, value))));
        }
        controls.put(slider("/Pad_X")).put(slider("/Pad_Y"));
        controls.put(slider("/a/Amount")).put(slider("/b/Amount"));
        String[] tabs = {"Right", "Extra2", "Left", "Extra"};
        java.util.Arrays.sort(tabs, (a, b) -> ShcuiExtraPage.compareTabs(a, b, "Extra2"));
        if (!String.join(",", tabs).equals("Extra,Left,Right,Extra2")) throw new AssertionError();
        if (ShcuiExtraPage.compareTabs("Extra", "Left", null) >= 0 ||
                ShcuiExtraPage.compareTabs("Extra", "Left", "Extra") <= 0) throw new AssertionError();
        String json = ui(controls);
        Map<String, String> layout = ShcuiExtraPage.plan(json);
        if (layout.size() != 2 || !layout.get("/a/Amount").startsWith("Extra2 hslider 6 4 ") ||
                !layout.get("/b/Amount").startsWith("Extra2 hslider 6 28 ") ||
                !layout.equals(ShcuiExtraPage.plan(json))) throw new AssertionError(layout);
        reject(ui(controls.put(slider("/a/Amount"))));
        reject(ui(new JSONArray().put(slider("/Bad").put("step", 0))));
        reject("{");
        JSONArray many = new JSONArray();
        for (int i = 0; i < 5; i++) many.put(slider("/s" + i));
        reject(ui(many));
        System.out.println("PASS extra page mapping, exclusions, collisions and rejection");
    }
}
