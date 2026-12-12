package com.DspFaust;

/** Reports input channels without opening the audio device. */
public final class DspAudioInput {
    static { System.loadLibrary("dsp_faust"); }

    private DspAudioInput() {}

    public static native int channelCount();
}
