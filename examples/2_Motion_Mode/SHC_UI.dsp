declare name "SHC_UI";
declare version "5.1.1";
declare author "Allen - LiSiLoG";
declare license "BSD";
import("stdfaust.lib");

// Based on examples/SHC_UI.FaustPiece v4.0. Display test, intentionally silent.
// OSC aliases follow v4: omitted ranges mean normalized 0..1.
// Raw motion and discrete selections declare explicit native OSC ranges.
// SHCUI: TAB TYPE X Y W H R G B A. Coordinates are percentages.
b1 = button("Hold 1[SHCUI:03_Buttons button 3 4 45 20 80 160 220 180][osc:/button01]");
b2 = button("Hold 2[SHCUI:03_Buttons button 52 4 45 20 220 120 80 180][osc:/button02]");
b3 = button("Hold 3[SHCUI:03_Buttons button 3 28 45 20 80 180 140 180][osc:/button03]");
b4 = button("Hold 4[SHCUI:03_Buttons button 52 28 45 20 180 120 200 180][osc:/button04]");
t1 = checkbox("Toggle 1[SHCUI:03_Buttons checkbox 3 52 45 20 80 160 220 180][osc:/toggle01]");
t2 = checkbox("Toggle 2[SHCUI:03_Buttons checkbox 52 52 45 20 220 120 80 180][osc:/toggle02]");
t3 = checkbox("Toggle 3[SHCUI:03_Buttons checkbox 3 76 45 20 80 180 140 180][osc:/toggle03]");
t4 = checkbox("Toggle 4[SHCUI:03_Buttons checkbox 52 76 45 20 180 120 200 180][osc:/toggle04]");

h1 = hslider("Horizontal[SHCUI:02_Sliders hslider 3 4 94 18 80 160 220 180][unit:%][osc:/hslider01]",50,0,100,1);
h2 = hslider("Bipolar[SHCUI:02_Sliders hslider 3 26 94 18 220 120 80 180][osc:/hslider02]",0,-1,1,0.01);
v1 = vslider("Vertical[SHCUI:02_Sliders vslider 3 50 44 46 80 160 220 180][osc:/vslider01]",0.5,0,1,0.01);
v2 = vslider("Gain[SHCUI:02_Sliders vslider 53 50 44 46 80 180 140 180][unit:dB][osc:/vslider02]",-30,-60,0,0.5);

px = hslider("SHC_Pad_X[osc:/screenx]",0,0,1,0.001);
py = hslider("SHC_Pad_Y[osc:/screeny]",0,0,1,0.001);
pg = checkbox("SHC_Pad[SHCUI:01_Pad pad 3 4 94 68 0 255 0 200][osc:/touchgate]");
pxm = px : hbargraph("X[SHCUI:01_Pad hbargraph 3 76 94 9 80 160 220 255][style:numerical][osc:/screenxMeter]",0,1);
pym = py : hbargraph("Y[SHCUI:01_Pad hbargraph 3 88 94 9 80 180 140 255][style:numerical][osc:/screenyMeter]",0,1);
p1x = hslider("Pad1_X[osc:/pad01x]",0,0,1,0.001);
p1y = hslider("Pad1_Y[osc:/pad01y]",0,0,1,0.001);
p1 = checkbox("Pad1[SHCUI:04_Pads pad 3 4 45 44 80 160 220 180][osc:/pad01]");
p2x = hslider("Pad2_X[osc:/pad02x]",0,0,1,0.001);
p2y = hslider("Pad2_Y[osc:/pad02y]",0,0,1,0.001);
p2 = checkbox("Pad2[SHCUI:04_Pads pad 52 4 45 44 220 120 80 180][osc:/pad02]");
p3x = hslider("Pad3_X[osc:/pad03x]",0,0,1,0.001);
p3y = hslider("Pad3_Y[osc:/pad03y]",0,0,1,0.001);
p3 = checkbox("Pad3[SHCUI:04_Pads pad 3 52 45 44 80 180 140 180][osc:/pad03]");
p4x = hslider("Pad4_X[osc:/pad04x]",0,0,1,0.001);
p4y = hslider("Pad4_Y[osc:/pad04y]",0,0,1,0.001);
p4 = checkbox("Pad4[SHCUI:04_Pads pad 52 52 45 44 180 120 200 180][osc:/pad04]");

num1 = nentry("Level[SHCUI:05_Entry nentry 3 5 94 25 80 160 220 180][unit:dB][osc:/entry01]",-30,-60,0,0.5);
num2 = nentry("Frequency[SHCUI:05_Entry nentry 3 37 94 25 220 120 80 180][unit:Hz][osc:/entry02]",440,80,1200,1);
num3 = nentry("Fine value[SHCUI:05_Entry nentry 3 69 94 25 80 180 140 180][osc:/entry03]",0,-1,1,0.001);
k1 = hslider("Horizontal knob[SHCUI:06_Knobs hslider 3 5 44 42 80 160 220 180][style:knob][osc:/knob01]",0.5,0,1,0.01);
k2 = vslider("Vertical knob[SHCUI:06_Knobs vslider 53 5 44 42 220 120 80 180][style:knob][osc:/knob02]",0,-1,1,0.01);
k3 = nentry("Entry knob[SHCUI:06_Knobs nentry 3 54 94 40 80 180 140 180][style:knob][unit:dB][osc:/knob03]",-30,-60,0,0.5);

menu1 = hslider("Waveform[SHCUI:07_Menu hslider 3 5 94 25 80 160 220 180][style:menu{'Sine':0;'Triangle':2;'Saw':5}][osc:/menu01 0 5]",0,0,5,1);
menu2 = vslider("Dynamics[SHCUI:07_Menu vslider 3 37 94 25 220 120 80 180][style:menu{'Quiet':-30;'Medium':-18;'Loud':-6}][unit:dB][osc:/menu02 -30 -6]",-18,-30,-6,0.5);
menu3 = nentry("Articulation[SHCUI:07_Menu nentry 3 69 94 25 80 180 140 180][style:menu{'Legato':0;'Staccato':3;'An intentionally long option label for wrapping':7}][osc:/menu03 0 7]",0,0,7,1);
r1 = hslider("Horizontal radio[SHCUI:08_Radio hslider 3 5 94 35 80 160 220 180][style:radio{'Low':-2;'Mid':0;'High':3}][osc:/radio01 -2 3]",0,-2,3,1);
r2 = vslider("Vertical radio[SHCUI:08_Radio vslider 3 47 94 48 80 180 140 180][style:radio{'Dry':0;'Delay':2;'Reverb':5;'Delay and Reverb':8}][osc:/radio02 0 8]",0,0,8,1);

sweep = (os.osc(0.15)+1)*0.5;
hm = sweep : hbargraph("Gradient H[SHCUI:09_Meters hbargraph 3 4 94 12 80 160 220 255][osc:/meterH]",0,1);
lm = sweep : hbargraph("LED H[SHCUI:09_Meters hbargraph 44 20 12 12 80 160 220 255][style:led][osc:/ledH]",0,1);
nm = (sweep*66-60) : hbargraph("Numerical H[SHCUI:09_Meters hbargraph 3 36 94 12 80 160 220 255][style:numerical][unit:dB][osc:/numericalH]",-60,6);
vm = sweep : vbargraph("Gradient V[SHCUI:09_Meters vbargraph 3 54 28 42 80 160 220 255][osc:/meterV]",0,1);
vled = sweep : vbargraph("LED V[SHCUI:09_Meters vbargraph 36 61 28 28 80 160 220 255][style:led][osc:/ledV]",0,1);
vn = (sweep*100) : vbargraph("Numerical V[SHCUI:09_Meters vbargraph 69 54 28 42 80 160 220 255][style:numerical][unit:%][osc:/numericalV]",0,100);

myraw = hslider("MYzraw[motion:MYzraw][SHCUI:10_Motion hbargraph 3 4 94 12 80 160 220 255][osc:/Myraw -1 1]",0,-1,1,0.001);
myneg = hslider("MYzneg[motion:MYzneg][SHCUI:10_Motion hbargraph 3 20 94 12 80 180 140 255][osc:/Myneg]",0,0,1,0.001);
mypos = hslider("MYzpos[motion:MYzpos][SHCUI:10_Motion hbargraph 3 36 94 12 220 120 80 255][osc:/Mypos]",0,0,1,0.001);
mxraw = hslider("MXzraw[motion:MXzraw][SHCUI:10_Motion vbargraph 3 54 27 28 80 160 220 255][osc:/Mxraw -1 1]",0,-1,1,0.001);
mxneg = hslider("MXzneg[motion:MXzneg][SHCUI:10_Motion vbargraph 36 54 27 28 80 180 140 255][osc:/Mxneg]",0,0,1,0.001);
mxpos = hslider("MXzpos[motion:MXzpos][SHCUI:10_Motion vbargraph 69 54 28 28 220 120 80 255][osc:/Mxpos]",0,0,1,0.001);
ref = button("Reference[SHCUI:10_Motion setRef 3 86 94 11 160 160 160 255][osc:/setRef]");

micgain = vslider("Mic gain[SHCUI:11_Mic vslider 3 5 42 90 80 160 220 255][osc:/micVolume]",1,0,10,0.01);
micmeter = _ * micgain : abs : an.amp_follower_ud(0.01,0.2) : max(0.000001) : ba.linear2db
 : vbargraph("Mic level[SHCUI:11_Mic vbargraph 53 5 44 90 80 180 140 255][unit:dB][osc:/micVumeter]",-60,6);

cue = nentry("cue [SHCUI:12_Cue trigCue 3 4 45 23 80 160 220 180][touchCueManager:{0:'Start';1:'Scene A';2:'Scene B';3:'End'}][osc:/cue 0 3]",0,0,3,1);
next = button("Next[SHCUI:12_Cue nextCue 52 4 45 23 80 180 140 180][osc:/nextCue]");
prev = button("Previous[SHCUI:12_Cue prevCue 3 33 45 23 220 120 80 180][osc:/prevCue]");
reset = button("Reset[SHCUI:12_Cue initCue 52 33 45 23 160 160 160 180][osc:/initCue]");
counter = nentry("Counter[SHCUI:12_Cue trigCounter 3 62 94 20 180 120 200 180][osc:/counter 0 4]",0,0,4,1);
cuemeter = cue : hbargraph("Cue value[SHCUI:12_Cue hbargraph 3 87 94 10 80 160 220 180][style:numerical][osc:/cueMeter 0 3]",0,3);

//left = vgroup("Left",hslider("Shared label[SHCUI:13_Labels hslider 3 5 94 24 80 160 220 180]",0.25,0,1,0.01));
//right = vgroup("Right",nentry("Shared label[SHCUI:13_Labels hslider 3 37 94 24 220 120 80 180]",0.75,0,1,0.01));
//unicode = hslider("Niveau / 麦克风[SHCUI:13_Labels hslider 3 69 94 24 80 180 140 180][unit:dBFS]",-30,-60,0,0.5);

controls = b1+b2+b3+b4+t1+t2+t3+t4+h1+h2+v1+v2
 +pg+pxm+pym+p1+p1x+p1y+p2+p2x+p2y+p3+p3x+p3y+p4+p4x+p4y
 +num1+num2+num3+k1+k2+k3+menu1+menu2+menu3+r1+r2+hm+lm+nm+vm+vled+vn
 +myraw+myneg+mypos+mxraw+mxneg+mxpos+ref+cue+next+prev+reset+counter+cuemeter;//+left+right+unicode;
// Input drives only the mic meter. No input or oscillator reaches audio output.
process = _ : micmeter : attach(0, _ + controls);
