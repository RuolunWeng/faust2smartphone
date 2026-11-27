declare name "SHCUI V1 and Motion regression";

entry = nentry("Level [SHCUI:Inputs nentry 0 0 50 33 130 175 240 255][unit:dB]", -30, -60, 0, 0.5);
knob = hslider("Gain [SHCUI:Inputs hslider 50 0 50 33 240 100 60 255][style:knob][unit:dB]", -12, -24, 0, 0.25);
menu = nentry("Mode [SHCUI:Inputs nentry 0 33 50 33 120 210 145 255][style:menu{'Dry':0;'Drive':2;'Wide':5}]", 2, 0, 5, 1);
radio = hslider("Route [SHCUI:Inputs hslider 0 66 100 34 110 190 250 255][style:radio{'A':0;'B':2;'C':5}]", 0, 0, 5, 1);
fallback = hslider("Invalid menu [SHCUI:Inputs hslider 50 33 50 33 140 140 140 255][style:menu{'Bad':8}]", 0, 0, 5, 1);
meter = hbargraph("Level [SHCUI:Meters hbargraph 0 0 60 50 100 190 155 255][style:numerical][unit:dB]", -60, 0);
led = vbargraph("Signal [SHCUI:Meters vbargraph 60 0 40 50 220 100 70 255][style:led]", 0, 1);
legacy = hbargraph("Legacy [SHCUI:Meters hbargraph 0 50 100 50 110 210 170 255]", 0, 1);
pulse = button("Momentary [SHCUI:Touch button 0 0 50 80 140 240 140 255]");
pad = checkbox("Pad [SHCUI:Touch pad 50 0 50 80 100 220 180 255]");
padX = hslider("Pad_X", 0, 0, 1, 0.001);
padY = hslider("Pad_Y", 0, 0, 1, 0.001);
counter = nentry("Counter [SHCUI:Counter trigCounter 0 0 100 100 200 220 120 255]", 0, 0, 3, 1);
cue = nentry("cue [SHCUI:Cue trigCue 0 0 100 50 220 160 120 255][touchCueManager:{0:'Init';2:'Play'}]", 0, 0, 2, 1);
next = button("Next [SHCUI:Cue nextCue 0 50 50 50 130 190 240 255]");
initCue = button("Reset Cue [SHCUI:Cue initCue 50 50 50 50 150 230 160 255]");
ref = button("Set reference [SHCUI:Motion setRef 0 0 100 25 160 180 240 255]");
gateMeter = hbargraph("Gate [SHCUI:Touch hbargraph 0 80 100 20 140 190 240 255][style:numerical]", 0, 2);
clipped = checkbox("Clipped [SHCUI:Bounds checkbox 80 80 50 50 240 160 110 255]");
outside = checkbox("Outside [SHCUI:Bounds checkbox 100 0 20 20 240 110 110 255]");
yaw = hslider("yaw", 0, -4, 4, 0.001);
pitch = hslider("pitch", 0, -4, 4, 0.001);
roll = hslider("roll", 0, -4, 4, 0.001);
qw = hslider("quaternionw", 1, -1, 1, 0.001);
ax = hslider("useraccx", 0, -4, 4, 0.001);
motionValues = (yaw : hbargraph("Yaw [SHCUI:Motion hbargraph 0 25 50 25 110 200 240 255][style:numerical][unit:rad]", -4, 4))
             + (pitch : hbargraph("Pitch [SHCUI:Motion hbargraph 50 25 50 25 110 200 240 255][style:numerical][unit:rad]", -4, 4))
             + (roll : hbargraph("Roll [SHCUI:Motion hbargraph 0 50 50 25 110 200 240 255][style:numerical][unit:rad]", -4, 4))
             + (qw : hbargraph("Quaternion W [SHCUI:Motion hbargraph 50 50 50 25 110 200 240 255][style:numerical]", -1, 1))
             + (ax : hbargraph("User acceleration X [SHCUI:Motion hbargraph 0 75 100 25 110 200 240 255][style:numerical][unit:g]", -4, 4))
             + hslider("quaternionx", 0, -1, 1, 0.001)
             + hslider("quaterniony", 0, -1, 1, 0.001)
             + hslider("quaternionz", 0, -1, 1, 0.001)
             + hslider("useraccy", 0, -4, 4, 0.001)
             + hslider("useraccz", 0, -4, 4, 0.001)
             + hslider("tilt[motion:ixp]", 0, 0, 1, 0.001);
inputLevel = vgroup("Input controls", entry);
process = attach(0, (inputLevel : vgroup("Output displays", meter))
                  + (0.5 : led) + (0.25 : legacy)
                  + inputLevel + knob + menu + radio + fallback
                  + ((pulse + pad) : gateMeter) + padX + padY + counter + cue + next + initCue
                  + ref + clipped + outside + motionValues);
