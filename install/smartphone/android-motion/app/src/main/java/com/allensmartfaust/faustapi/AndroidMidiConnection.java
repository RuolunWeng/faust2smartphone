package com.allensmartfaust.faustapi;

import android.Manifest;
import android.app.Activity;
import android.app.AlertDialog;
import android.bluetooth.BluetoothAdapter;
import android.bluetooth.BluetoothDevice;
import android.bluetooth.BluetoothManager;
import android.bluetooth.le.BluetoothLeScanner;
import android.bluetooth.le.ScanCallback;
import android.bluetooth.le.ScanFilter;
import android.bluetooth.le.ScanResult;
import android.bluetooth.le.ScanSettings;
import android.content.Context;
import android.content.pm.PackageManager;
import android.media.midi.MidiDevice;
import android.media.midi.MidiDeviceInfo;
import android.media.midi.MidiInputPort;
import android.media.midi.MidiManager;
import android.media.midi.MidiOutputPort;
import android.media.midi.MidiReceiver;
import android.os.Build;
import android.os.Handler;
import android.os.HandlerThread;
import android.os.ParcelUuid;
import android.widget.ArrayAdapter;
import android.widget.Toast;

import com.DspFaust.DspFaust;
import com.DspFaust.DspFaustMidi;

import java.io.Closeable;
import java.io.IOException;
import java.util.ArrayList;
import java.util.Arrays;
import java.util.Collections;
import java.util.HashSet;
import java.util.List;
import java.util.Set;

/** Main-thread device and input state, with outbound port writes on a worker. */
final class AndroidMidiConnection {
    static final int PERMISSION_REQUEST = 618;
    private static final ParcelUuid BLE_MIDI =
            ParcelUuid.fromString("03b80e5a-ede8-4b33-a751-6ce34ec4c700");
    private static final int SCAN_DURATION_MS = 10000;
    private static final int SEND_INTERVAL_MS = 5;

    private final Activity activity;
    private final DspFaust dsp;
    private final DspFaustMidi midi;
    private final MidiManager manager;
    private final Handler main;
    private final HandlerThread writerThread = new HandlerThread("Faust MIDI output");
    private final Handler writer;

    private MidiDevice device;
    // A device's input port receives messages sent by this app.
    private MidiInputPort sendPort;
    private MidiOutputPort receivePort;
    private MidiStream receiveStream;
    private int generation;
    private boolean active;
    private boolean closed;
    private AlertDialog scanDialog;
    private BluetoothLeScanner scanner;
    private ScanCallback scanCallback;

    private final MidiManager.DeviceCallback devices = new MidiManager.DeviceCallback() {
        @Override
        public void onDeviceRemoved(MidiDeviceInfo info) {
            if (device != null && device.getInfo().getId() == info.getId()) {
                disconnect();
                report("MIDI device disconnected");
            }
        }
    };

    AndroidMidiConnection(Activity activity, DspFaust dsp) {
        this.activity = activity;
        this.dsp = dsp;
        midi = new DspFaustMidi(dsp);
        manager = (MidiManager) activity.getSystemService(Context.MIDI_SERVICE);
        main = new Handler(activity.getMainLooper());
        writerThread.start();
        writer = new Handler(writerThread.getLooper());
        manager.registerDeviceCallback(devices, main);
    }

    private final Runnable drain = new Runnable() {
        @Override
        public void run() {
            MidiInputPort port = sendPort;
            if (!active || port == null) return;
            byte[] batch = new byte[192];
            int count = 0;
            for (int i = 0; i < 64; i++) {
                int message = midi.takeOutput();
                if (message == 0) break;
                int status = message & 0xff;
                int size = MidiStream.messageSize(status);
                batch[count++] = (byte) status;
                if (size >= 2) batch[count++] = (byte) (message >> 8);
                if (size == 3) batch[count++] = (byte) (message >> 16);
            }
            if (count > 0) {
                int size = count;
                writer.post(() -> {
                    try {
                        port.send(batch, 0, size);
                    } catch (IOException e) {
                        main.post(() -> {
                            if (sendPort == port) {
                                disconnect();
                                report("MIDI port closed");
                            }
                        });
                    } finally {
                        main.post(() -> {
                            if (sendPort == port && active) {
                                main.removeCallbacks(this);
                                main.postDelayed(this, SEND_INTERVAL_MS);
                            }
                        });
                    }
                });
            } else {
                main.postDelayed(this, SEND_INTERVAL_MS);
            }
        }
    };

    private void updateOutput() {
        main.removeCallbacks(drain);
        boolean enabled = active && sendPort != null;
        midi.setOutputOpen(enabled);
        if (enabled) main.post(drain);
    }

    void setActive(boolean active) {
        if (this.active == active) return;
        this.active = active;
        if (!active) {
            dsp.allNotesOff();
            if (receiveStream != null) receiveStream.reset();
            if (scanDialog != null) scanDialog.dismiss();
        }
        updateOutput();
    }

    void showDevices() {
        if (closed) return;
        List<MidiDeviceInfo> ports = new ArrayList<>();
        MidiDeviceInfo[] available;
        if (Build.VERSION.SDK_INT >= 33) {
            available = manager.getDevicesForTransport(MidiManager.TRANSPORT_MIDI_BYTE_STREAM)
                    .toArray(new MidiDeviceInfo[0]);
        } else {
            available = manager.getDevices();
        }
        for (MidiDeviceInfo info : available) {
            if (info.getType() == MidiDeviceInfo.TYPE_USB
                    || info.getType() == MidiDeviceInfo.TYPE_BLUETOOTH) {
                ports.add(info);
            }
        }
        List<String> labels = new ArrayList<>();
        for (MidiDeviceInfo info : ports) {
            labels.add((info.getType() == MidiDeviceInfo.TYPE_USB ? "USB · " : "BLE · ")
                    + name(info));
        }
        labels.add("Scan for BLE MIDI");
        if (device != null) labels.add("Disconnect");
        new AlertDialog.Builder(activity)
                .setTitle(device == null ? "MIDI devices" : "MIDI · " + name(device.getInfo()))
                .setItems(labels.toArray(new String[0]), (dialog, index) -> {
                    if (index < ports.size()) {
                        MidiDeviceInfo info = ports.get(index);
                        if (device != null && info.getId() == device.getInfo().getId()) return;
                        disconnect();
                        int request = generation;
                        manager.openDevice(info, opened -> attach(request, opened), main);
                    } else if (index == ports.size()) {
                        scan();
                    } else {
                        disconnect();
                    }
                })
                .setNegativeButton("Close", null)
                .show();
    }

    private void scan() {
        List<String> missing = new ArrayList<>();
        String[] permissions = Build.VERSION.SDK_INT >= 31
                ? new String[]{Manifest.permission.BLUETOOTH_SCAN, Manifest.permission.BLUETOOTH_CONNECT}
                : new String[]{Manifest.permission.ACCESS_FINE_LOCATION};
        for (String permission : permissions) {
            if (activity.checkSelfPermission(permission) != PackageManager.PERMISSION_GRANTED) {
                missing.add(permission);
            }
        }
        if (!missing.isEmpty()) {
            activity.requestPermissions(missing.toArray(new String[0]), PERMISSION_REQUEST);
            return;
        }

        BluetoothManager bluetooth = (BluetoothManager) activity.getSystemService(Context.BLUETOOTH_SERVICE);
        BluetoothAdapter adapter = bluetooth == null ? null : bluetooth.getAdapter();
        try {
            scanner = adapter == null ? null : adapter.getBluetoothLeScanner();
            if (scanner == null) {
                report("Enable Bluetooth to find MIDI devices");
                return;
            }
            showScanResults();
        } catch (SecurityException e) {
            stopScan();
            report("Bluetooth permission required");
        }
    }

    void onPermissionsResult(int[] results) {
        if (closed || results.length == 0) return;
        for (int result : results) {
            if (result != PackageManager.PERMISSION_GRANTED) {
                report("Bluetooth permission required for BLE MIDI");
                return;
            }
        }
        main.post(() -> { if (!closed) scan(); });
    }

    private void showScanResults() {
        List<BluetoothDevice> found = new ArrayList<>();
        Set<String> addresses = new HashSet<>();
        ArrayAdapter<String> names = new ArrayAdapter<>(activity, android.R.layout.simple_list_item_1);
        scanDialog = new AlertDialog.Builder(activity)
                .setTitle("Scanning for BLE MIDI…")
                .setAdapter(names, (dialog, index) -> {
                    BluetoothDevice bluetoothDevice = found.get(index);
                    disconnect();
                    int request = generation;
                    try {
                        manager.openBluetoothDevice(bluetoothDevice, opened -> attach(request, opened), main);
                    } catch (SecurityException e) {
                        report("Bluetooth permission required");
                    }
                })
                .setNegativeButton("Close", null)
                .create();
        scanDialog.setOnDismissListener(dialog -> {
            scanDialog = null;
            stopScan();
        });
        scanDialog.show();
        scanCallback = new ScanCallback() {
            @Override
            public void onScanResult(int callbackType, ScanResult result) {
                main.post(() -> {
                    if (scanCallback != this) return;
                    BluetoothDevice candidate = result.getDevice();
                    if (!addresses.add(candidate.getAddress())) return;
                    String label = result.getScanRecord() == null
                            ? null : result.getScanRecord().getDeviceName();
                    found.add(candidate);
                    names.add(label == null ? candidate.getAddress()
                            : label + " · " + candidate.getAddress());
                });
            }

            @Override
            public void onScanFailed(int errorCode) {
                main.post(() -> finishScan(this, "BLE scan failed (" + errorCode + ")"));
            }
        };
        ScanCallback pendingScan = scanCallback;
        scanner.startScan(Collections.singletonList(new ScanFilter.Builder()
                        .setServiceUuid(BLE_MIDI).build()),
                new ScanSettings.Builder().setScanMode(ScanSettings.SCAN_MODE_LOW_LATENCY).build(),
                pendingScan);
        main.postDelayed(() -> finishScan(pendingScan,
                found.isEmpty() ? "No BLE MIDI devices found" : "Select a BLE MIDI device"),
                SCAN_DURATION_MS);
    }

    private void finishScan(ScanCallback expected, String title) {
        if (scanCallback != expected) return;
        stopScan();
        if (scanDialog != null) scanDialog.setTitle(title);
    }

    private void stopScan() {
        if (scanner != null && scanCallback != null) {
            try {
                scanner.stopScan(scanCallback);
            } catch (SecurityException ignored) {
                // The user may revoke the permission while a scan is active.
            }
        }
        scanCallback = null;
        scanner = null;
    }

    private void attach(int request, MidiDevice opened) {
        if (closed || generation != request) {
            closePort(opened);
            return;
        }
        if (opened == null) {
            report("Unable to open MIDI device");
            return;
        }
        device = opened;
        MidiDeviceInfo info = device.getInfo();
        for (int i = 0; i < info.getInputPortCount() && sendPort == null; i++) {
            sendPort = device.openInputPort(i);
        }
        for (int i = 0; i < info.getOutputPortCount() && receivePort == null; i++) {
            receivePort = device.openOutputPort(i);
        }
        if (sendPort == null && receivePort == null) {
            disconnect();
            report("No MIDI port is available");
            return;
        }
        if (receivePort != null) {
            MidiStream stream = new MidiStream(midi::receive);
            receiveStream = stream;
            receivePort.connect(new MidiReceiver() {
                @Override
                public void onSend(byte[] data, int offset, int count, long timestamp) {
                    byte[] packet = Arrays.copyOfRange(data, offset, offset + count);
                    main.post(() -> {
                        if (generation != request) return;
                        if (active) stream.accept(packet, timestamp);
                        else stream.reset();
                    });
                }

                @Override
                public void onFlush() {
                    main.post(stream::reset);
                }
            });
        }
        updateOutput();
        report("MIDI connected · " + name(info));
    }

    private static String name(MidiDeviceInfo info) {
        String name = info.getProperties().getString(MidiDeviceInfo.PROPERTY_NAME);
        return name != null ? name : "Device " + info.getId();
    }

    private void disconnect() {
        generation++;
        if (device != null && active) dsp.allNotesOff();
        MidiInputPort oldSendPort = sendPort;
        MidiOutputPort oldReceivePort = receivePort;
        MidiDevice oldDevice = device;
        sendPort = null;
        receivePort = null;
        receiveStream = null;
        device = null;
        updateOutput();
        // Preserve write/close ordering on the worker.
        writer.post(() -> {
            closePort(oldSendPort);
            closePort(oldReceivePort);
            closePort(oldDevice);
        });
    }

    private static void closePort(Closeable port) {
        if (port == null) return;
        try {
            port.close();
        } catch (IOException ignored) {
            // A physically disconnected device can already have closed its ports.
        }
    }

    private void report(String message) {
        if (!closed) Toast.makeText(activity, message, Toast.LENGTH_SHORT).show();
    }

    void close() {
        closed = true;
        if (scanDialog != null) scanDialog.dismiss();
        manager.unregisterDeviceCallback(devices);
        disconnect();
        writerThread.quitSafely();
    }
}
