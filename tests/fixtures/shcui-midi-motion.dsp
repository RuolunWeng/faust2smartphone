import("stdfaust.lib");

declare name "SHC MIDI Motion";
declare options "[midi:on][nvoices:4]";

freq = hslider("freq", 440, 20, 20000, 1);
gain = hslider("gain", 0.2, 0, 1, 0.001);
gate = button("gate");
level = hslider("Level[SHCUI:MIDI hslider 5 10 90 20 80 160 220 180][midi:ctrl 7][osc:/level]",
                0.25, 0, 1, 0.001);

process = os.osc(freq) * gain * level * (gate : si.smoo) * 0.15 <: _,_;
