package com.allensmartfaust.faustapi;

import java.io.BufferedReader;
import java.io.InputStreamReader;
import java.nio.charset.StandardCharsets;

/** Line protocol for comparison with the actual iOS host policy headers. */
public final class ShcuiContractRunner {
    public static void main(String[] args) throws Exception {
        ShcMotionPose pose = new ShcMotionPose();
        BufferedReader input = new BufferedReader(new InputStreamReader(System.in, StandardCharsets.UTF_8));
        for (String line; (line = input.readLine()) != null;) {
            String[] f = line.split("\t", -1);
            try {
                if (f[0].equals("S") || f[0].equals("F")) {
                    byte[] bytes = new byte[f[1].length() / 2];
                    for (int i = 0; i < bytes.length; i++) bytes[i] = (byte)Integer.parseInt(f[1].substring(i*2, i*2+2), 16);
                    ShcuiStyleDescriptor d = ShcuiStyleDescriptor.parse(new String(bytes, StandardCharsets.UTF_8));
                    if (f[0].equals("F")) { System.out.println("FITS\t" + d.fits(f[2])); continue; }
                    if (!d.valid) { System.out.println("INVALID"); continue; }
                    StringBuilder out = new StringBuilder("STYLE\t" + d.optionsFit(Float.parseFloat(f[2]), Float.parseFloat(f[3])));
                    for (ShcuiStyleDescriptor.Option o : d.options) {
                        out.append('\t');
                        for (byte b : o.label.getBytes(StandardCharsets.UTF_8)) out.append(String.format("%02x", b & 255));
                        out.append('=').append(o.value);
                    }
                    System.out.println(out);
                } else if (f[0].equals("N")) {
                    ShcuiNumberPolicy p = new ShcuiNumberPolicy(Double.parseDouble(f[1]), Double.parseDouble(f[2]), Double.parseDouble(f[3]));
                    double value = f[5].equals("0") ? p.edit(f[4]) : p.increment(Double.parseDouble(f[4]), Integer.parseInt(f[5]));
                    System.out.println("NUMBER\t" + value);
                } else if (f[0].equals("P")) {
                    if (f[1].equals("1")) pose.reset();
                    if (!pose.update(Double.parseDouble(f[2]), Double.parseDouble(f[3]),
                            Double.parseDouble(f[4]), Double.parseDouble(f[5]))) {
                        System.out.println("INVALID");
                        continue;
                    }
                    StringBuilder result = new StringBuilder("POSE");
                    for (double value : pose.rotation) result.append('\t').append(value);
                    System.out.println(result.append('\t').append(pose.yaw).append('\t')
                            .append(pose.pitch).append('\t').append(pose.roll));
                } else if (f[0].equals("G")) {
                    int[] rect = ShcuiGeometry.percentRect(Integer.parseInt(f[1]), Integer.parseInt(f[2]),
                            Integer.parseInt(f[3]), Integer.parseInt(f[4]));
                    if (rect == null) { System.out.println("INVALID"); continue; }
                    System.out.println("GEOMETRY\t" + ShcuiGeometry.pixels(rect[0], 317)
                            + "\t" + ShcuiGeometry.pixels(rect[1], 491)
                            + "\t" + ShcuiGeometry.pixels(rect[2], 317)
                            + "\t" + ShcuiGeometry.pixels(rect[3], 491));
                } else {
                    System.out.println("NUMBER\t" + ShcuiKnobPolicy.drag(Double.parseDouble(f[1]), Double.parseDouble(f[2]),
                            Double.parseDouble(f[3]), Boolean.parseBoolean(f[4])));
                }
            } catch (IllegalArgumentException invalid) { System.out.println("INVALID"); }
        }
    }
}
