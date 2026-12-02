package com.allensmartfaust.faustapi;

/** Frames MIDI 1.0 channel voice and real-time events from a byte stream. */
final class MidiStream {
    interface Listener {
        void receive(int status, int first, int second, long nanos);
    }

    private final Listener listener;
    private int status;
    private int first = -1;

    MidiStream(Listener listener) {
        this.listener = listener;
    }

    static int messageSize(int status) {
        if (status >= 0xf0) return 1;
        int type = status & 0xf0;
        return (type == 0xc0 || type == 0xd0) ? 2 : 3;
    }

    void reset() {
        status = 0;
        first = -1;
    }

    void accept(byte[] bytes, long nanos) {
        for (byte raw : bytes) {
            int value = raw & 0xff;
            if (value >= 0xf8) {
                listener.receive(value, 0, 0, nanos);
            } else if (value >= 0x80) {
                status = value < 0xf0 ? value : 0;
                first = -1;
            } else if (status != 0) {
                if (messageSize(status) == 2) {
                    listener.receive(status, value, 0, nanos);
                } else if (first < 0) {
                    first = value;
                } else {
                    listener.receive(status, first, value, nanos);
                    first = -1;
                }
            }
        }
    }
}
