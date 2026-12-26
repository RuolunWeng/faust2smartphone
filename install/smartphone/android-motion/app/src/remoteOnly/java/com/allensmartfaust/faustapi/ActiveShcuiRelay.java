package com.allensmartfaust.faustapi;

import android.app.Activity;
import android.app.AlertDialog;
import android.content.Intent;
import android.os.Handler;
import android.os.Looper;
import android.os.SystemClock;
import android.text.InputType;
import android.widget.CheckBox;
import android.widget.EditText;
import android.widget.LinearLayout;
import android.widget.Toast;
import com.DspFaust.DspFaust;
import java.util.HashMap;
import java.util.HashSet;
import java.util.Map;
import java.util.Set;
import org.json.JSONArray;
import org.json.JSONException;
import org.json.JSONObject;

/** Binds a verified Relay session to the existing Android instrument. */
public final class ActiveShcuiRelay implements ActiveShcuiRemote {
    private static final int SCAN = 1854;
    private final MainActivity activity;
    private final Handler main = new Handler(Looper.getMainLooper());
    private final String revision;
    private Session active;
    private boolean scanMotion;
    private boolean scanRemoteOnly;
    private String scannedLink;

    public ActiveShcuiRelay(MainActivity activity) {
        this.activity = activity;
        revision = LocalRemoteInstrument.packagedRevision(activity);
    }

    @Override public void settings() {
        if (active != null) {
            new AlertDialog.Builder(activity).setTitle("Remote")
                    .setMessage(active.status)
                    .setPositiveButton("Disconnect Remote", (d, i) -> close())
                    .setNegativeButton(android.R.string.cancel, null).show();
            return;
        }
        String[] choices = revision == null ? new String[]{"Remote Only"}
                : new String[]{"Remote Only", "Local + Remote", "Remote Only · Other instrument"};
        new AlertDialog.Builder(activity).setTitle("Remote")
                .setItems(choices, (d, i) -> {
                    if (revision == null || i == 2) activity.startActivity(new Intent(activity, RemoteOnlyActivity.class));
                    else pairing(i == 0);
                }).setNegativeButton(android.R.string.cancel, null).show();
    }

    private void pairing(boolean remoteOnly) {
        LinearLayout layout = new LinearLayout(activity);
        layout.setOrientation(LinearLayout.VERTICAL);
        EditText link = new EditText(activity);
        link.setHint("HTTPS pairing link");
        link.setSingleLine(true);
        link.setSaveEnabled(false);
        link.setInputType(InputType.TYPE_CLASS_TEXT | InputType.TYPE_TEXT_VARIATION_PASSWORD);
        CheckBox share = new CheckBox(activity);
        share.setText("Share accelerometer");
        layout.addView(link);
        layout.addView(share);
        new AlertDialog.Builder(activity).setTitle(remoteOnly ? "Remote Only" : "Local + Remote").setView(layout)
                .setPositiveButton("Connect", (d, i) -> connect(link.getText().toString(), share.isChecked(), remoteOnly))
                .setNeutralButton("Scan QR", (d, i) -> {
                    scanMotion = share.isChecked();
                    scanRemoteOnly = remoteOnly;
                    activity.startActivityForResult(new Intent(activity, PairingScanActivity.class), SCAN);
                })
                .setNegativeButton(android.R.string.cancel, null).show();
    }

    @Override public void activityResult(int request, int result, Intent data) {
        if (request == SCAN && result == Activity.RESULT_OK && data != null) {
            scannedLink = data.getStringExtra(PairingScanActivity.EXTRA_PAIRING_LINK);
        }
    }

    @Override public void resume() {
        if (scannedLink == null) return;
        String link = scannedLink;
        scannedLink = null;
        connect(link, scanMotion, scanRemoteOnly);
    }

    private void connect(String link, boolean motion, boolean remoteOnly) {
        DspFaust dsp = MainActivity.dspFaust;
        if (dsp == null || !dsp.isRunning() || revision == null) return;
        close();
        Session next = new Session(dsp, motion, remoteOnly);
        active = next;
        try {
            if (remoteOnly && !motion) next.retryLink = link;
            next.relay.connect(link, next.retryLink != null);
            main.postDelayed(next.timeout, 15_000);
            main.postDelayed(next.heartbeat, 1_000);
            report("Connecting…");
        } catch (IllegalArgumentException invalid) {
            next.fail("Invalid HTTPS pairing link");
        }
    }

    @Override public void close() {
        Session old = active;
        active = null;
        if (old == null) return;
        main.removeCallbacks(old.retry);
        old.retryLink = null;
        main.removeCallbacks(old.heartbeat);
        main.removeCallbacks(old.timeout);
        old.relay.close();
        if (old.remoteOnlyReady) activity.resumeLocalAfterRemote();
        activity.showRemoteStatus("Remote disconnected");
    }

    @Override public void write(String path, float value) {
        Session session = active;
        if (session != null && session.current() && session.writable.contains(path) &&
                session.allowed(session.controls.get(path))) {
            if (session.remoteOnlyReady || session.values.containsKey(path)) session.values.put(path, value);
            LocalRemoteInstrument.Control control = session.controls.get(path);
            boolean gate = "button".equals(control.type) ||
                    ("checkbox".equals(control.type) && control.padLayout != null);
            session.quiet.change(path, gate, value, SystemClock.elapsedRealtime());
            session.relay.set(path, value);
        }
    }

    @Override public boolean remoteOnly() {
        return active != null && active.remoteOnlyReady;
    }

    @Override public Float value(String path) {
        return active == null ? null : active.values.get(path);
    }

    @Override public Float meter(String path) {
        return active == null ? null : active.meters.get(path);
    }

    @Override public void acceleration(float x, float y, float z) {
        Session session = active;
        long now = SystemClock.elapsedRealtime();
        if (session == null || session.axes == 0 || !session.current() || now - session.lastMotion < 34) return;
        session.lastMotion = now;
        int axes = session.axes;
        session.relay.acceleration((axes & 1) == 0 ? 0 : x, (axes & 2) == 0 ? 0 : y, (axes & 4) == 0 ? 0 : z);
    }

    private void report(String message) {
        activity.showRemoteStatus(message);
        Toast.makeText(activity, message, Toast.LENGTH_SHORT).show();
    }

    private static Set<String> addresses(JSONArray array) throws JSONException {
        Set<String> result = new HashSet<>();
        for (int i = 0; i < array.length(); i++) {
            if (!result.add(array.getString(i))) throw new JSONException("Duplicate address");
        }
        return result;
    }

    private final class Session implements RemoteOnlyRelay.Listener {
        final RemoteOnlyRelay relay = new RemoteOnlyRelay(this);
        final DspFaust dsp;
        final boolean share, remoteOnly;
        boolean remoteOnlyReady;
        final Map<String, Float> values = new HashMap<>();
        final Set<String> writable = new HashSet<>();
        final Map<String, Float> meters = new HashMap<>();
        Map<String, LocalRemoteInstrument.Control> controls = new HashMap<>();
        JSONArray inputs, outputs;
        String group = "";
        String status = "Connecting";
        String retryLink, hostSession, expectedSession;
        final RemoteOnlyRelay.IdleWindow quiet = new RemoteOnlyRelay.IdleWindow();
        boolean stopped;
        final Runnable retry = this::retryOnce;

        private void retryOnce() {
            if (!current() || retryLink == null) return;
            if (!activity.hasWindowFocus()) { fail("Remote disconnected"); return; }
            String link = retryLink;
            retryLink = null;
            relay.retrying();
            relay.connect(link); // New socket and ID. No further retry capability.
            main.postDelayed(timeout, 15_000);
            main.postDelayed(heartbeat, 1_000);
        }

        private void connectionEnded() {
            if (!current()) return;
            if (!relay.idleInvitation() || !remoteOnlyReady || retryLink == null || share || !remoteOnly ||
                    hostSession == null || hostSession.isEmpty() || !activity.hasWindowFocus() ||
                    !quiet.eligible(SystemClock.elapsedRealtime())) {
                fail("Remote disconnected");
                return;
            }
            main.removeCallbacks(heartbeat);
            main.removeCallbacks(timeout);
            Session next = new Session(dsp, false, true);
            next.remoteOnlyReady = true; // Keep local DSP stopped throughout the gap.
            next.expectedSession = hostSession;
            next.retryLink = retryLink;
            retryLink = null;
            active = next;
            next.status = "Reconnecting… (1/1)";
            report(next.status);
            main.postDelayed(next.retry, 1_500);
        }
        int axes;
        long lastMotion;
        final Runnable timeout = () -> { relay.timedOut(); fail("Remote connection timed out"); };
        final Runnable heartbeat = new Runnable() {
            @Override public void run() {
                if (!current()) return;
                relay.ping();
                main.postDelayed(this, 1_000);
            }
        };

        Session(DspFaust dsp, boolean share, boolean remoteOnly) {
            this.dsp = dsp;
            this.share = share;
            this.remoteOnly = remoteOnly;
        }

        boolean current() { return !stopped && active == this && MainActivity.dspFaust == dsp && (remoteOnlyReady || dsp.isRunning()); }

        boolean allowed(LocalRemoteInstrument.Control c) {
            return c != null && c.remoteEnabled && !c.motionMapped && (group.isEmpty() || group.equals(c.group));
        }

        @Override public void message(JSONObject frame) {
            main.post(() -> {
                if (!current()) return;
                try {
                    switch (frame.getString("type")) {
                        case "welcome": welcome(frame); break;
                        case "sync":
                            if (inputs != null) receive(inputs.getString(frame.getInt("i")), frame.getDouble("value"));
                            break;
                        case "out":
                            if (outputs != null) updateMeters(frame.getJSONArray("values"), frame.optJSONArray("i"));
                            break;
                    }
                } catch (JSONException invalid) {
                    fail("Remote instrument revision or controls differ");
                }
            });
        }

        private void welcome(JSONObject frame) throws JSONException {
            if (inputs != null) throw new JSONException("Repeated welcome");
            hostSession = frame.isNull("session") ? "" : frame.getString("session");
            if (expectedSession != null && !expectedSession.equals(hostSession))
                throw new JSONException("Room changed");
            JSONObject host = new JSONObject(frame.getString("json"));
            JSONObject local = new JSONObject(dsp.getJSONUI());
            if (!revision.equals(LocalRemoteInstrument.revision(host)) ||
                    !revision.equals(LocalRemoteInstrument.revision(new JSONObject(dsp.getJSONMeta()))) ||
                    local.getInt("inputs") != host.getInt("inputs") || local.getInt("outputs") != host.getInt("outputs")) {
                throw new JSONException("Different instrument");
            }
            controls = LocalRemoteInstrument.controls(host);
            if (!LocalRemoteInstrument.sameControls(LocalRemoteInstrument.controls(local), controls)) {
                throw new JSONException("Different controls");
            }
            inputs = frame.getJSONArray("inputs");
            outputs = frame.getJSONArray("outputs");
            writable.addAll(addresses(inputs));
            LocalRemoteInstrument.verifyAddresses(controls, writable, addresses(outputs));
            group = frame.isNull("group") ? "" : frame.getString("group");
            JSONArray values = frame.getJSONArray("values");
            if (values.length() != inputs.length()) throw new JSONException("Bad snapshot");
            updateMeters(frame.getJSONArray("outputValues"), null);
            double[] initial = new double[inputs.length()];
            for (int i = 0; i < initial.length; i++) initial[i] = values.getDouble(i);
            for (int i = 0; i < inputs.length(); i++) {
                String path = inputs.getString(i);
                receive(path, initial[i]);
                LocalRemoteInstrument.Control control = controls.get(path);
                if (share && "assigned".equals(frame.optString("sensors")) && !group.isEmpty() &&
                        group.equals(control.group) && control.remoteEnabled && control.accelerationAxis >= 0) {
                    axes |= 1 << control.accelerationAxis;
                }
            }
            if (remoteOnly) {
                writable.clear();
                activity.prepareRemoteOnly();
                writable.addAll(addresses(inputs));
                remoteOnlyReady = true;
                activity.remoteOnlyReady();
            }
            if (!group.isEmpty() && activity.touchUItabView != null) activity.touchUItabView.selectTabNamed(group);
            main.removeCallbacks(timeout);
            status = (remoteOnly ? "Remote Only connected" : "Local + Remote connected")
                    + (group.isEmpty() ? "" : " · " + group);
            quiet.ready(SystemClock.elapsedRealtime());
            report(status);
        }

        private void updateMeters(JSONArray values, JSONArray indices) throws JSONException {
            if (values.length() != (indices == null ? outputs.length() : indices.length())) {
                throw new JSONException("Bad meters");
            }
            for (int i = 0; i < values.length(); i++) {
                float value = (float) values.getDouble(i);
                if (Float.isFinite(value)) meters.put(outputs.getString(indices == null ? i : indices.getInt(i)), value);
            }
        }

        private void receive(String path, double value) {
            LocalRemoteInstrument.Control c = controls.get(path);
            if (c == null || !Float.isFinite((float)value)) return;
            if (Double.isFinite(c.min) && Double.isFinite(c.max)) value = Math.max(c.min, Math.min(c.max, value));
            if (remoteOnly) {
                values.put(path, (float) value);
                return;
            }
            if (!group.isEmpty() && !group.equals(c.group) && c.remoteEnabled) values.put(path, (float) value);
            LocalRemoteInstrument.Control pad = path.endsWith("_X") || path.endsWith("_Y")
                    ? controls.get(path.substring(0, path.length() - 2)) : c;
            if (pad != null && pad.padLayout != null) {
                if (c.remoteEnabled && pad.remoteEnabled) values.put(path, (float) value);
                return;
            }
            if (!allowed(c) || "button".equals(c.type)) return;
            dsp.setParamValue(path, (float) value);
        }

        @Override public void diagnostic(String row) {
            if (BuildConfig.DEBUG) android.util.Log.i("RemotePhase", row);
        }

        @Override public void disconnected() {
            main.post(this::connectionEnded);
        }

        void fail(String message) {
            if (active != this || stopped) return;
            if (remoteOnlyReady) {
                // Stay silent until the user explicitly leaves Remote Only.
                stopped = true;
                main.removeCallbacks(retry);
                main.removeCallbacks(heartbeat);
                main.removeCallbacks(timeout);
                retryLink = null;
                relay.close();
                writable.clear();
                meters.clear();
                values.clear();
                status = message + " · Remote muted";
                report(status);
                return;
            }
            close();
            report(message);
        }
    }
}
