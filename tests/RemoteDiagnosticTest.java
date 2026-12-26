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
        relay = new RemoteOnlyRelay(this);
        for (int i = 0; i < 60; i++) relay.retrying();
        relay.timedOut();
        relay.close();
        if (rows.size() != 40 || !rows.get(39).endsWith(" local-pair-timeout"))
            throw new AssertionError("Missing terminal diagnostic");

        RemoteOnlyRelay.IdleWindow window = new RemoteOnlyRelay.IdleWindow();
        if (window.eligible(20000)) throw new AssertionError("Before welcome");
        window.ready(20000);
        if (window.eligible(28999) || !window.eligible(29000)) throw new AssertionError("Idle threshold");
        window.change("a", true, 1, 30000);
        window.change("b", true, 1, 31000);
        window.change("a", true, 0, 32000);
        if (window.eligible(50000)) throw new AssertionError("Second gate held");
        window.change("b", true, 0, 51000);
        window.change("slider", false, 1, 59000);
        if (window.eligible(60000) || !window.eligible(68000)) throw new AssertionError("Recent change");
    }

    public static void main(String[] args) { new RemoteDiagnosticTest().run(); }
}
