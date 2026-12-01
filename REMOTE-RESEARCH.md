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

## Terminal delivery target

From one user-authored DSP, the complete terminal workflow must generate
and build both an editable iOS Xcode project and an editable Android Gradle
project. The terminal must also publish the Remote pairing endpoint and
run and stop the Relay server without requiring SHCdyna Desktop.

The user chooses an output directory and keeps the desktop host source
there, either as a Max patch and its source files or as a runnable general
host project. It must be possible to stop the room, modify the host,
restart it with a fresh pairing link, and verify the change from iOS and
Android. Reopening or republishing must preserve saved host edits.
Document the Faust addresses, controls, meter feedback, and when a change
to the instrument requires regenerating the mobile projects.

The current branches validate native exports and pairing separately. The
integrated terminal workflow and the edit/restart test are delivery gates.

## Pair and play

- Start an upstream-compatible Faust Relay host with HTTPS and a certificate
  trusted by the phone. In the app, choose **Remote Only** and scan the host's
  QR or paste its HTTPS pairing link. Allow camera access for scanning and local
  network access for a LAN host when iOS prompts.
- Remote Only runs in a separate screen before the original instrument's audio
  initialization. It renders the first supported SHCUI page using native
  `CustomButton` controls and the host's coordinates and colors. The supported
  controls include `button`, `nentry`, `hbargraph`, `vbargraph` and
  three-address Pads. In a grouped
  room the page shows the assigned group's controls. Sound comes from the host
  when it has a DSP and audio output.
- On Android, tap either side of an `nentry` such as **Gain** to step the
  value. Tap the center to enter an exact number. The editor applies the
  range and step from the Faust control.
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

## Local + Remote

Prepare one expanded DSP with a revision stamp in the Faust Remote lab, then
publish and export the same prepared file. Use the platform's opt-in command
`faust2smartphone -iosmotion -remoteonly Prepared.dsp` or
`faust2smartphone -androidmotion -remoteonly Prepared.dsp`. The launcher adds
**Local + Remote** when that file contains a verified stamp. A prepared file
changed after stamping must be prepared again.

In **Local + Remote**, paste the HTTPS pairing link or scan the QR. The app
checks the host revision, the embedded DSP revision and the full control
layout before starting audio. A mismatch offers the original **Remote Only**
path. The first implementation covers the same supported SHCUI page as Remote
Only. A touch writes to the compiled phone DSP and to the host. The host meter
appears in SHCUI. **Phone DSP level** shows the native audio signal on that
device. Clients in the same room see changes to their displayed buttons,
numeric entries and meters. A host numeric update also updates the matching
local setting without another Relay write. Remote button state updates the
display. The phone plays its local gate from its own touch.
Leaving or backgrounding ends the session and stops phone audio. On iOS an
audio interruption also ends the session.

A Desktop Workshop host can describe a legacy checkbox Pad as a
momentary Relay button. Local + Remote allows that one directional
change after both instrument revisions match. Both descriptions must
identify the same SHCUI Pad and contain its two writable continuous axes
in the same group. All control addresses, groups and numeric ranges
still have to match. A conversion of an ordinary checkbox is rejected.
Pad touches send both axes and the gate to the local DSP and the host.
Incoming Pad state refreshes the native view. Local Pad audio follows
this phone's touch.

Run the matching regression from this repository with
`swiftc install/smartphone/iOS-motion/iOS/RemoteModel.swift tests/RemotePadContract.swift -o /tmp/remote-pad-contract`
and execute `/tmp/remote-pad-contract`.

Android Local + Remote currently accepts output-only DSPs. Its existing local
play entry handles microphone instruments.

### Grouped accelerometer and OSC

On the Desktop host, enable **Assign groups** and **Assign motion by group**.
In the generated app, turn on **Share accelerometer** before scanning or
connecting. The option also works in **Remote Only**. The app starts sending
after the host assigns a group with an eligible `[acc:...]` mapping. To test a
mapping on axis 2, turn the screen from face up to face down. Disconnect or
leave the app to stop sharing.

The Relay maps the samples and returns the assigned parameter values. In
Local + Remote, the matching phone DSP uses those values. On a Server
session with the Desktop OSC bridge, those mapped values also reach the
OSC backend. Other controls still accept OSC feedback. The normal Motion
export continues to use its configured native OSC path. The standalone
Relay experiment shares accelerometer axes. Attitude-angle calibration and
inter-device timing are separate experiments.

The lab oscillator uses a 5 Hz-smoothed RMS meter so the display represents the
held level across audio buffers. The audible signal follows the direct path.
Regenerate the app and publish the newly stamped DSP together when updating the
sample.

## Next implementation

- Integrate the terminal build and publish workflow with an editable host
  export that can be restarted in place.
- Repeat the iPhone SE lifecycle check in Local + Remote while Hold is still
  pressed. The Remote Only automation covers pressing Home after releasing Hold.
- Extend the Android session beyond the output-only DSPs used for the first
  Local + Remote verification.

## Verification

- The experiment branch merged the 1.101 Motion/OSC release. The iOS Relay
  export now updates the existing local-network usage message to cover Relay
  and OSC. Fresh ordinary Motion exports with `-oscall` built for Android and
  the iOS simulator. Fresh Remote exports built for Android and iOS.
- On a Huawei, the generated Local + Remote build sent the assigned Left
  accelerometer value to the Desktop Server OSC backend. OSC set Gain to
  `0.625`, which appeared in native SHCUI. The phone DSP meter reached
  `0.024` during Hold. Pressing Home while still holding the button released
  the gate and stopped accelerometer events. On the iPhone SE, the same QR
  joined in Remote Only. The updated Local + Remote build connected with the
  same QR. The user confirmed changing Tilt and heard Hold through the phone
  speaker. After adding a Faust DSP to the Server's OSC backend, the iPhone
  user saw the host Level rise and return to zero. Three Android captures
  showed the same host meter behavior.
- The iPhone SE (iOS 15.8.8) ran the Remote Only UI lifecycle check through
  Xcode 26.3. XCUITest joined the HTTPS room, pressed and released Hold, pressed
  Home, then returned to the app and verified that the session stayed closed.
  The OSC witness recorded 192 assigned Tilt updates and one Hold `1 → 0`.
  Huawei was tested while Hold was still pressed, using ADB to press Home
  during the gesture. The host received Hold `0` and Tilt stopped.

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
- The Android Local + Remote export on Huawei rejected a different DSP
  revision with the same SHCUI. Its Gain editor accepted 0.60. One touch then
  produced peaks of 0.042 on the phone DSP and 0.0425 on the Web host. Pressing
  Home while holding released the host gate. A regular Android Motion build
  retained `MainActivity` as its launcher and the API 19 minimum.
- In a shared Web room, entering Gain 0.70 on Huawei updated the iPhone
  SE. Stepping Gain to 0.75 on the iPhone updated the Huawei display.
  Huawei's Hold updated the iPhone button and host meter, while the
  iPhone's local DSP stayed quiet. The iPhone host readout fell after
  Huawei went to the background.
- The Xcode 26.3 simulator test rejected a different oscillator
  revision with the same controls before starting audio. With the matching
  DSP, the simulator showed a local peak followed by zero on release. The
  signed iPhone SE test then recorded a native DSP peak of 0.05 from the same
  gesture that drove a 0.05 peak in the Web host DSP with the original
  sample. With the RMS sample, the updated iPhone SE measured 0.035. A Web
  stability run on the 660 Hz variant returned 0.035294–0.035400 over 25
  steady readings and dropped below 0.0001 after release. Speaker listening
  and onset timing are separate checks.
- For physical acceptance, scan a Web, Max or Server Relay QR from the opted-in
  app. Verify local play with Wi-Fi off, then check grouped input and host
  feedback with a second phone. Background the app during a gate hold and
  check the host resets that group's gate. Repeat with the camera and with a
  pasted pairing link.

Build and review template changes from this repository. A generated Xcode or
Android Studio project is a test output.
