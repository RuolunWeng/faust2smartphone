package com.allensmartfaust.faustapi;

import java.io.BufferedReader;
import java.io.InputStreamReader;
import java.util.concurrent.CountDownLatch;
import java.util.concurrent.TimeUnit;
import java.util.concurrent.atomic.AtomicBoolean;
import org.json.JSONArray;
import org.json.JSONObject;

public class RemotePairingPinTest {
    private static void require(boolean result, String description) {
        if (!result) throw new AssertionError(description);
    }

    private static boolean joins(String link, boolean exercise) throws Exception {
        CountDownLatch done = new CountDownLatch(1);
        AtomicBoolean welcome = new AtomicBoolean();
        CountDownLatch rise = new CountDownLatch(1);
        CountDownLatch fall = new CountDownLatch(1);
        RemoteOnlyRelay relay = new RemoteOnlyRelay(new RemoteOnlyRelay.Listener() {
            private int meterIndex = -1;
            @Override public void message(JSONObject frame) throws Exception {
                String type = frame.getString("type");
                if ("welcome".equals(type)) {
                    JSONArray outputs = frame.getJSONArray("outputs");
                    for (int i = 0; i < outputs.length(); i++) {
                        if (outputs.getString(i).endsWith("/Level")) meterIndex = i;
                    }
                    welcome.set(true);
                    done.countDown();
                } else if ("out".equals(type) && meterIndex >= 0) {
                    JSONArray readings = frame.getJSONArray("values");
                    JSONArray indices = frame.optJSONArray("i");
                    for (int i = 0; i < readings.length(); i++) {
                        if ((indices == null ? i : indices.getInt(i)) != meterIndex) continue;
                        double reading = readings.getDouble(i);
                        if (reading > 0.01) rise.countDown();
                        if (reading == 0 && rise.getCount() == 0) fall.countDown();
                    }
                }
            }
            @Override public void disconnected() { done.countDown(); }
        });
        try {
            relay.connect(link);
            require(done.await(12, TimeUnit.SECONDS), "Relay callback timed out");
            if (exercise && welcome.get()) {
                relay.set("/RemoteLAN/Touch", 1);
                require(rise.await(5, TimeUnit.SECONDS), "Level rises");
                relay.set("/RemoteLAN/Touch", 0);
                require(fall.await(5, TimeUnit.SECONDS), "Level returns to zero");
                System.out.println("PASS Java Level rise and release");
            }
            return welcome.get();
        } finally {
            relay.close();
        }
    }

    public static void main(String[] args) throws Exception {
        String link = new BufferedReader(new InputStreamReader(System.in)).readLine();
        int start = link.indexOf("spki=") + 5;
        String pin = link.substring(start, start + 64);
        require(RemoteOnlyRelay.isPairingLink(link), "valid pin");
        require(!RemoteOnlyRelay.isPairingLink(link + "&spki=" + pin), "duplicate pin");
        require(!RemoteOnlyRelay.isPairingLink(link.replace(pin, "bad")), "malformed pin");
        require(!RemoteOnlyRelay.isPairingLink(link.replace("spki=" + pin, "spki")), "missing pin value");
        require(!RemoteOnlyRelay.isPairingLink(link.replace("https:", "http:")), "plaintext pin");
        require(joins(link, true), "correct pin welcome");
        System.out.println("PASS Java matching pin, welcome and disconnect");

        String wrong = pin.substring(0, 63) + (pin.endsWith("0") ? "1" : "0");
        require(!joins(link.replace(pin, wrong), false), "wrong pin rejected");
        System.out.println("PASS Java rejected wrong pin");
        require(!joins(link.replace("&spki=" + pin, ""), false), "unpinned self-signed certificate rejected");
        System.out.println("PASS Java rejected untrusted certificate without pin");
        System.exit(0);
    }
}
