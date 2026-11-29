package com.allensmartfaust.faustapi;

import android.Manifest;
import android.app.Activity;
import android.app.Dialog;
import android.content.pm.PackageManager;
import android.graphics.Color;
import android.hardware.Camera;
import android.os.Bundle;
import android.os.Handler;
import android.os.Looper;
import android.text.InputType;
import android.view.MotionEvent;
import android.view.View;
import android.view.inputmethod.InputMethodManager;
import android.view.SurfaceHolder;
import android.view.SurfaceView;
import android.widget.*;
import com.google.zxing.*;
import com.google.zxing.common.HybridBinarizer;
import org.json.*;
import java.util.*;

public final class RemoteOnlyActivity extends Activity {
    private final Handler main = new Handler(Looper.getMainLooper());
    private final Map<String, Widget> widgets = new HashMap<>();
    private final Map<String, Double> values = new HashMap<>();
    private FrameLayout controls;
    private TextView status;
    private EditText link;
    private RemoteOnlyRelay relay;
    private JSONArray inputs;
    private JSONArray outputs;
    private String page;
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
        link = new EditText(this);
        link.setSingleLine(true);
        link.setSaveEnabled(false);
        link.setHint("HTTPS pairing link");
        link.setInputType(InputType.TYPE_CLASS_TEXT | InputType.TYPE_TEXT_VARIATION_PASSWORD);
        controls = new FrameLayout(this) {
            @Override protected void onSizeChanged(int width, int height, int oldWidth, int oldHeight) {
                super.onSizeChanged(width, height, oldWidth, oldHeight);
                for (Widget widget : widgets.values()) place(widget, width, height);
            }
        };
        layout.addView(status);
        layout.addView(link);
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
                String group = frame.isNull("group") ? "" : frame.getString("group");
                JSONArray snapshot = frame.getJSONArray("values");
                if (inputs.length() != snapshot.length()) throw new JSONException("Bad snapshot");
                Set<String> writable = addresses(inputs);
                Set<String> readable = addresses(outputs);
                if (!Collections.disjoint(writable, readable)) throw new JSONException("Overlapping addresses");
                JSONArray ui = new JSONObject(frame.getString("json")).getJSONArray("ui");
                collect(ui, group, "", 0, new int[]{0}, writable, readable);
                for (int i = 0; i < inputs.length(); i++) show(inputs.getString(i), snapshot.getDouble(i));
                updateMeters(frame.getJSONArray("outputValues"), null);
                main.removeCallbacks(handshakeDeadline);
                status.setText(group.isEmpty() ? "Remote Only · connected" : "Remote Only · " + group);
                break;
            case "sync":
                if (inputs != null) show(inputs.getString(frame.getInt("i")), frame.getDouble("value"));
                break;
            case "out":
                updateMeters(frame.getJSONArray("values"), frame.optJSONArray("i"));
                break;
            default:
                break;
        }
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
                         Set<String> writable, Set<String> readable) throws JSONException {
        if (depth > 32) throw new JSONException("Excess nesting");
        for (int i = 0; i < nodes.length(); i++) {
            if (++count[0] > 4096) throw new JSONException("Too many controls");
            JSONObject node = nodes.getJSONObject(i);
            JSONArray items = node.optJSONArray("items");
            if (items != null) {
                collect(items, allowed, depth == 1 ? node.optString("label") : group, depth + 1,
                        count, writable, readable);
            } else if (allowed.isEmpty() || allowed.equals(group)) {
                Set<String> available = node.optString("type").endsWith("bargraph") ? readable : writable;
                if (available.contains(node.optString("address"))) add(node);
            }
        }
    }

    private void add(JSONObject node) {
        JSONArray metadata = node.optJSONArray("meta");
        if (metadata == null || widgets.size() >= 12) return;
        String address = node.optString("address");
        String type = node.optString("type");
        if (!address.startsWith("/") || widgets.containsKey(address)) return;
        for (int i = 0; i < metadata.length(); i++) {
            JSONObject entry = metadata.optJSONObject(i);
            if (entry == null || !entry.has("SHCUI")) continue;
            String[] fields = entry.optString("SHCUI").trim().split("\\s+");
            if (fields.length != 10 || !type.equals(fields[1]) || (page != null && !page.equals(fields[0]))) return;
            int[] numbers = new int[8];
            try {
                for (int j = 0; j < numbers.length; j++) numbers[j] = Integer.parseInt(fields[j + 2]);
            } catch (NumberFormatException invalid) { return; }
            for (int j = 4; j < numbers.length; j++) if (numbers[j] < 0 || numbers[j] > 255) return;
            int[] rect = ShcuiGeometry.percentRect(numbers[0], numbers[1], numbers[2], numbers[3]);
            if (rect == null) return;
            int color = Color.argb(numbers[7], numbers[4], numbers[5], numbers[6]);
            Widget widget;
            try { widget = new Widget(node, address, rect, color); }
            catch (IllegalArgumentException invalid) { return; }
            page = fields[0];
            widgets.put(address, widget);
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
        if (widget == null || !Float.isFinite((float)value)) return;
        values.put(path, value);
        if (widget.policy != null) widget.view.displayNumber((float)value);
        else if (widget.type.endsWith("bargraph")) {
            float min = widget.minimum, max = widget.maximum;
            float normalized = max > min ? (float)((value - min) / (max - min)) : 0;
            widget.view.updateStyledMeter((float)value, min, max);
            if ("hbargraph".equals(widget.type)) widget.view.updateVumeterXButton(normalized);
            else widget.view.updateVumeterYButton(normalized);
            widget.view.setContentDescription(widget.label + " · " + String.format(Locale.ROOT, "%.2f", value));
        }
    }

    private void write(String path, double value) {
        if (relay == null) return;
        relay.set(path, value);
        show(path, value);
    }

    private final class Widget {
        final CustomButton view;
        final String type, label;
        final int[] rect;
        final float minimum, maximum;
        final ShcuiNumberPolicy policy;
        int gatePointer = -1;

        Widget(JSONObject node, String address, int[] rect, int color) {
            this.rect = rect;
            type = node.optString("type");
            label = node.optString("label", address);
            minimum = (float)node.optDouble("min", 0);
            maximum = (float)node.optDouble("max", 1);
            if (!Float.isFinite(minimum) || !Float.isFinite(maximum) || maximum < minimum)
                throw new IllegalArgumentException("Invalid range");
            switch (type) {
                case "nentry":
                    policy = new ShcuiNumberPolicy(minimum, maximum, node.optDouble("step"));
                    break;
                case "button": case "hbargraph": case "vbargraph":
                    policy = null;
                    break;
                default: throw new IllegalArgumentException("Unsupported SHCUI control");
            }
            ArrayList<Float> initial = new ArrayList<>();
            initial.add(0f);
            view = CustomButtonFactory.createButtonWithParams(RemoteOnlyActivity.this, type,
                    0, 0, 1, 1, label, address, 0, color, initial);
            view.setContentDescription(label);
            if (type.endsWith("bargraph")) {
                view.setEnabled(false);
                return;
            }
            view.setClickable(true);
            view.setOnTouchListener((View.OnTouchListener) (unused, event) -> touch(address, event));
        }

        private boolean touch(String address, MotionEvent event) {
            int action = event.getActionMasked();
            if (policy != null) {
                if (action == MotionEvent.ACTION_DOWN) {
                    int direction = event.getX() < view.getWidth() * .25 ? -1 :
                            event.getX() > view.getWidth() * .75 ? 1 : 0;
                    Double current = values.get(address);
                    if (direction != 0 && current != null) {
                        try { write(address, policy.increment(current, direction)); }
                        catch (IllegalArgumentException ignored) { /* Host value no longer fits the numeric control. */ }
                    }
                }
                return true;
            }
            if (action == MotionEvent.ACTION_DOWN) {
                gatePointer = event.getPointerId(0);
                view.setPressed(true);
                write(address, 1);
            } else if (action == MotionEvent.ACTION_CANCEL || action == MotionEvent.ACTION_UP ||
                    (action == MotionEvent.ACTION_POINTER_UP && event.getPointerId(event.getActionIndex()) == gatePointer)) {
                release(address);
            }
            return true;
        }

        void release(String address) {
            if (gatePointer < 0) return;
            gatePointer = -1;
            view.setPressed(false);
            write(address, 0);
        }
    }

    private void scan() {
        if (checkSelfPermission(Manifest.permission.CAMERA) != PackageManager.PERMISSION_GRANTED) {
            requestPermissions(new String[]{Manifest.permission.CAMERA}, 1);
            return;
        }
        Dialog dialog = new Dialog(this);
        SurfaceView preview = new SurfaceView(this);
        dialog.setContentView(preview);
        preview.getHolder().addCallback(new SurfaceHolder.Callback() {
            private Camera camera;
            private final MultiFormatReader reader = new MultiFormatReader();
            public void surfaceCreated(SurfaceHolder holder) {
                try {
                    camera = Camera.open();
                    camera.setDisplayOrientation(90);
                    camera.setPreviewDisplay(holder);
                    camera.setPreviewCallback((bytes, active) -> {
                        Camera.Size size = active.getParameters().getPreviewSize();
                        try {
                            Result qr = reader.decode(new BinaryBitmap(new HybridBinarizer(new PlanarYUVLuminanceSource(
                                    bytes, size.width, size.height, 0, 0, size.width, size.height, false))),
                                    qrHints());
                            active.setPreviewCallback(null);
                            main.post(() -> { if (dialog.isShowing()) { dialog.dismiss(); connect(qr.getText()); } });
                        } catch (ReaderException ignored) { reader.reset(); }
                    });
                    camera.startPreview();
                } catch (Exception failure) { dialog.dismiss(); }
            }
            public void surfaceChanged(SurfaceHolder holder, int format, int width, int height) {}
            public void surfaceDestroyed(SurfaceHolder holder) {
                if (camera != null) {
                    camera.setPreviewCallback(null);
                    camera.release();
                    camera = null;
                }
            }
        });
        dialog.show();
        dialog.getWindow().setLayout(-1, -1);
    }

    private static Map<DecodeHintType, Object> qrHints() {
        Map<DecodeHintType, Object> hints = new EnumMap<>(DecodeHintType.class);
        hints.put(DecodeHintType.POSSIBLE_FORMATS, Collections.singletonList(BarcodeFormat.QR_CODE));
        hints.put(DecodeHintType.TRY_HARDER, Boolean.TRUE);
        return hints;
    }

    @Override public void onRequestPermissionsResult(int request, String[] permissions, int[] grants) {
        super.onRequestPermissionsResult(request, permissions, grants);
        if (request == 1 && grants.length > 0 && grants[0] == PackageManager.PERMISSION_GRANTED) scan();
    }

    private void disconnect() {
        main.removeCallbacks(heartbeat);
        main.removeCallbacks(handshakeDeadline);
        RemoteOnlyRelay old = relay;
        for (Map.Entry<String, Widget> control : widgets.entrySet()) control.getValue().release(control.getKey());
        relay = null;
        if (old != null) old.close();
        page = null;
        inputs = outputs = null;
        widgets.clear();
        values.clear();
        controls.removeAllViews();
        status.setText("Remote Only · no local audio");
    }

    @Override protected void onStop() {
        disconnect();
        super.onStop();
    }
}
