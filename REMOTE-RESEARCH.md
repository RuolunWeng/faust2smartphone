# Faust Remote in standalone Motion apps

Export from this development branch with `faust2smartphone -iosmotion
-remoteonly instrument.dsp` or `faust2smartphone -androidmotion
-remoteonly instrument.dsp`. The generated app opens a launcher with
**Play on this iPhone or iPad** and **Remote Only**. Local play opens the
instrument's existing iOS storyboard or Android MainActivity. The Android launcher
labels that choice **Play on this device**. A regular Motion export launches the
instrument directly. The Android Remote Only export requires Android 7.0 or later.
For an existing project,
`-reuse` preserves its launch mode. Adding Remote Only requires a fresh export
in a separate output directory if you want to keep your existing project.
Check that `faust2smartphone -help` lists `-remoteonly` before exporting.

## Pair and play

- Start an upstream-compatible Faust Relay host with HTTPS and a certificate
  trusted by the phone. In the app, choose **Remote Only** and scan the host's
  QR or paste its HTTPS pairing link. Allow camera access for scanning and local
  network access for a LAN host when iOS prompts.
- Remote Only runs in a separate screen before the original instrument's audio
  initialization. It renders the first supported SHCUI page using native
  `CustomButton` controls and the host's coordinates and colors. The supported
  controls are `button`, `nentry`, `hbargraph` and `vbargraph`. In a grouped
  room the page shows the assigned group's controls. Sound comes from the host
  when it has a DSP and audio output.
- Release a gate by lifting or cancelling the touch. Leaving the screen,
  tapping **Disconnect**, or moving the app to the background ends the Relay
  connection. The host releases held gates when the connection ends. Return
  to the panel and scan a current pairing QR to rejoin.
- TLS uses system trust. If iOS reports a trust error, check that the phone
  trusts the host's certificate chain and that the certificate covers the
  address in the QR.

If the first connection gives `-1009`, allow the generated app under
**Settings → Privacy → Local Network**, then scan again. The connection waits
up to 25 seconds to give iOS time to present the permission request.

For a development LAN host with its own CA, add these values to the generated
app's `iOS/Info.plist` and build with the **Debug** configuration:

| Key | Type | Value |
| --- | --- | --- |
| `SHCLabRelayHost` | String | Exact host or IP address in the QR |
| `SHCLabRelayPort` | Number | Exact port in the QR |
| `SHCLabRelayCA` | String | Base64 of the CA's public DER certificate |

The scoped CA is evaluated only against that host and port. iOS still checks
the chain, address and dates. Release builds use system trust.

Android uses its system trust store by default. A local Debug build can use
the Android resource overlay `app/src/debug/res/xml/remote_network_security.xml`
with a `domain-config` for the exact host and a public root certificate in
`app/src/debug/res/raw`. Keep the private CA key outside the app and repository.

## Next implementation

- Add Local + Remote after the Remote Only device acceptance. Use the existing standalone DSP
  and require a common instrument revision before forwarding mapped, authorized
  controls to the host. Keep incoming meter and parameter feedback from
  generating another outgoing write. Use the existing motion mapping once
  and forward its mapped parameter only for the assigned group.
- The `-androidmotion` session uses a separate Activity with the existing
  Android SHCUI drawing and geometry. Android Motion sensors and OSC remain
  with the local instrument. Local + Remote will need a shared lifecycle and
  instrument identity across the two modes.

## Verification

- The installed 1.1 generator matched the tracked `install/faust2smartphone`
  script. It generated an Xcode project from a two-group DSP with a button,
  gain slider and meter per group. Xcode 26.3 built the unmodified generated
  `FaustAPI` Debug target for the generic iOS Simulator with signing disabled.
- `python3 tests/verify_motion_policies.py` passed 165 shared Motion cases for
  the Java and Objective-C++ templates.
- Xcode 26.3 built the standard and Remote Only exports for the simulator and
  built the signed Remote Only export for iPhone. The signed build was installed
  as `StandaloneRelay` on the iPhone SE. The updated device build uses a
  Debug-only CA configured for the lab host. After that update, the user
  scanned the QR on the iPhone SE, joined a group and confirmed that the host
  meter rose while holding the gate and returned to zero on release.
- The simulator launched the regular export and entered the existing audio
  initializer. UI tests also opened the local instrument from the opted-in
  launcher and joined a LAN room as the second client. They found the assigned
  Right-group button, numeric control and meter and cleared the session after
  backgrounding. The Relay host recorded one gain step and a complete gate
  press and release for Right.
- On the Huawei Android 10 device, the generated `StandaloneRelayAndroid`
  Debug APK joined the 9445 Relay, rendered native SHCUI, wrote Gain and
  displayed a rising meter while the gate was held. Pressing Home during the
  hold cleared the gate at the host. **Play on this device** opened the
  existing `MainActivity`. A regular Android Motion export built with
  `MainActivity` as its launcher and kept the Android API 19 minimum.
- The Huawei test submitted the pairing link via ADB. Camera acceptance
  remains a separate device check.
- For physical acceptance, scan a Web, Max or Server Relay QR from the opted-in
  app. Verify local play with Wi-Fi off, then check grouped input and host
  feedback with a second phone. Background the app during a gate hold and
  check the host resets that group's gate. Repeat with the camera and with a
  pasted pairing link.

Build and review template changes from this repository. A generated Xcode or
Android Studio project is a test output.
