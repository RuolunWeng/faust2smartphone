package com.allensmartfaust.faustapi;

/** Immutable copied metadata; never owns a DSP index or native pointer. */
final class ShcuiStyle {
    enum Meter { ORIGINAL, LED, NUMERICAL }
    final Meter meter;
    final String diagnostic;

    private ShcuiStyle(Meter meter, String diagnostic) {
        this.meter = meter;
        this.diagnostic = diagnostic;
    }

    static ShcuiStyle parse(String type, String metadata) {
        String style = metadata == null ? "" : metadata.trim();
        if (style.isEmpty()) return new ShcuiStyle(Meter.ORIGINAL, "");
        ShcuiStyleDescriptor descriptor = ShcuiStyleDescriptor.parse(style);
        if (descriptor.fits(type) && descriptor.kind.equals("led")) return new ShcuiStyle(Meter.LED, "");
        if (descriptor.fits(type) && descriptor.kind.equals("numerical")) return new ShcuiStyle(Meter.NUMERICAL, "");
        if (descriptor.fits(type) && descriptor.kind.equals("menu")) return new ShcuiStyle(Meter.ORIGINAL, "");
        if (descriptor.fits(type) && descriptor.kind.equals("radio")) return new ShcuiStyle(Meter.ORIGINAL, "");
        if (descriptor.fits(type) && descriptor.kind.equals("knob")) return new ShcuiStyle(Meter.ORIGINAL, "");
        return new ShcuiStyle(Meter.ORIGINAL, "Unsupported style for " + type + ": " + style);
    }
}
