package com.allensmartfaust.faustapi;

import java.util.ArrayList;
import java.util.Arrays;
import java.util.List;

public final class MidiStreamRunner {
    private static byte[] bytes(int... values) {
        byte[] bytes = new byte[values.length];
        for (int i = 0; i < values.length; i++) bytes[i] = (byte) values[i];
        return bytes;
    }

    public static void main(String[] args) {
        List<String> received = new ArrayList<>();
        MidiStream stream = new MidiStream((status, first, second, nanos) ->
                received.add(String.format("%02x:%d:%d:%d", status, first, second, nanos)));
        stream.accept(bytes(0x92, 64), 10);
        stream.accept(bytes(0xf8, 100, 64, 0, 0xc2, 7, 8), 20);
        stream.accept(bytes(0xb2, 7, 97, 0xe2, 5, 64), 30);
        stream.accept(bytes(0xf0, 1, 2, 0xf8, 0xf7, 15, 16, 0x82, 64), 40);
        stream.reset();
        stream.accept(bytes(66, 0x82, 64, 5), 50);
        List<String> expected = Arrays.asList(
                "f8:0:0:20", "92:64:100:20", "92:64:0:20", "c2:7:0:20", "c2:8:0:20",
                "b2:7:97:30", "e2:5:64:30", "f8:0:0:40", "82:64:5:50");
        if (!expected.equals(received)) throw new AssertionError(received);
        System.out.println("PASS: MIDI framing, running status, real-time interleaving and reset");
    }
}
