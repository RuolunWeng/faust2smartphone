package com.allensmartfaust.faustapi;

import java.io.BufferedReader;
import java.io.InputStreamReader;
import java.nio.charset.StandardCharsets;
import org.json.JSONException;
import org.json.JSONObject;

public final class RelayWelcomeChunksTest {
    private static JSONObject chunk(int id, int part, int total, String data) throws JSONException {
        return new JSONObject().put("type", "chunk").put("id", id).put("part", part)
                .put("of", total).put("data", data);
    }

    private static void require(boolean condition) {
        if (!condition) throw new AssertionError();
    }

    private static void rejects(RelayWelcomeChunks assembler, JSONObject frame) throws JSONException {
        try {
            assembler.accept(frame);
        } catch (JSONException expected) {
            return;
        }
        throw new AssertionError("Accepted an invalid Relay chunk");
    }

    public static void main(String[] args) throws Exception {
        RelayWelcomeChunks assembler = new RelayWelcomeChunks();
        JSONObject plain = new JSONObject().put("type", "welcome");
        require(assembler.accept(plain) == plain);
        require(assembler.accept(chunk(1, 0, 2, "{\"type\":\"welcome\",\"json\":\"\uD83C")) == null);
        JSONObject welcome = assembler.accept(chunk(1, 1, 2, "\uDFB5\"}"));
        require("\uD83C\uDFB5".equals(welcome.getString("json")));

        rejects(new RelayWelcomeChunks(), chunk(1, 1, 2, "missing first"));
        require(assembler.accept(chunk(2, 0, 3, "first")) == null);
        rejects(assembler, chunk(2, 2, 3, "missing middle"));
        assembler = new RelayWelcomeChunks();
        require(assembler.accept(chunk(3, 0, 2, "first")) == null);
        rejects(assembler, chunk(4, 1, 2, "wrong ID"));
        assembler = new RelayWelcomeChunks();
        require(assembler.accept(chunk(5, 0, 2, "first")) == null);
        rejects(assembler, chunk(5, 1, 3, "wrong total"));
        assembler = new RelayWelcomeChunks();
        require(assembler.accept(chunk(5, 0, 2, "first")) == null);
        rejects(assembler, plain);
        rejects(new RelayWelcomeChunks(), chunk(6, 0, 1, "fractional part").put("part", 0.5));
        rejects(new RelayWelcomeChunks(), chunk(6, 0, 4097, "too many parts"));
        rejects(new RelayWelcomeChunks(), chunk(7, 0, 1, "x".repeat(4 * 1024 * 1024 + 1)));
        rejects(new RelayWelcomeChunks(), chunk(8, 0, 1, "{\"type\":\"out\"}"));

        if (args.length > 0) {
            assembler = new RelayWelcomeChunks();
            BufferedReader reader = new BufferedReader(new InputStreamReader(System.in, StandardCharsets.UTF_8));
            int partCount = 0;
            welcome = null;
            for (String line; (line = reader.readLine()) != null;) {
                require(welcome == null && line.charAt(0) == 'c');
                welcome = assembler.accept(new JSONObject(line.substring(1)));
                partCount++;
            }
            require(partCount > 1 && welcome != null);
            require(welcome.getJSONArray("inputs").length() == Integer.parseInt(args[0]));
            require(welcome.getJSONArray("outputs").length() == 2);
            System.out.println("PASS " + partCount + " official Relay frames reconstructed");
        }
        System.out.println("PASS unchunked welcome, split Unicode, sequence checks and size limits");
    }
}
