package com.allensmartfaust.faustapi;

import java.nio.charset.StandardCharsets;
import java.util.ArrayList;
import java.util.Collections;
import java.util.HashSet;
import java.util.List;
import java.util.Set;
import java.util.regex.Matcher;
import java.util.regex.Pattern;

/** Bounded owned metadata, parsed off the audio thread. No native bindings. */
final class ShcuiStyleDescriptor {
    static final class Option {
        final String label;
        final double value;
        Option(String label, double value) { this.label = label; this.value = value; }
    }
    final String kind;
    final boolean valid;
    final List<Option> options;
    private ShcuiStyleDescriptor(String kind, boolean valid, List<Option> options) {
        this.kind = kind;
        this.valid = valid;
        this.options = Collections.unmodifiableList(new ArrayList<>(options));
    }
    private static final Pattern NUMBER = Pattern.compile("[+-]?(?:[0-9]+(?:\\.[0-9]*)?|\\.[0-9]+)(?:[eE][+-]?[0-9]+)?");
    private static boolean space(char c) { return c == ' ' || (c >= '\t' && c <= '\r'); }
    private static int spaces(String s, int i) { while (i < s.length() && space(s.charAt(i))) i++; return i; }

    static ShcuiStyleDescriptor parse(String text) {
        String s = text == null ? "" : text;
        List<Option> options = new ArrayList<>();
        String kind = "";
        if (s.length() > 65536 || s.getBytes(StandardCharsets.UTF_8).length > 65536)
            return new ShcuiStyleDescriptor(kind, false, options);
        try {
            int i = spaces(s, 0), start = i;
            while (i < s.length() && ((s.charAt(i) >= 'a' && s.charAt(i) <= 'z')
                    || (s.charAt(i) >= 'A' && s.charAt(i) <= 'Z'))) i++;
            kind = s.substring(start, i);
            i = spaces(s, i);
            if (kind.equals("led") || kind.equals("numerical") || kind.equals("knob"))
                return new ShcuiStyleDescriptor(kind, i == s.length(), options);
            if ((!kind.equals("menu") && !kind.equals("radio")) || s.charAt(i++) != '{')
                return new ShcuiStyleDescriptor(kind, false, options);
            Set<String> labels = new HashSet<>();
            Set<Double> values = new HashSet<>();
            while (true) {
                i = spaces(s, i);
                if (options.size() >= 128 || s.charAt(i++) != '\'') throw new IllegalArgumentException();
                StringBuilder label = new StringBuilder();
                boolean closed = false;
                while (i < s.length()) {
                    char c = s.charAt(i++);
                    if (c == '\'') { closed = true; break; }
                    if (c == '\\') {
                        c = s.charAt(i++);
                        if (c != '\\' && c != '\'') throw new IllegalArgumentException();
                    }
                    if (c < 32) throw new IllegalArgumentException();
                    label.append(c);
                    if (label.length() > 256) throw new IllegalArgumentException();
                }
                String name = label.toString();
                if (!closed || name.isEmpty() || name.getBytes(StandardCharsets.UTF_8).length > 256)
                    throw new IllegalArgumentException();
                i = spaces(s, i);
                if (s.charAt(i++) != ':') throw new IllegalArgumentException();
                i = spaces(s, i);
                Matcher matcher = NUMBER.matcher(s).region(i, s.length());
                if (!matcher.lookingAt()) throw new IllegalArgumentException();
                String token = matcher.group();
                double value = Double.parseDouble(token);
                if (value == 0 && token.split("[eE]", 2)[0].matches(".*[1-9].*"))
                    throw new IllegalArgumentException();
                i = matcher.end();
                if (!ShcuiNumberPolicy.isFinite(value) || !labels.add(name) || !values.add(value == 0 ? 0d : value))
                    throw new IllegalArgumentException();
                options.add(new Option(name, value));
                i = spaces(s, i);
                char delimiter = s.charAt(i++);
                if (delimiter == '}') break;
                if (delimiter != ';') throw new IllegalArgumentException();
            }
            return new ShcuiStyleDescriptor(kind, spaces(s, i) == s.length(), options);
        } catch (IllegalArgumentException | IndexOutOfBoundsException invalid) {
            return new ShcuiStyleDescriptor(kind, false, Collections.emptyList());
        }
    }

    boolean fits(String type) {
        if (!valid) return false;
        if (kind.equals("led") || kind.equals("numerical")) return type.equals("hbargraph") || type.equals("vbargraph");
        if (kind.equals("radio")) return type.equals("hslider") || type.equals("vslider");
        return type.equals("hslider") || type.equals("vslider") || type.equals("nentry");
    }

    boolean optionsFit(float min, float max) {
        if (!valid || options.isEmpty() || !ShcuiNumberPolicy.isFinite(min) || !ShcuiNumberPolicy.isFinite(max) || max <= min) return false;
        Set<Float> represented = new HashSet<>();
        for (Option option : options) {
            float value = (float) option.value;
            if (!ShcuiNumberPolicy.isFinite(value) || option.value < min || option.value > max
                    || !represented.add(value == 0 ? 0f : value)) return false;
        }
        return true;
    }
}
