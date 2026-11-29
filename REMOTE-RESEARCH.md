# Faust Remote in standalone Motion apps

The first implementation target is the `-iosmotion` template. Its generated
app already contains the instrument's native DSP, SHCUI, OSC and Core Motion.
Remote pairing will be an explicit option in the Motion export. A regular
export continues to launch the instrument directly.

## Template integration

- Put the Remote Only session in a separate native screen. On iOS,
  `ViewController.mm` activates the audio session, creates and starts both DSP
  instances, and loads OSC settings and presets. Route to the Remote Only screen
  before entering that initialization. Read the remote JSON and use the template
  SHCUI controls for a button, a numeric control and a meter in the first pass.
- Scan the official Relay pairing QR and join over WSS with system TLS trust.
  Build the remote controls from the host metadata and use complete Faust
  parameter addresses. Release momentary controls on touch cancellation,
  leaving the screen and backgrounding. Check host-side release after an
  unclean disconnect.
- Add Local + Remote after Remote Only passes. Use the existing standalone DSP
  and require a common instrument revision before forwarding mapped, authorized
  controls to the host. Keep incoming meter and parameter feedback from
  generating another outgoing write. Use the existing motion mapping once
  and forward its mapped parameter only for the assigned group.
- Port the session and SHCUI adapter to `-androidmotion` next. The template's
  `MainActivity` already manages sensors and its local DSP lifecycle.
  Validate the separate Remote Only screen and its teardown on an actual phone
  before adding Local + Remote.

## Baseline and acceptance

- The installed 1.1 generator matched the tracked `install/faust2smartphone`
  script. It generated an Xcode project from a two-group DSP with a button,
  gain slider and meter per group. Xcode 26.3 built the unmodified generated
  `FaustAPI` Debug target for the generic iOS Simulator with signing disabled.
- `python3 tests/verify_motion_policies.py` passed 165 shared Motion cases for
  the Java and Objective-C++ templates.
- For the first Remote export, verify that a standard export still works
  offline. Then scan a Web, Max or Server Relay QR in the opted-in app, operate
  its controls, verify host feedback and disconnect while holding a gate.
  Test a second controller assigned to a different group. Repeat on a
  supported iPhone, including return from the background.

Build and review template changes from this repository. A generated Xcode or
Android Studio project is a test output.
