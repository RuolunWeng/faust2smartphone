# faust2smartphone

**faust2smartphone** is an open-source toolkit for generating interactive
mobile musical applications from Faust DSP code. It connects Faust with native
iOS and Android projects, mobile sensors, gesture-to-sound interaction, OSC,
custom performance interfaces, cue systems, and real-time audio processing.

The project began in 2017 through research on mobile musical instruments and
the Smart Hand Computer (SHC) framework. It is intended for composers,
performers, researchers, students, and developers who want to turn Faust DSP
programs into editable, sensor-enabled mobile applications.

## Project status

faust2smartphone is an actively maintained, long-running research and
open-source development project. Maintenance follows changes in Faust, iOS,
Android, native audio APIs, sensor interfaces, and mobile build toolchains.

The Remote release candidate is **1.201**. It includes SHCUI V1 on Android and iOS
Motion, with common control, canvas, and motion-reference behavior. The iOS
Motion template supports iOS 15 and later. Both Motion templates support
USB and BLE MIDI devices with `-midi`, including simultaneous OSC.

This is a mixed-license repository: original faust2smartphone code is covered
by the root BSD 3-Clause License, while Faust/GRAME and other third-party or
jointly authored components retain their own terms. See [License](#license) and
[Third-Party Notices](THIRD_PARTY_NOTICES.md).

## Relationship to Faust

faust2smartphone is built on the
[Faust](https://github.com/grame-cncm/faust) ecosystem developed by GRAME-CNCM
and contributors. Faust provides the DSP language, compiler infrastructure,
architecture files, audio APIs, and supporting libraries used by the project.

faust2smartphone extends that ecosystem toward complete mobile musical
interaction through application-generation workflows, mobile templates,
motion and sensor integration, SHC-oriented controls, OSC support, cue systems,
and platform-specific project structures.

Some files are derived from, adapted from, or distributed with Faust
components. Their original copyright and license notices are preserved.

## Installation

### -Make sure you have already installed FAUST first
Check [Faust Quick Start](https://faust.grame.fr/doc/manual/index.html#quick-start) for the language usage,
and follow the installation instruction on its [Github](https://github.com/grame-cncm/faust)

### -Get faust2smartphone from GitHub
`   git clone https://github.com/RuolunWeng/faust2smartphone.git`
 
### -Install all the sources
`   cd install`

`   sudo make install`

Run `faust2smartphone -v` to verify that the installed version is `1.201`.

### Independent Remote host preview

With a compatible Remote tools payload, install the standalone host tools
alongside the generator. The payload must include the host scripts, their
locked Node dependencies, and either its Faust compiler or a compatible Faust
on PATH. The repository by itself does not contain that payload.

```sh
cd install
make install PREFIX="$HOME/.local" REMOTE_TOOLS=/path/to/remote-tools
export PATH="$HOME/.local/bin:$PATH"
```

The CLI finds the installed tools without a checkout-specific path. From your
project directory, prepare a pair and start the saved host:

```sh
faust2smartphone -remotehost create --hostkind web --dsp MyInstrument.dsp --project MyInstrument-Web
faust2smartphone -remotehost run MyInstrument-Web
# Use the original DSP and same installed toolchain for each app.
mkdir MyInstrument-iOS MyInstrument-Android
(cd MyInstrument-iOS && faust2smartphone -iosmotion -remoteonly /path/to/MyInstrument.dsp)
(cd MyInstrument-Android && faust2smartphone -androidmotion -remoteonly -oscall /path/to/MyInstrument.dsp)
```

`--hostkind` accepts `server` (default), `web`, `max`, and `live`. The old
`--kind` spelling is accepted during creation. If both specify different types,
creation fails. Running uses the saved type. Use `--host LAN_IP` with `run` to
select an interface for the phone, and use a new project directory for each
creation. Running a paired project opens the appropriate local host or pairing
page and ends the room when you stop the Terminal command. Max and Live still
require the corresponding native software and dependencies. This preview
requires Node, Python, and the certificate tools supplied or documented by the
payload. `FAUST2SMARTPHONE_REMOTE_TOOLS` can point to a compatible development payload.
With host tools installed, Remote Motion exports prepare an unstamped DSP
and its supported relative libraries in a temporary directory. Continue using
the same source filename (the default Piece name) and toolchain when preparing
each host. Without host tools, the existing Other instrument export and
explicitly prepared matching DSPs still work.



## How To Use

**Open your terminal, cd to the folder you work, tap "faust2smartphone -help" to know more.**

### 1) For Simple Project
`       faust2smartphone -ios/-android toto.dsp`

In Xcode or Android Studio project, DspFaust is added, create your own interface. 

**Please check the exmaple code in examples/1_Simple_Mode**
********
********

### 2) For Motion lib support Project
`       faust2smartphone -iosmotion/-androidmotion toto.dsp`

The Motion templates have an experimental native pairing option:

```sh
faust2smartphone -iosmotion -remoteonly toto.dsp
faust2smartphone -androidmotion -remoteonly toto.dsp
```

Open the generated Xcode or Android Studio project and run it. Select **Remote Only**, then
**Scan QR**, or paste the host's HTTPS Faust Remote Relay pairing link.
Choose local play from the launch screen to run the
bundled instrument. See [the Remote Only guide](REMOTE-RESEARCH.md) for
host requirements and the supported SHCUI controls.

In Xcode or Android Studio project, DspFaust and DspFaustMotion is added, create your own interface or use the default. 
(Like this mode is specially designed for projet [Smart Hand Computer](https://www.lisilog.com/en/shc-2/), so the CueManager interface is ready to call by -cuemanager)

*Motion.lib created by Christophe Lebreton*

>
    
    // Of cause you could always call accelerometer/gyroscope in UI with traditional Faust syndax:

        parameter = nentry("UIparamName [acc/gro: a b c d e]",def,min,max,step);

    // And you could call mobile device attitude sensor value:
    // [yaw, raw, pitch, quaternionw, quaternionx, quaterniony, quaternionz]

        parameter = nentry("yaw",def,min,max,step);

    // Or if you want use the methode in Motion.lib with the syndax

        parameter = nentry("UIparamName [motion: descriptorName]",def,min,max,step);

    // If you want show some parameters in the UI, declare showName in the metada

        parameter = nentry("UIparamName [showName: paramName]",def,min,max,step);

>
**Here is motion descriptor list you can call in you code:**  
>

    //============= ACCELEROMETER SHOCK TRIGGER ===============
	// setting of user sensibility to trig with a antirebond
    // s->shock, p->positive axe, n->nagative axe
    - 
        + sxp syp szp
        + sxn syn szn
    //============= INCLINOMETER ===============
    // simple inclinometer for one axe as vector compared to gravity
    // i->inclinometer, p->positive axe, n->nagative axe
    - 
        + ixp iyp izp
        + ixn iyn izn
        + ixpn iypn izpn
    //============= ACCELERATION ===============
    // a->acceleration, p->positive axe, n->nagative axe, with gravity removed
	// totalaccel does not depends on specific acceleration, only the quantity of global acceleration create a modulation
    - 
        + axp ayp azp
        + axn ayn azn
        + axpn aypn azpn
        + totalaccel
    //============= GYROSCOPES ===============
    // g->gyroscope, p->positive axe, n->nagative axe
    // totalgyro does not depends on specific orientation, only the quantity of global orientation create a modulation
    - 
        + gxp gyp gzp
        + gxn gyn gzn
        + gxpn gypn gzpn
        + totalgyro
	//=======================================
	// TREATMENT FOR ROTATION MATRIX 
	//=======================================
    // Calculation of distance for one axe as vector (X Y Z) compared to another axe (x y z)
    // M->Rotation Matrix; raw->full axe, normalised from -1 to 1; pos->positive axe; neg->nagative axe
    - 
        + MXzraw MXzpos MXzneg
        + MYzraw MYzpos MYzneg
        + MZzraw MZzpos MZzneg
    //  ... ...

>

In your .dsp file, declare motion controller you need, like:
```      
***************************
** simple motion support **
***************************

// Active Motion controller

titi = hslider("titi[motion:ixp]",0,0,1,0.01);

toto = hslider("toto[motion:totalgyro]",0,0,1,0.01);

tata = hslider("tata[motion:MXzneg]",0,0,1,0.01);

**********************************
** motion support + cue manager **
**********************************

// Active Cue

cue = nentry("cue",0,0,3,1);

// Active Touch Screen

touchGate = checkbox("touchgate");

// Active Touch Pad X,Y

touchX = hslider("screenx",0,0,1,0.01);

touchY = hslider("screeny",0,0,1,0.01);
        
```
==NEW==

**[SHCUI] interface support in iOS Motion Mode && Android Motion Mode**

In your FAUST .dsp file, declare [SHCUI] interface you need in metadata, which will positioned in the screen. [SHCUI] interface's types have normal types and special funtions:


###### [SHCUI] metadata format:
```
[SHCUI:TabTitle Types X Y W H R G B A]
```
***TabTitle***
=> [SHCUI] could be put in several tabs or the same tab if they have the same title name

***X Y W H R G B A***
=> [SHCUI] frame Coordination X/Y; Width/Height [in percent 0-100]
=> [SHCUI] frame Color in Red/Green/Blue/Alpha [0-255]

The tab strip scrolls horizontally when the titles need more room. Each tab has
its own canvas below the strip. A rectangle of `0 0 100 100` fills that canvas.
Rectangles that cross an edge are clipped to the canvas, and rectangles that
have no visible area are skipped.

###### [SHCUI] interface types:
//_Normal FaustUI-like types_

***"button"***
=>  touch down->1, touch up->0
```
button01 = button("B1 [SHCUI: Buttons button 0 0 50 50 0 255 0 200] [osc:/button01]");
```
***"checkbox"***
=>  touched up->1 (selected), touched up again->0 (unselected), verse versa
```
toggle02 = checkbox("T2 [SHCUI: Toggles checkbox 50 0 50 50 0 255 0 200] [osc:/toggle02]");
```
***"hslider"***
=>  touch move in the UI horizontally, scaled from MIN to MAX 
```
hslider03 = hslider("hslider03 [SHCUI: Hsliders hslider 0 50 100 25 255 255 0 200] [osc:/hslider03]",0,0,1,0.001);
```
***"vslider"***
=>  touch move in the UI vertically, scaled from MIN to MAX 
```
vslider04 = vslider("vslider04 [SHCUI: Vsliders vslider 75 0 25 100 255 255 255 200] [osc:/vslider04]",0,0,1,0.001);
```
***"hbargraph"***
=>  a vumeter horizontally, scaled from MIN to MAX 
```
hbargraph01= hslider("MYzpos [SHCUI: Hbargraphs hbargraph 0 66 100 33 255 255 0 200]",0,0,1,0.0001);
```
***"vbargraph"***
=>  a vumeter vertically, scaled from MIN to MAX 
```
vbargraph01= hslider("MXzraw [SHCUI: Vbargraphs vbargraph 0 0 33 100 0 255 255 200]",0,-1,1,0.0001);
```

//_Special FaustUI-like types_

***"trigCounter"***
=>  "button" trigger, touched up to advance a counter from MIN to MAX in loop
```
select_sample = nentry("Trig_Your_Sample [SHCUI:SmartFaust trigCounter 50 0 50 50 255 0 0 255]", 1, 1, 10, 1);
```
***"pad"***
touch Pad depending touch position
=> touch down->1 , touch up->0 (send to FaustUI which declares "pad")
=> touch move in the UI, coordination X scaled from MIN to MAX sent to FaustUI which declares ending with "_X", coordination Y scaled from MIN to MAX sent to FaustUI which declares ending with "_Y"
```
touchGate01 = checkbox("Pad1 [SHCUI: Pads pad 0 0 50 50 0 255 255 200] [osc:/pad01]");
touch01X = hslider("Pad1_X [osc:/pad01x]",0,0,1,0.001);
touch01Y = hslider("Pad1_Y [osc:/pad01y]",0,0,1,0.001);
```

//_Special Motion mode actions types_

***"trigCue"***

NOTA: an altenative way to not use original Cue Manager interface, Faust UI "/cue" must be declared to activate Cue Manager

=>  "button" trigger, touched up to trigger "goCue"
***"nextCue"***
=>  "button" trigger, touched up to trigger "nextCue"
***"prevCue"***
=>  "button" trigger, touched up to trigger "prevCue"
***"initCue"***
=>  "button" trigger, touched up to trigger "initCue"

NOTA: special metadata [touchCueManager:] could be declared in Faust UI "/cue" to map Cue Tips and Cue Orders

```
cueNum = nentry("cue [SHCUI: Cue trigCue 0 0 50 30 255 0 0 150] [touchCueManager: {0:'init'; 1:'rainGen'; 2:'windGen'; 3: 'sinusGen'}]",0,0,3,1);
trigNextCue = button("goNext [SHCUI: Cue nextCue 50 30 50 30 255 255 0 150]");
trigPrevCue = button("goPrev [SHCUI: Cue prevCue 0 30 50 30 255 255 0 150]");
trigInitCue = button("initCue [SHCUI: Cue initCue 50 0 50 30 255 255 255 150]");
```

***"setRef"***

NOTA: an altenative way to setRef of motion.lib, Faust UI "/setref_rota" need to be declared only if you want to using OSC for example

=>  "button" trigger, touched up to trigger "setRef"
```
trigsetRef = button("setref_rota[osc:/setRef][SHCUI: Master setRef 50 0 50 25 0 0 255 255]");
```

#### Android Motion MIDI

Generate a fresh project with `-midi`. For example, copy
[`shcui-midi-motion.dsp`](tests/fixtures/shcui-midi-motion.dsp) to a working
directory as `MidiMotionTest.dsp`, then run:

```sh
faust2smartphone -androidmotion -midi -oscalias MidiMotionTest.dsp
```

This template builds with Android SDK Platform 33. On Android 6.0 or later
with system MIDI support, open **Settings → MIDI Devices**. Plug in a
class-compliant USB MIDI device through OTG, or choose **Scan for BLE MIDI**
and select the external device. One connected device is used at a time.
The app uses its first available port in each direction. After unplugging
or losing the BLE connection, reopen the device picker to reconnect.

The test patch accepts MIDI notes and maps CC 7 to the **Level** slider.
Move that slider to send CC 7 back through the selected MIDI port.
`-oscall` and `-oscalias` can be used with `-midi`.

#### iOS Motion MIDI devices

Use the same test patch as on Android, then export it with MIDI and the
OSC alias enabled.

```sh
faust2smartphone -iosmotion -midi -oscalias MidiMotionTest.dsp
```

In **Settings → MIDI Devices**, the app lists the CoreMIDI inputs and outputs.
Choose **Scan for BLE MIDI** to discover and connect a Bluetooth MIDI device.
For USB MIDI with a Mac, connect the iPhone and click **Enable** on the iPhone
row in **Audio MIDI Setup → Audio Devices**. The app automatically reconnects
to available CoreMIDI ports as they change while it is running.

Test **Level** with MIDI CC 7 on channel 1 and OSC `/level`.

#### SHCUI V1 styles

faust2smartphone **1.201** generates Android and iOS Motion projects at app
version **1.201** (build **8**). Both templates support the SHCUI V1 controls
below. The iOS Motion template targets iOS 15 or later.

[SHC_UI.dsp](examples/2_Motion_Mode/SHC_UI.dsp) is the source from SHCdyna's
SHC_UI FaustPiece 5.1.1. It is a silent interface example with microphone
level monitoring. Run these commands from separate working directories with
a copy of the source in each directory.

```sh
faust2smartphone -androidmotion SHC_UI.dsp
faust2smartphone -iosmotion SHC_UI.dsp
```

Android Motion exports with `-oscall` or `-oscalias` require the Faust
`osclib` sources and headers. Re-export projects generated before 1.102
into a fresh directory to pick up the new CMake configuration. The
`-reuse` option keeps the existing project configuration.

| Metadata | SHCUI control types | Behavior |
| --- | --- | --- |
| `nentry` as the SHCUI type | `nentry` | Tap the sides to step. Tap the center to edit a signed decimal value. |
| `[style:led]`, `[style:numerical]` | `hbargraph`, `vbargraph` | Read-only LED brightness or a numerical readout. `[unit:...]` supplies the displayed unit. |
| `[style:knob]` | `hslider`, `vslider`, `nentry` | A linear knob with two-finger fine adjustment and double-tap entry. |
| `[style:menu{'Dry':0;'Drive':2;'Wide':5}]` | `hslider`, `vslider`, `nentry` | A menu whose options write their declared values. |
| `[style:radio{'A':0;'B':2;'C':5}]` | `hslider`, `vslider` | A horizontal or vertical group of choices. |

Invalid style declarations retain the base control. Labels come from the Faust
UI, while writes continue to use the complete parameter address. A canceled
button or pad gesture releases its gate. Cue and counter tips follow the
selected tab and reserve their layout space across tab switches.

The direct Motion addresses `yaw`, `pitch` and `roll` report relative
Z–Y–X Euler angles in radians. `quaternionw` through `quaternionz` report the
same reference-relative orientation. `useraccx/y/z` use device axes and units
of g, with gravity removed. The first valid sample after startup or Set
Reference establishes the reference. The platform-specific legacy
`[motion:...]` channel mapping remains available for existing patches.

The [SHCUI V1 Motion fixture](tests/fixtures/shcui-v1-motion.dsp) generates both
platform projects. On macOS, run `python3 tests/verify_motion_policies.py` with
Xcode and a JDK installed to compare geometry, style and Motion policies.

***Please check the exmaple code in examples/2_Motion_Mode***

********
********
### Pair an Android Motion Remote Only export

Build an optional export with `faust2smartphone -androidmotion -remoteonly instrument.dsp`.
Open **Remote Only**, tap **Scan QR**, and center the complete Desktop pairing
code in the rear-camera preview. A valid HTTPS pairing code opens the session;
press Cancel to return to manual link entry.

Use a host certificate the phone trusts. For a private lab CA, a generated app
can supply `app/src/debug/res/xml/remote_network_security.xml` with a domain
configuration for the exact lab host and a public CA certificate in
`app/src/debug/res/raw/`. This override applies to the debug build.

### 3) For Faust Non-audio Plugin Support Project
`       faust2smartphone -iosplugin/-androidplugin toto.dsp`

In Xcode or Android Studio project, DspFaust is added, create your own interface and plug it to your process. 
**Please check the exmaple code in examples/3_Plugin_Mode**

### 4) For Specific Functions

"-osc" for OSC support.**(Make sure you have dependecies installed)**
    
"-soundfile" for build-in soundfile support.**(Make sure you have dependecies installed)**
 
"-cuemanager" for using Cue Maneger system

"./updatecue toto" to update your cue manager.
    
### 5) Compile Application
After edit your project, compile your app for your device using the command below or launch via you IDE.

`   ./compile -ios/android toto `



## Reference

- TALK & PAPER @ International FAUST Conference ([IFC2018](http://www.ifc18.uni-mainz.de/))
    * https://www.youtube.com/watch?v=nePEYdMrcPg
    * http://www.ifc18.uni-mainz.de/papers/weng.pdf

## License

Original faust2smartphone code is distributed under the
[BSD 3-Clause License](LICENSE), except where otherwise noted.

This repository also contains, adapts, generates, or interfaces with
third-party and jointly authored components, including Faust/GRAME code,
libsndfile, OSC-related libraries, motion.lib, generated bindings, platform
templates, and runtime libraries. Those components remain subject to their own
licenses and copyright notices.

When an individual file contains its own notice, that file-level notice takes
precedence over the repository-level license. See
[THIRD_PARTY_NOTICES.md](THIRD_PARTY_NOTICES.md) for details.
