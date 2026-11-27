package com.allensmartfaust.faustapi;

final class ShcuiTipPolicy {
    static boolean isCue(String type) {
        return "trigCue".equals(type) || "nextCue".equals(type)
                || "prevCue".equals(type) || "initCue".equals(type);
    }
    static boolean ownsText(String text) {
        return text.isEmpty() || text.equals("Tips:") || text.startsWith("Counter_")
                || text.startsWith("Current Cue:") || text.startsWith("Next Cue:");
    }
    static boolean showCue(boolean cueOn, boolean anyCuePage, boolean activeCuePage) {
        return cueOn && (!anyCuePage || activeCuePage);
    }
}
