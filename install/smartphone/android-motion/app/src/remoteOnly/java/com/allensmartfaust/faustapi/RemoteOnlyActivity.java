package com.allensmartfaust.faustapi;

import android.app.Activity;
import android.app.AlertDialog;
import android.content.Intent;
import android.graphics.Color;
import android.hardware.Sensor;
import android.hardware.SensorEvent;
import android.hardware.SensorEventListener;
import android.hardware.SensorManager;
import android.os.Bundle;
import android.os.Handler;
import android.os.Looper;
import android.text.InputType;
import android.view.MotionEvent;
import android.view.View;
import android.view.inputmethod.InputMethodManager;
import android.widget.*;
import org.json.*;
import java.util.*;
import java.util.concurrent.ExecutorService;
import java.util.concurrent.Executors;

public final class RemoteOnlyActivity extends Activity {
    static final String LOCAL_AUDIO = "localAudio";
    private final Handler main = new Handler(Looper.getMainLooper());
    private final ExecutorService audioQueue = Executors.newSingleThreadExecutor();
    private final Map<String, Widget> widgets = new HashMap<>();
    private final Map<String, Double> values = new HashMap<>();
    private final Map<String, Double> pendingParameters = new HashMap<>();
    private final Map<String, Widget> padsByPath = new HashMap<>();
    private FrameLayout controls;
    private TextView status;
    private TextView localMeter;
    private AlertDialog numberEditor;
    private EditText link;
    private CheckBox shareAcceleration;
    private SensorManager sensors;
    private final Set<String> accelerationPaths = new HashSet<>();
    private int accelerationAxes;
    private long lastAcceleration;
    private boolean sharingMotion;
    private final SensorEventListener accelerometer = new SensorEventListener() {
        @Override public void onSensorChanged(SensorEvent event) {
            if (relay == null || accelerationAxes == 0 || event.timestamp - lastAcceleration < 34_000_000L)
                return;
            lastAcceleration = event.timestamp;
            relay.acceleration((accelerationAxes & 1) == 0 ? 0 : event.values[0],
                    (accelerationAxes & 2) == 0 ? 0 : event.values[1],
                    (accelerationAxes & 4) == 0 ? 0 : event.values[2]);
        }

        @Override public void onAccuracyChanged(Sensor sensor, int accuracy) {}
    };
    private RemoteOnlyRelay relay;
    private JSONArray inputs;
    private JSONArray outputs;
    private String page;
    private boolean sessionReady;
    private boolean resumed;
    private String localRevision;
    private LocalRemoteInstrument instrument;
    private String localMeterAddress;
    private final Runnable meterTick = new Runnable() {
        @Override public void run() {
            LocalRemoteInstrument active = instrument;
            if (active == null || localMeterAddress == null) return;
            active.readMeter(localMeterAddress, reading -> {
                if (instrument != active) return;
                if (!reading.contentEquals(localMeter.getText())) localMeter.setText(reading);
                main.postDelayed(this, 100);
            });
        }
    };
    private final Runnable handshakeDeadline = () -> {
        disconnect();
        status.setText("Connection timed out. Check the host and Wi-Fi.");
    };
    private final Runnable heartbeat = new Runnable() {
        public void run() {
            if (relay != null) {
                relay.ping();
                main.postDelayed(this, 1000);
            }
        }
    };

    @Override public void onCreate(Bundle saved) {
        super.onCreate(saved);
        LinearLayout layout = new LinearLayout(this);
        layout.setOrientation(LinearLayout.VERTICAL);
        layout.setPadding(24, 24, 24, 24);
        status = new TextView(this);
        if (getIntent().getBooleanExtra(LOCAL_AUDIO, false)) {
            localRevision = LocalRemoteInstrument.packagedRevision(this);
        }
        localMeter = new TextView(this);
        localMeter.setVisibility(View.GONE);
        link = new EditText(this);
        link.setSingleLine(true);
        link.setSaveEnabled(false);
        link.setHint("HTTPS pairing link");
        link.setInputType(InputType.TYPE_CLASS_TEXT | InputType.TYPE_TEXT_VARIATION_PASSWORD);
        sensors = (SensorManager) getSystemService(SENSOR_SERVICE);
        shareAcceleration = new CheckBox(this);
        shareAcceleration.setText("Share accelerometer");
        controls = new FrameLayout(this) {
            @Override protected void onSizeChanged(int width, int height, int oldWidth, int oldHeight) {
                super.onSizeChanged(width, height, oldWidth, oldHeight);
                for (Widget widget : widgets.values()) place(widget, width, height);
            }
        };
        layout.addView(status);
        layout.addView(link);
        layout.addView(shareAcceleration);
        layout.addView(button("Connect", () -> {
            String text = link.getText().toString();
            link.setText("");
            link.clearFocus();
            ((InputMethodManager) getSystemService(INPUT_METHOD_SERVICE))
                    .hideSoftInputFromWindow(link.getWindowToken(), 0);
            connect(text);
        }));
        layout.addView(button("Scan QR", this::scan));
        layout.addView(button("Disconnect", this::disconnect));
        layout.addView(localMeter);
        int height = Math.round(290 * getResources().getDisplayMetrics().density);
        layout.addView(controls, new LinearLayout.LayoutParams(-1, height));
        ScrollView scroll = new ScrollView(this);
        scroll.addView(layout);
        setContentView(scroll);
        disconnect();
    }

    private Button button(String title, Runnable action) {
        Button view = new Button(this);
        view.setText(title);
        view.setOnClickListener(ignored -> action.run());
        return view;
    }

    private void connect(String text) {
        disconnect();
        final RemoteOnlyRelay[] scope = new RemoteOnlyRelay[1];
        RemoteOnlyRelay client = new RemoteOnlyRelay(new RemoteOnlyRelay.Listener() {
            public void message(JSONObject frame) {
                main.post(() -> {
                    if (relay != scope[0]) return;
                    try { apply(frame); }
                    catch (JSONException failure) {
                        disconnect();
                        status.setText("Incompatible Relay description.");
                    }
                });
            }
            public void disconnected() {
                main.post(() -> {
                    if (relay != scope[0]) return;
                    disconnect();
                    status.setText("Disconnected. Check the host and TLS trust.");
                });
            }
        });
        relay = client;
        shareAcceleration.setEnabled(false);
        scope[0] = client;
        try {
            client.connect(text);
            status.setText("Connecting");
            main.postDelayed(heartbeat, 1000);
            main.postDelayed(handshakeDeadline, 12_000);
        } catch (Exception failure) {
            disconnect();
            status.setText("Invalid HTTPS pairing link");
        }
    }

    private void apply(JSONObject frame) throws JSONException {
        switch (frame.getString("type")) {
            case "welcome":
                inputs = frame.getJSONArray("inputs");
                outputs = frame.getJSONArray("outputs");
                if (instrument != null || sessionReady) throw new JSONException("Duplicate welcome");
                String group = frame.isNull("group") ? "" : frame.getString("group");
                JSONArray snapshot = frame.getJSONArray("values");
                JSONArray meters = frame.getJSONArray("outputValues");
                if (inputs.length() != snapshot.length() || outputs.length() != meters.length())
                    throw new JSONException("Bad snapshot");
                Set<String> writable = addresses(inputs);
                Set<String> readable = addresses(outputs);
                if (!Collections.disjoint(writable, readable)) throw new JSONException("Overlapping addresses");
                JSONObject description = new JSONObject(frame.getString("json"));
                boolean assignedMotion = "assigned".equals(frame.optString("sensors"));
                if (localRevision == null) {
                    Map<String, Double> values = new HashMap<>();
                    for (int i = 0; i < inputs.length(); i++) values.put(inputs.getString(i), snapshot.getDouble(i));
                    showSession(description, group, writable, readable, values, meters, assignedMotion);
                } else {
                    startLocal(description, group, writable, readable, snapshot, meters, assignedMotion);
                }
                break;
            case "sync":
                if (inputs != null)
                    receiveParameter(inputs.getString(frame.getInt("i")), frame.getDouble("value"));
                break;
            case "out":
                updateMeters(frame.getJSONArray("values"), frame.optJSONArray("i"));
                break;
            default:
                break;
        }
    }

    private void startLocal(JSONObject description, String group, Set<String> writable,
                            Set<String> readable, JSONArray snapshot, JSONArray meters,
                            boolean assignedMotion) throws JSONException {
        if (!localRevision.equals(LocalRemoteInstrument.revision(description))) {
            failSession(LocalRemoteInstrument.MISMATCH);
            return;
        }
        if (description.getInt("inputs") != 0) {
            failSession("Local + Remote currently supports instruments without audio inputs.");
            return;
        }
        LocalRemoteInstrument pending = new LocalRemoteInstrument(audioQueue, main);
        instrument = pending;
        pending.start(localRevision, description, writable, readable, new LocalRemoteInstrument.Listener() {
            @Override public void started(Map<String, Double> values) {
                if (instrument != pending) return;
                try {
                    showSession(description, group, writable, readable, values, meters, assignedMotion);
                    for (int i = 0; i < inputs.length(); i++)
                        receiveParameter(inputs.getString(i), snapshot.getDouble(i));
                    pendingParameters.forEach(RemoteOnlyActivity.this::receiveParameter);
                    pendingParameters.clear();
                    for (Map.Entry<String, Widget> entry : widgets.entrySet()) {
                        if (entry.getValue().type.endsWith("bargraph")) {
                            localMeterAddress = entry.getKey();
                            localMeter.setVisibility(View.VISIBLE);
                            main.post(meterTick);
                            break;
                        }
                    }
                } catch (JSONException failure) {
                    failSession("Incompatible Relay description.");
                }
            }

            @Override public void failed(String message) {
                if (instrument == pending) failSession(message);
            }
        });
    }

    private void showSession(JSONObject description, String group, Set<String> writable, Set<String> readable,
                             Map<String, Double> snapshot, JSONArray meters, boolean assignedMotion) throws JSONException {
        Map<String, LocalRemoteInstrument.Control> controls = LocalRemoteInstrument.controls(description);
        if (assignedMotion && !group.isEmpty()) {
            for (String path : writable) {
                LocalRemoteInstrument.Control control = controls.get(path);
                if (control == null || !control.remoteEnabled || !group.equals(control.group) ||
                        control.accelerationAxis < 0) continue;
                accelerationPaths.add(path);
                accelerationAxes |= 1 << control.accelerationAxis;
            }
        }
        collect(description.getJSONArray("ui"), group, "", 0, new int[]{0}, writable, readable, controls);
        for (Map.Entry<String, Double> value : snapshot.entrySet()) show(value.getKey(), value.getValue());
        updateMeters(meters, null);
        sessionReady = true;
        // The standalone controller has its own window. Never keep it awake
        // while pairing, after leaving a room or when another app takes focus.
        status.setKeepScreenOn(resumed);
        main.removeCallbacks(handshakeDeadline);
        String mode = localRevision == null ? "Remote Only" : "Local + Remote";
        String message = mode + " · " + (group.isEmpty() ? "connected" : group);
        if (shareAcceleration.isChecked()) {
            if (accelerationAxes == 0) {
                message += " · no assigned accelerometer controls";
            } else {
                Sensor sensor = sensors == null ? null : sensors.getDefaultSensor(Sensor.TYPE_ACCELEROMETER);
                sharingMotion = sensor != null && sensors.registerListener(accelerometer, sensor, 34_000);
                message += sharingMotion ? " · sharing accelerometer" : " · accelerometer unavailable";
            }
        }
        status.setText(message);
    }

    private void failSession(String message) {
        disconnect();
        status.setText(message);
    }

    private void updateMeters(JSONArray readings, JSONArray indices) throws JSONException {
        if (outputs == null) return;
        if (indices != null && indices.length() != readings.length()) throw new JSONException("Bad meters");
        for (int i = 0; i < readings.length(); i++) {
            int index = indices == null ? i : indices.getInt(i);
            show(outputs.getString(index), readings.getDouble(i));
        }
    }

    private Set<String> addresses(JSONArray array) throws JSONException {
        Set<String> result = new HashSet<>();
        for (int i = 0; i < array.length(); i++) {
            if (!result.add(array.getString(i))) throw new JSONException("Duplicate address");
        }
        return result;
    }

    private void collect(JSONArray nodes, String allowed, String group, int depth, int[] count,
                         Set<String> writable, Set<String> readable,
                         Map<String, LocalRemoteInstrument.Control> descriptors) throws JSONException {
        if (depth > 32) throw new JSONException("Excess nesting");
        for (int i = 0; i < nodes.length(); i++) {
            if (++count[0] > 4096) throw new JSONException("Too many controls");
            JSONObject node = nodes.getJSONObject(i);
            JSONArray items = node.optJSONArray("items");
            if (items != null) {
                collect(items, allowed, depth == 1 ? node.optString("label") : group, depth + 1,
                        count, writable, readable, descriptors);
            } else if (allowed.isEmpty() || allowed.equals(group)) {
                Set<String> available = node.optString("type").endsWith("bargraph") ? readable : writable;
                if (available.contains(node.optString("address"))) add(node, descriptors, writable);
            }
        }
    }

    private void add(JSONObject node, Map<String, LocalRemoteInstrument.Control> descriptors, Set<String> writable) {
        JSONArray metadata = node.optJSONArray("meta");
        if (metadata == null || widgets.size() >= 12) return;
        String address = node.optString("address");
        String type = node.optString("type");
        if (!address.startsWith("/") || widgets.containsKey(address)) return;
        for (int i = 0; i < metadata.length(); i++) {
            JSONObject entry = metadata.optJSONObject(i);
            if (entry == null || !entry.has("SHCUI")) continue;
            String[] fields = entry.optString("SHCUI").trim().split("\\s+");
            if (fields.length != 10 || (page != null && !page.equals(fields[0]))) return;
            LocalRemoteInstrument.PadAxes pad = null;
            if ("pad".equals(fields[1])) {
                pad = LocalRemoteInstrument.padAxes(descriptors, address, false);
                if (pad == null || !writable.contains(pad.xPath) || !writable.contains(pad.yPath)) return;
            } else if (!type.equals(fields[1])) return;
            int[] numbers = new int[8];
            try {
                for (int j = 0; j < numbers.length; j++) numbers[j] = Integer.parseInt(fields[j + 2]);
            } catch (NumberFormatException invalid) { return; }
            for (int j = 4; j < numbers.length; j++) if (numbers[j] < 0 || numbers[j] > 255) return;
            int[] rect = ShcuiGeometry.percentRect(numbers[0], numbers[1], numbers[2], numbers[3]);
            if (rect == null) return;
            int color = Color.argb(numbers[7], numbers[4], numbers[5], numbers[6]);
            Widget widget;
            try { widget = new Widget(node, address, rect, color, pad); }
            catch (IllegalArgumentException invalid) { return; }
            page = fields[0];
            widgets.put(address, widget);
            if (pad != null) {
                padsByPath.put(address, widget);
                padsByPath.put(pad.xPath, widget);
                padsByPath.put(pad.yPath, widget);
            }
            place(widget, controls.getWidth(), controls.getHeight());
            controls.addView(widget.view);
            return;
        }
    }

    private void place(Widget widget, int width, int height) {
        int[] rect = widget.rect;
        int left = ShcuiGeometry.pixels(rect[0], width), top = ShcuiGeometry.pixels(rect[1], height);
        int right = ShcuiGeometry.pixels(rect[2], width), bottom = ShcuiGeometry.pixels(rect[3], height);
        FrameLayout.LayoutParams layout = new FrameLayout.LayoutParams(right - left, bottom - top);
        layout.leftMargin = left;
        layout.topMargin = top;
        widget.view.setLayoutParams(layout);
    }

    private void show(String path, double value) {
        Widget widget = widgets.get(path);
        Widget pad = padsByPath.get(path);
        if (!Float.isFinite((float)value) || (widget == null && pad == null)) return;
        values.put(path, value);
        if (pad != null) pad.showPad();
        if (widget == null) return;
        if (widget.slider != null) {
            float fraction = widget.slider.fraction(value);
            if (widget.slider.vertical) widget.view.updateVumeterYButton(fraction);
            else widget.view.updateVumeterXButton(fraction);
            widget.view.setContentDescription(widget.label + " " + (float)value);
        } else if (widget.toggle != null) {
            boolean on = value != 0;
            widget.view.updateButtonSelectedColor(on);
            widget.view.setContentDescription(widget.label + (on ? " On" : " Off"));
        } else if (widget.policy != null) widget.view.displayNumber((float)value);
        else if ("button".equals(widget.type)) {
            widget.view.setAlpha(value == 0 ? 1f : .78f);
            widget.view.setSelected(value != 0);
        }
        else if (widget.type.endsWith("bargraph")) {
            float min = widget.minimum, max = widget.maximum;
            float normalized = max > min ? (float)((value - min) / (max - min)) : 0;
            widget.view.updateStyledMeter((float)value, min, max);
            if ("hbargraph".equals(widget.type)) widget.view.updateVumeterXButton(normalized);
            else widget.view.updateVumeterYButton(normalized);
        }
    }

    private void write(String path, double value) {
        if (relay == null || accelerationPaths.contains(path) || !Float.isFinite((float)value)) return;
        if (instrument != null) instrument.write(path, (float)value);
        relay.set(path, value);
        show(path, value);
    }

    private void receiveParameter(String path, double value) {
        if (!Float.isFinite((float)value)) return;
        if (accelerationPaths.contains(path)) {
            if (instrument != null) instrument.write(path, (float)value);
            show(path, value);
            return;
        }
        if (padsByPath.containsKey(path)) {
            show(path, value);
            return;
        }
        Widget widget = widgets.get(path);
        if (widget == null) {
            if (instrument != null && !sessionReady) pendingParameters.put(path, value);
            return;
        }
        // Shared numeric settings follow the host. Remote gates never trigger phone audio.
        if ((widget.policy != null || widget.slider != null) && instrument != null && !Objects.equals(values.get(path), value))
            instrument.write(path, (float)value);
        show(path, value);
    }

    private void editNumber(Widget widget, String address, double current) {
        if (numberEditor != null) return;
        EditText field = new EditText(this);
        field.setSingleLine(true);
        field.setInputType(InputType.TYPE_CLASS_TEXT | InputType.TYPE_TEXT_FLAG_NO_SUGGESTIONS);
        field.setText(Double.toString(current));
        field.setSelectAllOnFocus(true);
        field.setContentDescription(widget.label);
        AlertDialog editor = new AlertDialog.Builder(this).setTitle(widget.label).setView(field)
                .setNegativeButton(android.R.string.cancel, null)
                .setPositiveButton(android.R.string.ok, null).create();
        numberEditor = editor;
        editor.setOnDismissListener(ignored -> { if (numberEditor == editor) numberEditor = null; });
        editor.show();
        editor.getButton(AlertDialog.BUTTON_POSITIVE).setOnClickListener(ignored -> {
            if (relay == null || widgets.get(address) != widget) {
                editor.dismiss();
                return;
            }
            try {
                write(address, widget.policy.edit(field.getText().toString()));
                editor.dismiss();
            } catch (IllegalArgumentException invalid) {
                field.setError(invalid.getMessage());
            }
        });
    }

    private final class Widget {
        final CustomButton view;
        final String type, label;
        final int[] rect;
        final float minimum, maximum;
        final ShcuiNumberPolicy policy;
        final RemoteSlider slider;
        final RemoteToggle toggle;
        int sliderPointer = -1;
        final LocalRemoteInstrument.PadAxes pad;
        final String gatePath;
        int gatePointer = -1;

        Widget(JSONObject node, String address, int[] rect, int color, LocalRemoteInstrument.PadAxes pad) {
            this.rect = rect;
            this.pad = pad;
            gatePath = address;
            type = pad == null ? node.optString("type") : "pad";
            label = node.optString("label", address);
            minimum = (float)node.optDouble("min", 0);
            maximum = (float)node.optDouble("max", 1);
            if (!Float.isFinite(minimum) || !Float.isFinite(maximum) || maximum < minimum)
                throw new IllegalArgumentException("Invalid range");
            slider = ("hslider".equals(type) || "vslider".equals(type))
                    ? new RemoteSlider("vslider".equals(type), node.optDouble("min"),
                            node.optDouble("max"), node.optDouble("step")) : null;
            toggle = "checkbox".equals(type) ? new RemoteToggle() : null;
            switch (type) {
                case "checkbox": case "hslider": case "vslider":
                    policy = null;
                    break;
                case "nentry":
                    policy = new ShcuiNumberPolicy(minimum, maximum, node.optDouble("step"));
                    break;
                case "button": case "pad": case "hbargraph": case "vbargraph":
                    policy = null;
                    break;
                default: throw new IllegalArgumentException("Unsupported SHCUI control");
            }
            ArrayList<Float> initial = new ArrayList<>();
            initial.add(0f);
            if (pad == null && slider == null) {
                view = CustomButtonFactory.createButtonWithParams(RemoteOnlyActivity.this, type,
                        0, 0, 1, 1, label, address, 0, color, initial);
            } else {
                view = new CustomButton(RemoteOnlyActivity.this);
                view.setCustomButtonType(type);
                view.setNameForButton(label);
                view.setPathForButton(address);
                view.setSelectedColor(color);
                if (pad != null)
                    view.addOnLayoutChangeListener((v, l, t, r, b, oldL, oldT, oldR, oldB) -> showPad());
            }
            view.setContentDescription(label);
            if (type.endsWith("bargraph")) {
                view.setEnabled(false);
                return;
            }
            view.setClickable(true);
            if (toggle != null) {
                view.setOnClickListener(ignored -> {
                    Double current = values.get(address);
                    if (current != null) write(address, current == 0 ? 1 : 0);
                });
            }
            if (policy != null) {
                view.setNumberAction(direction -> changeNumber(address, direction));
                view.setOnClickListener(ignored -> changeNumber(address, 0));
            }
            view.setOnTouchListener((View.OnTouchListener) (unused, event) -> touch(address, event));
        }

        private void changeNumber(String address, int direction) {
            Double current = values.get(address);
            if (current == null) return;
            if (direction == 0) {
                editNumber(this, address, current);
                return;
            }
            try { write(address, policy.increment(current, direction)); }
            catch (IllegalArgumentException ignored) { /* An unusable current value cannot be stepped. */ }
        }

        private boolean touch(String address, MotionEvent event) {
            int action = event.getActionMasked();
            if (toggle != null) return touchToggle(event, action);
            if (slider != null) {
                if (action == MotionEvent.ACTION_CANCEL) {
                    sliderPointer = -1;
                    return true;
                }
                if (action == MotionEvent.ACTION_DOWN) sliderPointer = event.getPointerId(0);
                int index = event.findPointerIndex(sliderPointer);
                if (index < 0 || (action == MotionEvent.ACTION_POINTER_UP &&
                        index != event.getActionIndex())) return true;
                int size = slider.vertical ? view.getHeight() : view.getWidth();
                float pos = slider.vertical ? event.getY(index) : event.getX(index);
                if (size > 0 && Float.isFinite(pos) && action != MotionEvent.ACTION_POINTER_DOWN)
                    write(address, slider.value(pos, size));
                if (action == MotionEvent.ACTION_UP || action == MotionEvent.ACTION_POINTER_UP)
                    sliderPointer = -1;
                return true;
            }
            if (policy != null) {
                if (action == MotionEvent.ACTION_DOWN) {
                    int direction = event.getX() < view.getWidth() * .25 ? -1 :
                            event.getX() > view.getWidth() * .75 ? 1 : 0;
                    changeNumber(address, direction);
                }
                return true;
            }
            if (action == MotionEvent.ACTION_DOWN) {
                if (pad != null && (view.getWidth() == 0 || view.getHeight() == 0)) return false;
                gatePointer = event.getPointerId(0);
                view.setPressed(true);
                if (pad != null) movePad(event, 0);
                write(address, 1);
            } else if (pad != null && action == MotionEvent.ACTION_MOVE) {
                int pointer = event.findPointerIndex(gatePointer);
                if (pointer >= 0 && view.getWidth() > 0 && view.getHeight() > 0) movePad(event, pointer);
            } else if (action == MotionEvent.ACTION_CANCEL || action == MotionEvent.ACTION_UP ||
                    (action == MotionEvent.ACTION_POINTER_UP && event.getPointerId(event.getActionIndex()) == gatePointer)) {
                release(address);
            }
            return true;
        }

        private boolean touchToggle(MotionEvent event, int action) {
            if (action == MotionEvent.ACTION_DOWN) {
                toggle.start(event.getPointerId(0));
                view.setPressed(true);
            } else if (action == MotionEvent.ACTION_CANCEL) {
                toggle.cancel();
                view.setPressed(false);
            } else if (action == MotionEvent.ACTION_UP || action == MotionEvent.ACTION_POINTER_UP) {
                int index = event.getActionIndex();
                int pointer = event.getPointerId(index);
                if (toggle.owns(pointer)) {
                    float x = event.getX(index), y = event.getY(index);
                    boolean inside = x >= 0 && x < view.getWidth() && y >= 0 && y < view.getHeight();
                    view.setPressed(false);
                    if (toggle.release(pointer, inside)) view.performClick();
                }
            }
            return true;
        }

        private void movePad(MotionEvent event, int pointer) {
            double x = clamp((double)event.getX(pointer) / view.getWidth());
            double y = clamp(1 - (double)event.getY(pointer) / view.getHeight());
            write(pad.xPath, pad.x.min + (pad.x.max - pad.x.min) * x);
            write(pad.yPath, pad.y.min + (pad.y.max - pad.y.min) * y);
        }

        void showPad() {
            Double x = values.get(pad.xPath), y = values.get(pad.yPath), gate = values.get(gatePath);
            if (x == null || y == null || gate == null) return;
            float nx = (float)clamp((x - pad.x.min) / (pad.x.max - pad.x.min));
            float ny = (float)clamp((y - pad.y.min) / (pad.y.max - pad.y.min));
            view.updatePadButton(nx, ny);
            view.setContentDescription(String.format(Locale.ROOT, "%s %s %.2f %.2f",
                    label, gate == 0 ? "Released" : "Held", nx, ny));
        }

        private double clamp(double value) { return Math.max(0, Math.min(1, value)); }

        void release(String address) {
            sliderPointer = -1;
            if (toggle != null) {
                toggle.cancel();
                view.setPressed(false);
            }
            if (gatePointer < 0) return;
            gatePointer = -1;
            view.setPressed(false);
            write(address, 0);
        }
    }

    private static final int REQUEST_QR_SCAN = 1;

    private void scan() {
        startActivityForResult(new Intent(this, PairingScanActivity.class), REQUEST_QR_SCAN);
    }

    @Override protected void onActivityResult(int request, int result, Intent data) {
        super.onActivityResult(request, result, data);
        if (request == REQUEST_QR_SCAN && result == RESULT_OK && data != null) {
            String pairing = data.getStringExtra(PairingScanActivity.EXTRA_PAIRING_LINK);
            if (pairing != null) connect(pairing);
        }
    }

    private void disconnect() {
        if (sensors != null) sensors.unregisterListener(accelerometer);
        sharingMotion = false;
        accelerationAxes = 0;
        accelerationPaths.clear();
        lastAcceleration = 0;
        shareAcceleration.setEnabled(true);
        main.removeCallbacks(heartbeat);
        main.removeCallbacks(handshakeDeadline);
        main.removeCallbacks(meterTick);
        if (numberEditor != null) numberEditor.dismiss();
        RemoteOnlyRelay old = relay;
        for (Map.Entry<String, Widget> control : widgets.entrySet()) control.getValue().release(control.getKey());
        relay = null;
        if (old != null) old.close();
        if (instrument != null) instrument.close();
        instrument = null;
        localMeterAddress = null;
        localMeter.setText("");
        localMeter.setVisibility(View.GONE);
        page = null;
        sessionReady = false;
        status.setKeepScreenOn(false);
        inputs = outputs = null;
        widgets.clear();
        padsByPath.clear();
        values.clear();
        pendingParameters.clear();
        controls.removeAllViews();
        status.setText(localRevision == null ? "Remote Only · no local audio" : "Local + Remote · pair a matching instrument");
    }

    @Override protected void onResume() {
        super.onResume();
        resumed = true;
        status.setKeepScreenOn(sessionReady);
    }

    @Override protected void onPause() {
        resumed = false;
        status.setKeepScreenOn(false);
        if (sharingMotion) disconnect();
        super.onPause();
    }

    @Override protected void onStop() {
        disconnect();
        super.onStop();
    }

    @Override protected void onDestroy() {
        audioQueue.shutdown();
        super.onDestroy();
    }
}
