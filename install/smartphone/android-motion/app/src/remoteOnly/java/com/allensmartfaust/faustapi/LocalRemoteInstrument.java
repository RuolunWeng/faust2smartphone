package com.allensmartfaust.faustapi;

import android.content.Context;
import android.os.Handler;
import android.os.SystemClock;
import android.util.Log;
import com.DspFaust.DspFaust;
import com.DspFaust.DspFaustMotion;
import org.json.JSONArray;
import org.json.JSONException;
import org.json.JSONObject;
import java.io.*;
import java.util.*;
import java.util.concurrent.ExecutorService;

final class LocalRemoteInstrument {
    interface Listener {
        void started(Map<String, Double> inputs);
        void failed(String message);
    }

    static final String MISMATCH = "Instrument revision or controls differ. Choose Remote Only or republish the matching DSP.";
    private static final String TAG = "SHCLocalRemote";
    private static final String AUDIO_ERROR = "Could not start local audio.";
    private final ExecutorService audioQueue;
    private final Handler main;
    private volatile boolean closed;
    private DspFaust dsp;
    private DspFaustMotion motion;
    private boolean running;
    private float peak;
    private long peakTime;

    LocalRemoteInstrument(ExecutorService audioQueue, Handler main) {
        this.audioQueue = audioQueue;
        this.main = main;
    }

    static String packagedRevision(Context context) {
        try (BufferedReader reader = new BufferedReader(new InputStreamReader(
                context.getAssets().open("shc-instrument-revision.txt"), java.nio.charset.StandardCharsets.US_ASCII))) {
            String value = reader.readLine();
            return value != null && value.matches("sha256:[0-9a-f]{64}") ? value : null;
        } catch (IOException missing) {
            return null;
        }
    }

    static String revision(JSONObject object) throws JSONException {
        JSONArray metadata = object.optJSONArray("meta");
        if (metadata == null) return null;
        String result = null;
        for (int i = 0; i < metadata.length(); i++) {
            JSONObject entry = metadata.getJSONObject(i);
            if (!entry.has("shc_revision")) continue;
            if (result != null) throw new JSONException("Duplicate instrument revision");
            result = entry.getString("shc_revision");
        }
        return result;
    }

    void start(String revision, JSONObject remote, Set<String> inputs, Set<String> outputs, Listener listener) {
        audioQueue.execute(() -> {
            if (closed) return;
            try {
                Map<String, Control> host = controls(remote);
                verifyAddresses(host, inputs, outputs);
                int rate = 44100;
                int frames = 256;
                motion = new DspFaustMotion(rate, frames);
                dsp = new DspFaust(motion, rate, frames);
                JSONObject local = new JSONObject(dsp.getJSONUI());
                if (!revision.equals(revision(new JSONObject(dsp.getJSONMeta())))) {
                    Log.i(TAG, "Embedded DSP revision differs from the export");
                    fail(listener, MISMATCH);
                    return;
                }
                if (local.getInt("inputs") != remote.getInt("inputs") ||
                        local.getInt("outputs") != remote.getInt("outputs") || !sameControls(controls(local), host)) {
                    Log.i(TAG, "Phone and host control descriptions differ");
                    fail(listener, MISMATCH);
                    return;
                }
                if (closed) return;
                running = dsp.start();
                if (!running) {
                    fail(listener, AUDIO_ERROR);
                    return;
                }
                Map<String, Double> values = new HashMap<>();
                for (String path : inputs) values.put(path, (double)dsp.getParamValue(path));
                main.post(() -> { if (!closed) listener.started(values); });
            } catch (JSONException invalid) {
                Log.i(TAG, "Could not interpret the phone or host DSP description: " + invalid.getClass().getSimpleName());
                fail(listener, MISMATCH);
            } catch (RuntimeException | LinkageError unavailable) {
                fail(listener, AUDIO_ERROR);
            }
        });
    }

    private void fail(Listener listener, String message) {
        main.post(() -> { if (!closed) listener.failed(message); });
    }

    void write(String address, float value) {
        audioQueue.execute(() -> { if (!closed && running) dsp.setParamValue(address, value); });
    }

    void readMeter(String address, java.util.function.Consumer<String> update) {
        audioQueue.execute(() -> {
            if (closed || !running) return;
            float reading = dsp.getParamValue(address);
            if (!Float.isFinite(reading)) return;
            long now = SystemClock.elapsedRealtime();
            if (reading >= peak || now - peakTime > 2000) {
                peak = reading;
                peakTime = now;
            }
            String text = String.format(Locale.ROOT, "Phone DSP level %.3f · peak %.3f", reading, peak);
            main.post(() -> { if (!closed) update.accept(text); });
        });
    }

    void close() {
        closed = true;
        audioQueue.execute(() -> {
            if (dsp != null) {
                if (running) dsp.stop();
                dsp.delete();
                dsp = null;
            }
            running = false;
            if (motion != null) {
                motion.delete();
                motion = null;
            }
        });
    }

    static Map<String, Control> controls(JSONObject json) throws JSONException {
        Map<String, Control> result = new HashMap<>();
        collect(json.getJSONArray("ui"), result, "", 0, 0, new int[]{0});
        return result;
    }

    private static void collect(JSONArray nodes, Map<String, Control> controls, String group, int depth, int parent, int[] count)
            throws JSONException {
        if (depth > 32) throw new JSONException("Too many nested groups");
        for (int i = 0; i < nodes.length(); i++) {
            if (++count[0] > 4096) throw new JSONException("Too many controls");
            JSONObject node = nodes.getJSONObject(i);
            JSONArray children = node.optJSONArray("items");
            if (children != null) {
                collect(children, controls, depth == 1 ? node.getString("label") : group, depth + 1, count[0], count);
            } else if (node.has("address")) {
                String address = node.getString("address");
                if (!address.startsWith("/") || controls.put(address, new Control(node, group, parent)) != null)
                    throw new JSONException("Invalid control address");
            }
        }
    }

    static void verifyAddresses(Map<String, Control> controls, Set<String> inputs, Set<String> outputs)
            throws JSONException {
        for (String path : inputs) {
            Control control = controls.get(path);
            if (control == null || control.meter() || "soundfile".equals(control.type))
                throw new JSONException("Invalid input address");
        }
        for (String path : outputs) {
            Control control = controls.get(path);
            if (control == null || !control.meter()) throw new JSONException("Invalid meter address");
        }
    }

    static boolean sameControls(Map<String, Control> local, Map<String, Control> remote) {
        if (!local.keySet().equals(remote.keySet())) return false;
        for (Map.Entry<String, Control> entry : local.entrySet()) {
            String address = entry.getKey();
            Control expected = entry.getValue(), actual = remote.get(address);
            boolean legacy = "checkbox".equals(expected.type) && "button".equals(actual.type)
                    && Objects.equals(expected.padLayout, actual.padLayout)
                    && padAxes(local, address, true) != null && padAxes(remote, address, false) != null;
            if ((!expected.type.equals(actual.type) && !legacy) || !expected.matchesRangeAndGroup(actual)) return false;
        }
        return true;
    }

    static final class PadAxes {
        final String xPath, yPath;
        final Control x, y;

        PadAxes(String address, Control x, Control y) {
            xPath = address + "_X";
            yPath = address + "_Y";
            this.x = x;
            this.y = y;
        }
    }

    static PadAxes padAxes(Map<String, Control> controls, String address, boolean allowCheckbox) {
        Control gate = controls.get(address);
        if (gate == null || !gate.remoteEnabled || gate.padLayout == null ||
                (!"button".equals(gate.type) && !(allowCheckbox && "checkbox".equals(gate.type)))) return null;
        Control x = controls.get(address + "_X"), y = controls.get(address + "_Y");
        return x != null && y != null && x.isPadAxis(gate.parent) && y.isPadAxis(gate.parent)
                ? new PadAxes(address, x, y) : null;
    }

    static final class Control {
        final String type, group, padLayout;
        final int parent;
        final boolean remoteEnabled, motionMapped;
        final int accelerationAxis;
        final double min, max, step;

        Control(JSONObject node, String group, int parent) throws JSONException {
            type = node.getString("type");
            this.group = group;
            this.parent = parent;
            min = node.optDouble("min");
            max = node.optDouble("max");
            step = node.optDouble("step");
            boolean enabled = true;
            String layout = null;
            String acc = null;
            boolean motion = false;
            JSONArray metadata = node.optJSONArray("meta");
            if (metadata != null) {
                for (int i = 0; i < metadata.length(); i++) {
                    JSONObject entry = metadata.getJSONObject(i);
                    if (entry.optString("remote").trim().equalsIgnoreCase("off")) enabled = false;
                    if (layout == null && entry.has("SHCUI")) layout = entry.optString("SHCUI");
                    if (acc == null && entry.has("acc")) acc = entry.optString("acc");
                    if (entry.has("acc") || entry.has("gyr") || entry.has("motion")) motion = true;
                }
            }
            remoteEnabled = enabled;
            padLayout = padLayout(layout);
            accelerationAxis = accelerationAxis(acc, type);
            motionMapped = motion;
        }

        private static int accelerationAxis(String metadata, String type) {
            if (metadata == null || !Arrays.asList("hslider", "vslider", "nentry").contains(type)) return -1;
            String[] fields = metadata.trim().split("\\s+");
            if (fields.length != 5 || !fields[0].matches("[0-2]")) return -1;
            return fields[0].charAt(0) - '0';
        }

        private static String padLayout(String layout) {
            if (layout == null) return null;
            String[] fields = layout.trim().split("\\s+");
            if (fields.length != 10 || !"pad".equals(fields[1])) return null;
            int[] numbers = new int[8];
            try {
                for (int i = 0; i < numbers.length; i++) numbers[i] = Integer.parseInt(fields[i + 2]);
            } catch (NumberFormatException invalid) { return null; }
            if (numbers[0] < 0 || numbers[1] < 0 || numbers[2] <= 0 || numbers[3] <= 0 ||
                    (long)numbers[0] + numbers[2] > 100 || (long)numbers[1] + numbers[3] > 100) return null;
            for (int i = 4; i < numbers.length; i++) if (numbers[i] < 0 || numbers[i] > 255) return null;
            return String.join(" ", fields);
        }

        boolean isPadAxis(int gateParent) {
            return parent == gateParent && remoteEnabled && max > min && Double.isFinite(max - min) &&
                    ("hslider".equals(type) || "vslider".equals(type) || "nentry".equals(type));
        }

        boolean meter() { return type.equals("hbargraph") || type.equals("vbargraph"); }

        boolean matchesRangeAndGroup(Control other) {
            return group.equals(other.group) && remoteEnabled == other.remoteEnabled &&
                    accelerationAxis == other.accelerationAxis && motionMapped == other.motionMapped &&
                    equal(min, other.min) && equal(max, other.max) && equal(step, other.step);
        }

        private static boolean equal(double a, double b) {
            return (Double.isNaN(a) && Double.isNaN(b)) || Math.abs(a - b) <= 0.000001;
        }
    }
}
