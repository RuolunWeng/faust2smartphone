package com.allensmartfaust.faustapi;

import android.net.Uri;
import org.json.JSONArray;
import org.json.JSONObject;
import java.util.UUID;
import java.util.concurrent.TimeUnit;
import okhttp3.*;

final class RemoteOnlyRelay extends WebSocketListener {
    interface Listener {
        void message(JSONObject frame) throws Exception;
        void disconnected();
    }

    private static final int MAX_FRAME_BYTES = 512 * 1024;
    private final OkHttpClient http = new OkHttpClient.Builder()
            .followRedirects(false).followSslRedirects(false).build();
    private final Listener listener;
    private final RelayWelcomeChunks welcomeChunks = new RelayWelcomeChunks();
    private final String id = UUID.randomUUID().toString();
    private String token;
    private WebSocket socket;
    private JSONArray inputs;
    private int sequence;
    private volatile boolean closed;

    RemoteOnlyRelay(Listener listener) { this.listener = listener; }

    public static boolean isPairingLink(String link) {
        try {
            parsePairing(link);
            return true;
        } catch (IllegalArgumentException invalid) {
            return false;
        }
    }

    private static final class Pairing {
        final Request request;
        final String token;

        Pairing(Request request, String token) {
            this.request = request;
            this.token = token;
        }
    }

    private static Pairing parsePairing(String link) {
        if (link == null || link.length() > 4096) throw new IllegalArgumentException("Invalid HTTPS link");
        Uri uri = Uri.parse(link.trim());
        if (!"https".equals(uri.getScheme()) || uri.getHost() == null || uri.getUserInfo() != null
                || !("/remote/index.html".equals(uri.getPath()) || "/remote/".equals(uri.getPath()))) {
            throw new IllegalArgumentException("Invalid HTTPS link");
        }
        String fragment = uri.getEncodedFragment();
        if (fragment == null || fragment.length() > 2048) throw new IllegalArgumentException();
        Uri query = Uri.parse("https://localhost/?" + fragment);
        if (query.getQueryParameterNames().size() != 2 || query.getQueryParameters("room").size() != 1
                || query.getQueryParameters("token").size() != 1) throw new IllegalArgumentException();
        String room = query.getQueryParameter("room");
        String token = query.getQueryParameter("token");
        if (room == null || !room.matches("[A-Za-z0-9_-]{1,64}") || token == null || token.isEmpty()
                || token.length() > 256) throw new IllegalArgumentException();
        Uri relay = uri.buildUpon().scheme("wss").path("/relay/" + room)
                .clearQuery().fragment(null).build();
        return new Pairing(new Request.Builder().url(relay.toString()).build(), token);
    }

    public void connect(String link) {
        Pairing pairing = parsePairing(link);
        token = pairing.token;
        socket = http.newWebSocket(pairing.request, this);
    }

    private void send(WebSocket ws, JSONObject frame, boolean framed) {
        if (!ws.send((framed ? "c" : "") + frame)) failed();
    }

    @Override public void onOpen(WebSocket ws, Response response) {
        try { send(ws, new JSONObject().put("role", "remote").put("id", id).put("token", token), false); }
        catch (Exception error) { failed(); }
    }

    @Override public void onMessage(WebSocket ws, String text) {
        if (closed) return;
        try {
            if ("ok".equals(text)) {
                send(ws, new JSONObject().put("type", "hello").put("v", 1).put("id", id)
                        .put("mode", "bi").put("token", token), true);
                return;
            }
            if (text.isEmpty() || text.length() > MAX_FRAME_BYTES
                    || (text.charAt(0) != 'c' && text.charAt(0) != 's')) throw new IllegalArgumentException();
            JSONObject frame = new JSONObject(text.substring(1));
            if (inputs == null) {
                frame = welcomeChunks.accept(frame);
                if (frame == null) return;
            }
            String type = frame.getString("type");
            if ("welcome".equals(type)) {
                if (frame.getInt("v") != 1 || !"bi".equals(frame.getString("mode"))) throw new IllegalArgumentException();
                inputs = frame.getJSONArray("inputs");
            } else if ("bye".equals(type) || "reject".equals(type) || "chunk".equals(type)) {
                failed();
                return;
            }
            listener.message(frame);
        } catch (Exception error) { failed(); }
    }

    void ping() {
        try {
            if (socket != null && !closed && inputs != null) send(socket, new JSONObject()
                    .put("type", "ping").put("s", ++sequence)
                    .put("t0", TimeUnit.NANOSECONDS.toMillis(System.nanoTime())), true);
        } catch (Exception error) { failed(); }
    }

    void acceleration(double x, double y, double z) {
        WebSocket active = socket;
        if (active == null || closed || active.queueSize() > 4096 ||
                !Double.isFinite(x) || !Double.isFinite(y) || !Double.isFinite(z)) return;
        try {
            send(active, new JSONObject().put("type", "acc").put("x", x).put("y", y).put("z", z)
                    .put("invert", true).put("seq", ++sequence), true);
        } catch (Exception error) { failed(); }
    }

    void set(String address, double value) {
        if (inputs == null || closed || !Double.isFinite(value)) return;
        try {
            for (int index = 0; index < inputs.length(); index++) {
                if (!address.equals(inputs.getString(index))) continue;
                send(socket, new JSONObject().put("type", "param").put("i", index).put("value", value), true);
                return;
            }
        } catch (Exception error) { failed(); }
    }

    @Override public void onFailure(WebSocket ws, Throwable error, Response response) { failed(); }
    @Override public void onClosed(WebSocket ws, int code, String reason) { failed(); }
    @Override public void onClosing(WebSocket ws, int code, String reason) { ws.close(code, null); failed(); }

    private void failed() {
        if (closed) return;
        close();
        listener.disconnected();
    }

    void close() {
        if (closed) return;
        closed = true;
        if (socket != null) {
            socket.send("c{\"type\":\"bye\"}");
            socket.close(1000, null);
        }
        http.dispatcher().executorService().shutdown();
    }
}
