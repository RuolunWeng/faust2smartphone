package com.DspFaust;

/** Connects the Android MIDI transport to the existing Faust MIDI mappings. */
public final class DspFaustMidi {
    private final DspFaust dsp;

    public DspFaustMidi(DspFaust dsp) {
        this.dsp = dsp;
    }

    public void receive(int status, int first, int second, long timestampNanos) {
        long ptr = DspFaust.getCPtr(dsp);
        if (ptr != 0) receive(ptr, status, first, second, timestampNanos);
    }

    public void setOutputOpen(boolean open) {
        long ptr = DspFaust.getCPtr(dsp);
        if (ptr != 0) setOutputOpen(ptr, open);
    }

    public int takeOutput() {
        long ptr = DspFaust.getCPtr(dsp);
        return ptr == 0 ? 0 : takeOutput(ptr);
    }

    private static native void receive(long ptr, int status, int first, int second, long timestampNanos);
    private static native void setOutputOpen(long ptr, boolean open);
    private static native int takeOutput(long ptr);
}
