package com.allensmartfaust.faustapi;

import java.net.URI;
import org.json.JSONArray;
import org.json.JSONObject;
import java.security.GeneralSecurityException;
import java.security.MessageDigest;
import java.security.cert.CertificateException;
import java.security.cert.X509Certificate;
import java.util.UUID;
import javax.net.ssl.SSLContext;
import javax.net.ssl.X509TrustManager;
import java.util.concurrent.TimeUnit;
import okhttp3.*;

final class RemoteOnlyRelay extends WebSocketListener {
    interface Listener {
        void message(JSONObject frame) throws Exception;
        void disconnected();
        default void diagnostic(String row) {}
    }

    // Driven by the UI thread. A held gate stays active even when no more
    // touch callbacks arrive. Only a new welcome starts the quiet interval.
    static final class IdleWindow {
        private long quietSince = -1;
        private final java.util.Set<String> pressed = new java.util.HashSet<>();

        void ready(long now) { quietSince = now; }

        void change(String path, boolean gate, float value, long now) {
            if (gate) {
                if (value == 0) pressed.remove(path);
                else pressed.add(path);
            }
            if (quietSince >= 0) quietSince = now;
        }

        boolean eligible(long now) {
            return quietSince >= 0 && pressed.isEmpty() && now - quietSince >= 9_000;
        }
    }

    private final long started = System.nanoTime();
    private int budget = 40;
    private volatile String phase = "init";
    private boolean ended;

    void retrying() { trace("retry-start"); }

    private synchronized void trace(String event) {
        if (budget <= 1 || ended) return;
        emit(event);
    }

    private void emit(String event) {
        budget--;
        listener.diagnostic(System.currentTimeMillis() + " "
                + TimeUnit.NANOSECONDS.toMillis(System.nanoTime() - started)
                + " " + phase + " " + event);
    }

    private void stage(String name) {
        phase = name;
        trace("stage");
    }

    private synchronized void terminal(String cause) {
        if (ended) return;
        ended = true;
        emit(cause);
    }

    void timedOut() { terminal("local-pair-timeout"); }

    private static String category(Throwable t) {
        if (t instanceof java.net.SocketTimeoutException) return "socket-timeout";
        if (t instanceof javax.net.ssl.SSLException) return "tls-error";
        if (t instanceof java.io.EOFException) return "eof";
        if (t instanceof java.net.ConnectException) return "connect-error";
        if (t instanceof java.net.SocketException) return "socket-error";
        return "transport-error";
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

        final String spki;

        Pairing(Request request, String token, String spki) {
            this.request = request;
            this.token = token;
            this.spki = spki;
        }
    }

    private static Pairing parsePairing(String link) {
        if (link == null || link.length() > 4096) throw new IllegalArgumentException("Invalid HTTPS link");
        URI uri = URI.create(link.trim());
        if (!"https".equals(uri.getScheme()) || uri.getHost() == null || uri.getUserInfo() != null
                || !("/remote/index.html".equals(uri.getPath()) || "/remote/".equals(uri.getPath()))) {
            throw new IllegalArgumentException("Invalid HTTPS link");
        }
        String fragment = uri.getRawFragment();
        if (fragment == null || fragment.length() > 2048) throw new IllegalArgumentException();
        HttpUrl query = HttpUrl.parse("https://localhost/?" + fragment);
        if (query == null) throw new IllegalArgumentException("Invalid pairing fields");
        String spki = query.queryParameter("spki");
        if (query.queryParameterNames().contains("spki")
                && (spki == null || !spki.matches("[0-9a-f]{64}") || query.queryParameterValues("spki").size() != 1))
            throw new IllegalArgumentException("Invalid public key fingerprint");
        if (query.queryParameterNames().size() != (spki == null ? 2 : 3) || query.queryParameterValues("room").size() != 1
                || query.queryParameterValues("token").size() != 1) throw new IllegalArgumentException();
        String room = query.queryParameter("room");
        String token = query.queryParameter("token");
        if (room == null || !room.matches("[A-Za-z0-9_-]{1,64}") || token == null || token.isEmpty()
                || token.length() > 256) throw new IllegalArgumentException();
        HttpUrl origin = HttpUrl.parse(uri.toASCIIString());
        if (origin == null) throw new IllegalArgumentException("Invalid HTTPS link");
        HttpUrl relay = origin.newBuilder().encodedPath("/relay/" + room)
                .query(null).fragment(null).build();
        return new Pairing(new Request.Builder().url(relay).build(), token, spki);
    }

    private volatile boolean invited;
    private boolean requestRetry;

    boolean idleInvitation() { return invited; }

    public void connect(String link) { connect(link, false); }

    void connect(String link, boolean allowIdleRetry) {
        Pairing pairing = parsePairing(link);
        token = pairing.token;
        requestRetry = allowIdleRetry && pairing.spki != null;
        try {
            OkHttpClient client = pairing.spki == null ? http : pinnedClient(pairing.spki);
            stage("connecting");
            socket = client.newWebSocket(pairing.request, this);
        } catch (GeneralSecurityException failure) {
            failed();
        }
    }

    private OkHttpClient pinnedClient(String spki) throws GeneralSecurityException {
        byte[] expected = new byte[32];
        for (int index = 0; index < expected.length; index++) {
            expected[index] = (byte) Integer.parseInt(spki.substring(index * 2, index * 2 + 2), 16);
        }
        X509TrustManager trust = new X509TrustManager() {
            @Override public void checkClientTrusted(X509Certificate[] chain, String authType)
                    throws CertificateException {
                throw new CertificateException("Only a scanned Remote server is trusted");
            }

            @Override public void checkServerTrusted(X509Certificate[] chain, String authType)
                    throws CertificateException {
                if (chain == null || chain.length != 1) throw new CertificateException("Expected the scanned server certificate");
                X509Certificate leaf = chain[0];
                leaf.checkValidity();
                try {
                    byte[] actual = MessageDigest.getInstance("SHA-256").digest(leaf.getPublicKey().getEncoded());
                    if (!MessageDigest.isEqual(expected, actual)) throw new CertificateException("Remote server key differs");
                    leaf.verify(leaf.getPublicKey());
                } catch (GeneralSecurityException failure) {
                    throw new CertificateException("Remote server certificate verification failed", failure);
                }
            }

            @Override public X509Certificate[] getAcceptedIssuers() { return new X509Certificate[0]; }
        };
        SSLContext tls = SSLContext.getInstance("TLS");
        tls.init(null, new X509TrustManager[]{trust}, null);
        return http.newBuilder().sslSocketFactory(tls.getSocketFactory(), trust)
                .connectionPool(new ConnectionPool()).build();
    }

    private void send(WebSocket ws, JSONObject frame, boolean framed) {
        if (!ws.send((framed ? "c" : "") + frame)) failed();
    }

    @Override public void onOpen(WebSocket ws, Response response) {
        stage("upgraded");
        try { send(ws, new JSONObject().put("role", "remote").put("id", id).put("token", token), false); }
        catch (Exception error) { failed(); }
    }

    @Override public void onMessage(WebSocket ws, String text) {
        if (closed) return;
        try {
            if ("ok".equals(text)) {
                if (inputs == null && !"hello".equals(phase)) stage("hello");
                JSONObject hello = new JSONObject().put("type", "hello").put("v", 1).put("id", id)
                        .put("mode", "bi").put("token", token);
                if (requestRetry) hello.put("idleRetry", 1);
                send(ws, hello, true);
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
                if (!"joined".equals(phase)) stage("joined");
            } else if ("bye".equals(type) || "reject".equals(type) || "chunk".equals(type)) {
                invited = requestRetry && inputs != null && "bye".equals(type)
                        && "idle-expired-v1".equals(frame.optString("reason"));
                terminal(invited ? "idle-expired" : "remote-protocol-end");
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

    @Override public void onFailure(WebSocket ws, Throwable error, Response response) { terminal(category(error)); failed(); }
    @Override public void onClosed(WebSocket ws, int code, String reason) { terminal("peer-closed"); failed(); }
    @Override public void onClosing(WebSocket ws, int code, String reason) { terminal("peer-closing"); ws.close(code, null); failed(); }

    private void failed() {
        terminal("protocol-or-send-error");
        if (closed) return;
        close();
        listener.disconnected();
    }

    void close() {
        if (closed) return;
        terminal("local-close");
        closed = true;
        if (socket != null) {
            socket.send("c{\"type\":\"bye\"}");
            socket.close(1000, null);
        }
        http.dispatcher().executorService().shutdown();
    }
}
