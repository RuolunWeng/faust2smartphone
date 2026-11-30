package com.allensmartfaust.faustapi;

import com.google.zxing.BarcodeFormat;
import com.google.zxing.BinaryBitmap;
import com.google.zxing.DecodeHintType;
import com.google.zxing.MultiFormatReader;
import com.google.zxing.NotFoundException;
import com.google.zxing.PlanarYUVLuminanceSource;
import com.google.zxing.common.HybridBinarizer;

import java.util.Collections;
import java.util.EnumMap;
import java.util.Map;

public final class PairingQrDecoder {
    private final MultiFormatReader reader = new MultiFormatReader();

    public PairingQrDecoder() {
        Map<DecodeHintType, Object> hints = new EnumMap<>(DecodeHintType.class);
        hints.put(DecodeHintType.POSSIBLE_FORMATS, Collections.singletonList(BarcodeFormat.QR_CODE));
        hints.put(DecodeHintType.TRY_HARDER, Boolean.TRUE);
        hints.put(DecodeHintType.ALSO_INVERTED, Boolean.TRUE);
        reader.setHints(hints);
    }

    /** Decodes the luminance plane of one preview frame. Transport validation is done by Relay. */
    public String decode(byte[] luminance, int width, int height) {
        if (width <= 0 || height <= 0 || luminance == null ||
                (long) width * height > luminance.length) return null;
        int side = Math.min(width, height);
        if (width != height) {
            String text = decode(luminance, width, height, (width - side) / 2, (height - side) / 2, side, side);
            if (text != null) return text;
        }
        return decode(luminance, width, height, 0, 0, width, height);
    }

    private String decode(byte[] plane, int width, int height, int left, int top, int cropWidth, int cropHeight) {
        PlanarYUVLuminanceSource source = new PlanarYUVLuminanceSource(
                plane, width, height, left, top, cropWidth, cropHeight, false);
        try {
            return reader.decodeWithState(new BinaryBitmap(new HybridBinarizer(source))).getText();
        } catch (NotFoundException absent) {
            return null;
        } finally {
            reader.reset();
        }
    }
}
