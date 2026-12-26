package com.allensmartfaust.faustapi;

import java.net.SocketTimeoutException;
import java.util.ArrayList;
import javax.net.ssl.SSLHandshakeException;
import org.json.JSONObject;

public final class RemoteDiagnosticTest implements RemoteOnlyRelay.Listener {
    private final ArrayList<String> rows = new ArrayList<>();
    public void diagnostic(String row) { rows.add(row); }
    public void message(JSONObject message) {}
    public void disconnected() {}

    private void check(String expected) {
        if (rows.size() != 1 || !rows.get(0).matches("[0-9]+ [0-9]+ init " + expected))
            throw new AssertionError("Expected one sanitized " + expected);
        rows.clear();
    }

    private void run() {
        RemoteOnlyRelay relay = new RemoteOnlyRelay(this);
        relay.onFailure(null, new SocketTimeoutException("sensitive"), null);
        relay.onClosed(null, 1000, "sensitive");
        check("socket-timeout");
        relay = new RemoteOnlyRelay(this);
        relay.onFailure(null, new SSLHandshakeException("sensitive"), null);
        check("tls-error");
        relay = new RemoteOnlyRelay(this);
        relay.onClosed(null, 1000, "sensitive");
        check("peer-closed");
        relay = new RemoteOnlyRelay(this);
        relay.timedOut();
        relay.close();
        check("local-pair-timeout");
        new RemoteOnlyRelay(this).close();
        check("local-close");
    }

    public static void main(String[] args) { new RemoteDiagnosticTest().run(); }
}
