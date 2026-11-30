package com.allensmartfaust.faustapi;

import android.Manifest;
import android.app.Activity;
import android.content.Intent;
import android.content.pm.PackageManager;
import android.graphics.Color;
import android.graphics.ImageFormat;
import android.hardware.Camera;
import android.os.Bundle;
import android.os.Handler;
import android.os.Looper;
import android.util.Log;
import android.view.Gravity;
import android.view.Surface;
import android.view.SurfaceHolder;
import android.view.SurfaceView;
import android.view.WindowManager;
import android.widget.Button;
import android.widget.FrameLayout;
import android.widget.TextView;

import java.io.IOException;
import java.util.Arrays;
import java.util.List;
import java.util.concurrent.ExecutorService;
import java.util.concurrent.Executors;

@SuppressWarnings("deprecation")
public final class PairingScanActivity extends Activity implements SurfaceHolder.Callback {
    public static final String EXTRA_PAIRING_LINK = "com.shcdyna.remote.PAIRING_LINK";
    private static final String TAG = "SHCRemoteCamera";
    private static final int REQUEST_CAMERA = 1;
    private static final int FRAME_INTERVAL_MS = 90;

    private final Handler main = new Handler(Looper.getMainLooper());
    private final ExecutorService decoding = Executors.newSingleThreadExecutor();
    private final PairingQrDecoder decoder = new PairingQrDecoder();
    private Camera camera;
    private Preview preview;
    private TextView status;
    private boolean resumed;
    private boolean receivedFrame;
    private boolean manualFocus;

    @Override protected void onCreate(Bundle state) {
        super.onCreate(state);
        setTitle("Scan pairing QR");
        getWindow().addFlags(WindowManager.LayoutParams.FLAG_KEEP_SCREEN_ON);
        FrameLayout content = new FrameLayout(this);
        content.setBackgroundColor(Color.BLACK);

        preview = new Preview();
        content.addView(preview, new FrameLayout.LayoutParams(-1, -1, Gravity.CENTER));
        preview.getHolder().addCallback(this);
        preview.setContentDescription("Camera preview. Tap to focus.");
        preview.setOnClickListener(view -> focus());

        status = new TextView(this);
        status.setText("Center the full SHCdyna pairing QR");
        status.setTextColor(Color.WHITE);
        status.setGravity(Gravity.CENTER);
        status.setBackgroundColor(0xcc000000);
        int inset = (int) (16 * getResources().getDisplayMetrics().density);
        status.setPadding(inset, inset, inset, inset);
        content.addView(status, new FrameLayout.LayoutParams(-1, -2, Gravity.TOP));

        Button cancel = new Button(this);
        cancel.setText("Cancel");
        cancel.setOnClickListener(view -> finish());
        content.addView(cancel, new FrameLayout.LayoutParams(-2, -2, Gravity.BOTTOM | Gravity.CENTER_HORIZONTAL));
        setContentView(content);
        if (state == null && checkSelfPermission(Manifest.permission.CAMERA) != PackageManager.PERMISSION_GRANTED) {
            requestPermissions(new String[]{Manifest.permission.CAMERA}, REQUEST_CAMERA);
        }
    }

    @Override public void onRequestPermissionsResult(int request, String[] permissions, int[] grants) {
        super.onRequestPermissionsResult(request, permissions, grants);
        if (request != REQUEST_CAMERA) return;
        if (grants.length > 0 && grants[0] == PackageManager.PERMISSION_GRANTED) startIfReady();
        else status.setText("Camera permission denied. Paste the pairing link to connect.");
    }

    @Override protected void onResume() {
        super.onResume();
        resumed = true;
        startIfReady();
    }

    @Override protected void onPause() {
        resumed = false;
        closeCamera();
        super.onPause();
    }

    @Override protected void onDestroy() {
        decoding.shutdownNow();
        super.onDestroy();
    }

    @Override public void surfaceCreated(SurfaceHolder holder) { startIfReady(); }
    @Override public void surfaceChanged(SurfaceHolder holder, int format, int width, int height) { }
    @Override public void surfaceDestroyed(SurfaceHolder holder) { closeCamera(); }

    private void startIfReady() {
        if (!resumed || camera != null || isFinishing() || !preview.getHolder().getSurface().isValid()
                || checkSelfPermission(Manifest.permission.CAMERA) != PackageManager.PERMISSION_GRANTED) return;
        try {
            Camera.CameraInfo info = new Camera.CameraInfo();
            int id = 0;
            for (; id < Camera.getNumberOfCameras(); id++) {
                Camera.getCameraInfo(id, info);
                if (info.facing == Camera.CameraInfo.CAMERA_FACING_BACK) break;
            }
            if (id == Camera.getNumberOfCameras()) {
                status.setText("Rear camera unavailable. Paste the pairing link to connect.");
                return;
            }
            Camera active = Camera.open(id);
            camera = active;
            Camera.Parameters parameters = active.getParameters();
            List<Integer> formats = parameters.getSupportedPreviewFormats();
            if (formats != null && formats.contains(ImageFormat.NV21)) parameters.setPreviewFormat(ImageFormat.NV21);
            if (parameters.getPreviewFormat() != ImageFormat.NV21) throw new IOException("Unsupported preview format");
            Camera.Size size = previewSize(parameters);
            parameters.setPreviewSize(size.width, size.height);

            List<String> modes = parameters.getSupportedFocusModes();
            manualFocus = modes != null && modes.contains(Camera.Parameters.FOCUS_MODE_AUTO);
            if (modes != null && modes.contains(Camera.Parameters.FOCUS_MODE_CONTINUOUS_PICTURE)) {
                parameters.setFocusMode(Camera.Parameters.FOCUS_MODE_CONTINUOUS_PICTURE);
            } else if (modes != null && modes.contains(Camera.Parameters.FOCUS_MODE_CONTINUOUS_VIDEO)) {
                parameters.setFocusMode(Camera.Parameters.FOCUS_MODE_CONTINUOUS_VIDEO);
            } else if (manualFocus) {
                parameters.setFocusMode(Camera.Parameters.FOCUS_MODE_AUTO);
            }
            active.setParameters(parameters);
            Camera.Size previewSize = active.getParameters().getPreviewSize();
            int orientation = (info.orientation - displayRotation() + 360) % 360;
            active.setDisplayOrientation(orientation);
            boolean rotated = orientation % 180 != 0;
            preview.aspect(rotated ? previewSize.height : previewSize.width,
                    rotated ? previewSize.width : previewSize.height);
            active.setPreviewDisplay(preview.getHolder());
            active.startPreview();
            if (Camera.Parameters.FOCUS_MODE_AUTO.equals(parameters.getFocusMode())) focus();
            receivedFrame = false;
            requestFrame(active, previewSize.width, previewSize.height);
        } catch (IOException | RuntimeException failure) {
            closeCamera();
            status.setText("Camera preview unavailable. Paste the pairing link to connect.");
            Log.w(TAG, "Failed to start QR preview", failure);
        }
    }

    private Camera.Size previewSize(Camera.Parameters parameters) {
        Camera.Size best = parameters.getPreviewSize();
        List<Camera.Size> sizes = parameters.getSupportedPreviewSizes();
        if (sizes == null) return best;
        // A 720p-class frame is large enough for a desktop QR without decoding a full sensor image.
        long error = Math.abs((long) best.width * best.height - 921600);
        for (Camera.Size size : sizes) {
            long candidate = Math.abs((long) size.width * size.height - 921600);
            if (candidate < error) {
                best = size;
                error = candidate;
            }
        }
        return best;
    }

    private int displayRotation() {
        switch (getWindowManager().getDefaultDisplay().getRotation()) {
            case Surface.ROTATION_90: return 90;
            case Surface.ROTATION_180: return 180;
            case Surface.ROTATION_270: return 270;
            default: return 0;
        }
    }

    private void focus() {
        if (camera == null || !manualFocus) return;
        try {
            camera.cancelAutoFocus();
            camera.autoFocus((success, active) -> { });
        } catch (RuntimeException ignored) {
            // Some camera drivers reject focus while preview is restarting.
        }
    }

    private void requestFrame(Camera active, int width, int height) {
        if (camera != active || !resumed || isFinishing()) return;
        active.setOneShotPreviewCallback((data, source) -> {
            if (camera != source || !resumed || isFinishing()) return;
            int planeSize = width * height;
            if (data == null || planeSize > data.length) {
                main.postDelayed(() -> requestFrame(source, width, height), FRAME_INTERVAL_MS);
                return;
            }
            if (!receivedFrame) {
                receivedFrame = true;
                Log.i(TAG, "Rear camera is delivering luminance frames");
            }
            byte[] frame = Arrays.copyOf(data, planeSize);
            decoding.execute(() -> {
                String text = decoder.decode(frame, width, height);
                boolean valid = text != null && RemoteOnlyRelay.isPairingLink(text);
                main.post(() -> {
                    if (camera != source || !resumed || isFinishing()) return;
                    if (valid) {
                        setResult(RESULT_OK, new Intent().putExtra(EXTRA_PAIRING_LINK, text));
                        closeCamera();
                        finish();
                        return;
                    }
                    if (text != null) status.setText("This QR is not a SHCdyna HTTPS pairing link");
                    main.postDelayed(() -> requestFrame(source, width, height), FRAME_INTERVAL_MS);
                });
            });
        });
    }

    private void closeCamera() {
        Camera old = camera;
        camera = null;
        main.removeCallbacksAndMessages(null);
        if (old != null) {
            try {
                old.setPreviewCallback(null);
                old.stopPreview();
            } catch (RuntimeException ignored) {
                // Release the device even when its preview has already ended.
            } finally {
                old.release();
            }
        }
    }

    private final class Preview extends SurfaceView {
        private int imageWidth, imageHeight;

        Preview() { super(PairingScanActivity.this); }

        void aspect(int width, int height) {
            imageWidth = width;
            imageHeight = height;
            requestLayout();
        }

        @Override protected void onMeasure(int widthSpec, int heightSpec) {
            int width = MeasureSpec.getSize(widthSpec);
            int height = MeasureSpec.getSize(heightSpec);
            if (imageWidth > 0 && imageHeight > 0) {
                float scale = Math.min((float) width / imageWidth, (float) height / imageHeight);
                width = Math.round(imageWidth * scale);
                height = Math.round(imageHeight * scale);
            }
            setMeasuredDimension(width, height);
        }
    }
}
