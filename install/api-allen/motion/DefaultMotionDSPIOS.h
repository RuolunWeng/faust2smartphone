// The bundled motion_v7d DSP class. Faust injects it into the current architecture.
// Keep the canonical mydsp identifier so Faust can rename it with -cn.
/* ------------------------------------------------------------
name: "Faust Motion Library [Motion+RotationMatrix]"
version: "0.7d"
Code generated with Faust 2.75.8 (https://faust.grame.fr)
Compilation options: -a /usr/local/share/faust/api-allen/motion/DspFaustMotion.cpp -lang cpp -i -ct 1 -cn mydsp -es 1 -mcd 16 -mdd 1024 -mdy 33 -single -ftz 0
------------------------------------------------------------ */

#ifndef FAUSTFLOAT
#define FAUSTFLOAT float
#endif

#include <algorithm>
#include <cmath>
#include <cstdint>
#include <math.h>

#ifndef FAUSTCLASS
#define FAUSTCLASS mydsp
#endif

#ifdef __APPLE__
#define exp10f __exp10f
#define exp10 __exp10
#endif

#if defined(_WIN32)
#define RESTRICT __restrict
#else
#define RESTRICT __restrict__
#endif

static float mydsp_faustpower2_f(float value) {
	return value * value;
}

class mydsp : public dsp {

 private:

	FAUSTFLOAT fCheckbox0;
	int fSampleRate;
	float fConst0;
	float fConst1;
	FAUSTFLOAT fHslider0;
	FAUSTFLOAT fHslider1;
	float fVec0[2];
	float fRec3[2];
	FAUSTFLOAT fHslider2;
	int iTempPerm0;
	int iVec1[2];
	int iTempPerm1;
	int iRec2[2];
	int iTempPerm2;
	float fConst2;
	float fRec4[2];
	FAUSTFLOAT fHslider3;
	int iTempPerm3;
	int iRec0[2];
	float fTempPerm4;
	FAUSTFLOAT fCheckbox1;
	FAUSTFLOAT fHslider4;
	float fVec2[2];
	float fRec8[2];
	int iTempPerm5;
	int iVec3[2];
	int iTempPerm6;
	int iRec7[2];
	int iTempPerm7;
	float fRec9[2];
	int iTempPerm8;
	int iRec5[2];
	float fTempPerm9;
	FAUSTFLOAT fCheckbox2;
	FAUSTFLOAT fHslider5;
	float fVec4[2];
	float fRec13[2];
	int iTempPerm10;
	int iVec5[2];
	int iTempPerm11;
	int iRec12[2];
	int iTempPerm12;
	float fRec14[2];
	int iTempPerm13;
	int iRec10[2];
	float fTempPerm14;
	FAUSTFLOAT fCheckbox3;
	FAUSTFLOAT fHslider6;
	float fVec6[2];
	float fRec18[2];
	int iTempPerm15;
	int iVec7[2];
	int iTempPerm16;
	int iRec17[2];
	int iTempPerm17;
	float fRec19[2];
	int iTempPerm18;
	int iRec15[2];
	float fTempPerm19;
	FAUSTFLOAT fCheckbox4;
	FAUSTFLOAT fHslider7;
	float fVec8[2];
	float fRec23[2];
	int iTempPerm20;
	int iVec9[2];
	int iTempPerm21;
	int iRec22[2];
	int iTempPerm22;
	float fRec24[2];
	int iTempPerm23;
	int iRec20[2];
	float fTempPerm24;
	FAUSTFLOAT fCheckbox5;
	FAUSTFLOAT fHslider8;
	float fVec10[2];
	float fRec28[2];
	int iTempPerm25;
	int iVec11[2];
	int iTempPerm26;
	int iRec27[2];
	int iTempPerm27;
	float fRec29[2];
	int iTempPerm28;
	int iRec25[2];
	float fTempPerm29;
	FAUSTFLOAT fCheckbox6;
	FAUSTFLOAT fCheckbox7;
	FAUSTFLOAT fCheckbox8;
	FAUSTFLOAT fHslider9;
	FAUSTFLOAT fHslider10;
	float fVec12[2];
	float fRec30[2];
	float fTempPerm30;
	float fTempPerm31;
	FAUSTFLOAT fCheckbox9;
	FAUSTFLOAT fCheckbox10;
	FAUSTFLOAT fCheckbox11;
	FAUSTFLOAT fHslider11;
	float fVec13[2];
	float fRec31[2];
	float fTempPerm32;
	float fTempPerm33;
	FAUSTFLOAT fCheckbox12;
	FAUSTFLOAT fCheckbox13;
	FAUSTFLOAT fCheckbox14;
	FAUSTFLOAT fHslider12;
	float fVec14[2];
	float fRec32[2];
	float fTempPerm34;
	float fTempPerm35;
	FAUSTFLOAT fCheckbox15;
	FAUSTFLOAT fHslider13;
	float fVec15[2];
	float fRec33[2];
	float fTempPerm36;
	float fTempPerm37;
	FAUSTFLOAT fCheckbox16;
	FAUSTFLOAT fHslider14;
	float fVec16[2];
	float fRec34[2];
	float fTempPerm38;
	float fTempPerm39;
	FAUSTFLOAT fCheckbox17;
	FAUSTFLOAT fHslider15;
	float fVec17[2];
	float fRec35[2];
	float fTempPerm40;
	float fTempPerm41;
	FAUSTFLOAT fCheckbox18;
	FAUSTFLOAT fHslider16;
	FAUSTFLOAT fHslider17;
	float fVec18[2];
	float fRec36[2];
	float fTempPerm42;
	FAUSTFLOAT fCheckbox19;
	FAUSTFLOAT fHslider18;
	float fVec19[2];
	float fRec37[2];
	float fTempPerm43;
	FAUSTFLOAT fCheckbox20;
	FAUSTFLOAT fHslider19;
	float fVec20[2];
	float fRec38[2];
	float fTempPerm44;
	FAUSTFLOAT fCheckbox21;
	FAUSTFLOAT fHslider20;
	float fVec21[2];
	float fRec39[2];
	float fTempPerm45;
	FAUSTFLOAT fCheckbox22;
	FAUSTFLOAT fHslider21;
	float fVec22[2];
	float fRec40[2];
	float fTempPerm46;
	FAUSTFLOAT fCheckbox23;
	FAUSTFLOAT fHslider22;
	float fVec23[2];
	float fRec41[2];
	float fTempPerm47;
	FAUSTFLOAT fCheckbox24;
	FAUSTFLOAT fHslider23;
	FAUSTFLOAT fCheckbox25;
	FAUSTFLOAT fCheckbox26;
	FAUSTFLOAT fCheckbox27;
	float fConst3;
	float fConst4;
	FAUSTFLOAT fHslider24;
	float fVec24[2];
	float fConst5;
	float fRec43[2];
	FAUSTFLOAT fHslider25;
	float fTempPerm48;
	FAUSTFLOAT fHslider26;
	FAUSTFLOAT fHslider27;
	float fTempPerm49;
	float fRec42[2];
	float fTempPerm50;
	FAUSTFLOAT fCheckbox28;
	FAUSTFLOAT fCheckbox29;
	FAUSTFLOAT fCheckbox30;
	FAUSTFLOAT fHslider28;
	float fVec25[2];
	float fRec45[2];
	float fTempPerm51;
	float fTempPerm52;
	float fRec44[2];
	float fTempPerm53;
	FAUSTFLOAT fCheckbox31;
	FAUSTFLOAT fCheckbox32;
	FAUSTFLOAT fCheckbox33;
	FAUSTFLOAT fHslider29;
	float fVec26[2];
	float fRec47[2];
	float fTempPerm54;
	float fTempPerm55;
	float fRec46[2];
	float fTempPerm56;
	float fTempPerm57;
	float fTempPerm58;
	float fRec48[2];
	float fTempPerm59;
	float fTempPerm60;
	float fTempPerm61;
	float fRec49[2];
	float fTempPerm62;
	float fTempPerm63;
	float fTempPerm64;
	float fRec50[2];
	float fTempPerm65;
	float fTempPerm66;
	float fTempPerm67;
	float fRec51[2];
	float fTempPerm68;
	float fTempPerm69;
	float fTempPerm70;
	float fRec52[2];
	float fTempPerm71;
	float fTempPerm72;
	float fTempPerm73;
	float fRec53[2];
	float fTempPerm74;
	float fTempPerm75;
	float fTempPerm76;
	float fRec54[2];
	float fTempPerm77;
	FAUSTFLOAT fCheckbox34;
	FAUSTFLOAT fHslider30;
	FAUSTFLOAT fCheckbox35;
	FAUSTFLOAT fCheckbox36;
	FAUSTFLOAT fCheckbox37;
	FAUSTFLOAT fCheckbox38;
	float fConst6;
	FAUSTFLOAT fHslider31;
	float fConst7;
	float fRec56[2];
	FAUSTFLOAT fHslider32;
	float fTempPerm78;
	FAUSTFLOAT fHslider33;
	FAUSTFLOAT fHslider34;
	float fTempPerm79;
	float fRec55[2];
	float fTempPerm80;
	FAUSTFLOAT fCheckbox39;
	FAUSTFLOAT fCheckbox40;
	FAUSTFLOAT fCheckbox41;
	FAUSTFLOAT fHslider35;
	float fRec58[2];
	float fTempPerm81;
	float fTempPerm82;
	float fRec57[2];
	float fTempPerm83;
	FAUSTFLOAT fCheckbox42;
	FAUSTFLOAT fCheckbox43;
	FAUSTFLOAT fCheckbox44;
	FAUSTFLOAT fHslider36;
	float fRec60[2];
	float fTempPerm84;
	float fTempPerm85;
	float fRec59[2];
	float fTempPerm86;
	float fTempPerm87;
	float fTempPerm88;
	float fRec61[2];
	float fTempPerm89;
	float fTempPerm90;
	float fTempPerm91;
	float fRec62[2];
	float fTempPerm92;
	float fTempPerm93;
	float fTempPerm94;
	float fRec63[2];
	float fTempPerm95;
	float fTempPerm96;
	float fTempPerm97;
	float fRec64[2];
	float fTempPerm98;
	float fTempPerm99;
	float fTempPerm100;
	float fRec65[2];
	float fTempPerm101;
	float fTempPerm102;
	float fTempPerm103;
	float fRec66[2];
	float fTempPerm104;
	float fTempPerm105;
	float fTempPerm106;
	float fTempPerm107;
	float fRec67[2];
	float fTempPerm108;
	float fTempPerm109;
	float fTempPerm110;
	float fTempPerm111;
	float fTempPerm112;
	float fTempPerm113;
	float fTempPerm114;
	FAUSTFLOAT fCheckbox45;
	float fTempPerm115;
	FAUSTFLOAT fCheckbox46;
	float fTempPerm116;
	FAUSTFLOAT fCheckbox47;
	FAUSTFLOAT fHslider37;
	FAUSTFLOAT fCheckbox48;
	FAUSTFLOAT fCheckbox49;
	FAUSTFLOAT fCheckbox50;
	float fTempPerm117;
	float fTempPerm118;
	float fTempPerm119;
	float fTempPerm120;
	FAUSTFLOAT fCheckbox51;
	FAUSTFLOAT fCheckbox52;
	FAUSTFLOAT fCheckbox53;
	float fTempPerm121;
	float fTempPerm122;
	float fTempPerm123;
	float fTempPerm124;
	FAUSTFLOAT fCheckbox54;
	FAUSTFLOAT fCheckbox55;
	FAUSTFLOAT fCheckbox56;
	float fTempPerm125;
	float fTempPerm126;
	float fTempPerm127;
	float fTempPerm128;
	FAUSTFLOAT fCheckbox57;
	FAUSTFLOAT fCheckbox58;
	FAUSTFLOAT fCheckbox59;
	FAUSTFLOAT fCheckbox60;
	float fTempPerm129;
	float fTempPerm130;
	float fTempPerm131;
	float fTempPerm132;
	FAUSTFLOAT fCheckbox61;
	FAUSTFLOAT fCheckbox62;
	FAUSTFLOAT fCheckbox63;
	float fTempPerm133;
	float fTempPerm134;
	float fTempPerm135;
	float fTempPerm136;
	FAUSTFLOAT fCheckbox64;
	FAUSTFLOAT fCheckbox65;
	FAUSTFLOAT fCheckbox66;
	float fTempPerm137;
	float fTempPerm138;
	float fTempPerm139;
	float fTempPerm140;
	FAUSTFLOAT fCheckbox67;
	FAUSTFLOAT fCheckbox68;
	FAUSTFLOAT fCheckbox69;
	FAUSTFLOAT fCheckbox70;
	float fTempPerm141;
	float fTempPerm142;
	float fTempPerm143;
	float fTempPerm144;
	FAUSTFLOAT fCheckbox71;
	FAUSTFLOAT fCheckbox72;
	FAUSTFLOAT fCheckbox73;
	float fTempPerm145;
	float fTempPerm146;
	float fTempPerm147;
	float fTempPerm148;
	FAUSTFLOAT fCheckbox74;
	FAUSTFLOAT fCheckbox75;
	FAUSTFLOAT fCheckbox76;
	float fTempPerm149;
	float fTempPerm150;
	float fTempPerm151;
	float fTempPerm152;
	float fConst8;
	float fConst9;
	FAUSTFLOAT fHslider38;
	float fRec68[2];
	float fTempPerm153;
	FAUSTFLOAT fHslider39;
	float fRec69[2];
	float fTempPerm154;
	FAUSTFLOAT fHslider40;
	float fRec70[2];
	float fTempPerm155;
	float fTempPerm156;

 public:
	mydsp() {
	}

	void metadata(Meta* m) {
		m->declare("analyzers.lib/amp_follower_ar:author", "Jonatan Liljedahl, revised by Romain Michon");
		m->declare("analyzers.lib/name", "Faust Analyzer Library");
		m->declare("analyzers.lib/version", "1.2.0");
		m->declare("basics.lib/name", "Faust Basic Element Library");
		m->declare("basics.lib/tabulateNd", "Copyright (C) 2023 Bart Brouns <bart@magnetophon.nl>");
		m->declare("basics.lib/version", "1.19.1");
		m->declare("compile_options", "-a /usr/local/share/faust/api-allen/motion/DspFaustMotion.cpp -lang cpp -i -ct 1 -cn mydsp -es 1 -mcd 16 -mdd 1024 -mdy 33 -single -ftz 0");
		m->declare("filename", "motion_v7d.lib");
		m->declare("filters.lib/dcblockerat:author", "Julius O. Smith III");
		m->declare("filters.lib/dcblockerat:copyright", "Copyright (C) 2003-2019 by Julius O. Smith III <jos@ccrma.stanford.edu>");
		m->declare("filters.lib/dcblockerat:license", "MIT-style STK-4.3 license");
		m->declare("filters.lib/highpass:author", "Julius O. Smith III");
		m->declare("filters.lib/highpass:copyright", "Copyright (C) 2003-2019 by Julius O. Smith III <jos@ccrma.stanford.edu>");
		m->declare("filters.lib/lowpass0_highpass1", "Copyright (C) 2003-2019 by Julius O. Smith III <jos@ccrma.stanford.edu>");
		m->declare("filters.lib/lowpass0_highpass1:author", "Julius O. Smith III");
		m->declare("filters.lib/lowpass:author", "Julius O. Smith III");
		m->declare("filters.lib/lowpass:copyright", "Copyright (C) 2003-2019 by Julius O. Smith III <jos@ccrma.stanford.edu>");
		m->declare("filters.lib/lowpass:license", "MIT-style STK-4.3 license");
		m->declare("filters.lib/name", "Faust Filters Library");
		m->declare("filters.lib/pole:author", "Julius O. Smith III");
		m->declare("filters.lib/pole:copyright", "Copyright (C) 2003-2019 by Julius O. Smith III <jos@ccrma.stanford.edu>");
		m->declare("filters.lib/pole:license", "MIT-style STK-4.3 license");
		m->declare("filters.lib/tf1:author", "Julius O. Smith III");
		m->declare("filters.lib/tf1:copyright", "Copyright (C) 2003-2019 by Julius O. Smith III <jos@ccrma.stanford.edu>");
		m->declare("filters.lib/tf1:license", "MIT-style STK-4.3 license");
		m->declare("filters.lib/tf1s:author", "Julius O. Smith III");
		m->declare("filters.lib/tf1s:copyright", "Copyright (C) 2003-2019 by Julius O. Smith III <jos@ccrma.stanford.edu>");
		m->declare("filters.lib/tf1s:license", "MIT-style STK-4.3 license");
		m->declare("filters.lib/version", "1.3.0");
		m->declare("filters.lib/zero:author", "Julius O. Smith III");
		m->declare("filters.lib/zero:copyright", "Copyright (C) 2003-2019 by Julius O. Smith III <jos@ccrma.stanford.edu>");
		m->declare("filters.lib/zero:license", "MIT-style STK-4.3 license");
		m->declare("maths.lib/author", "GRAME");
		m->declare("maths.lib/copyright", "GRAME");
		m->declare("maths.lib/license", "LGPL with exception");
		m->declare("maths.lib/name", "Faust Math Library");
		m->declare("maths.lib/version", "2.8.0");
		m->declare("name", "Faust Motion Library [Motion+RotationMatrix]");
		m->declare("platform.lib/name", "Generic Platform Library");
		m->declare("platform.lib/version", "1.3.0");
		m->declare("signals.lib/name", "Faust Signal Routing Library");
		m->declare("signals.lib/onePoleSwitching:author", "Jonatan Liljedahl, revised by Dario Sanfilippo");
		m->declare("signals.lib/onePoleSwitching:licence", "STK-4.3");
		m->declare("signals.lib/version", "1.6.0");
		m->declare("version", "0.7d");
	}

	virtual int getNumInputs() {
		return 27;
	}
	virtual int getNumOutputs() {
		return 77;
	}

	static void classInit(int sample_rate) {
	}

	virtual void instanceConstants(int sample_rate) {
		fSampleRate = sample_rate;
		fConst0 = std::min<float>(1.92e+05f, std::max<float>(1.0f, float(fSampleRate)));
		fConst1 = 3.1415927f / fConst0;
		fConst2 = 1.0f / fConst0;
		fConst3 = 37.699112f / fConst0;
		fConst4 = 1.0f / (fConst3 + 1.0f);
		fConst5 = 1.0f - fConst3;
		fConst6 = 44.1f / fConst0;
		fConst7 = 1.0f - fConst6;
		fConst8 = std::exp(-(1e+02f / fConst0));
		fConst9 = 1.0f - fConst8;
	}

	virtual void instanceResetUserInterface() {
		fCheckbox0 = FAUSTFLOAT(0.0f);
		fHslider0 = FAUSTFLOAT(5e+01f);
		fHslider1 = FAUSTFLOAT(0.0f);
		fHslider2 = FAUSTFLOAT(0.75f);
		fHslider3 = FAUSTFLOAT(75.0f);
		fCheckbox1 = FAUSTFLOAT(0.0f);
		fHslider4 = FAUSTFLOAT(0.0f);
		fCheckbox2 = FAUSTFLOAT(0.0f);
		fHslider5 = FAUSTFLOAT(0.0f);
		fCheckbox3 = FAUSTFLOAT(0.0f);
		fHslider6 = FAUSTFLOAT(0.0f);
		fCheckbox4 = FAUSTFLOAT(0.0f);
		fHslider7 = FAUSTFLOAT(0.0f);
		fCheckbox5 = FAUSTFLOAT(0.0f);
		fHslider8 = FAUSTFLOAT(0.0f);
		fCheckbox6 = FAUSTFLOAT(0.0f);
		fCheckbox7 = FAUSTFLOAT(0.0f);
		fCheckbox8 = FAUSTFLOAT(0.0f);
		fHslider9 = FAUSTFLOAT(1.5f);
		fHslider10 = FAUSTFLOAT(0.0f);
		fCheckbox9 = FAUSTFLOAT(0.0f);
		fCheckbox10 = FAUSTFLOAT(0.0f);
		fCheckbox11 = FAUSTFLOAT(0.0f);
		fHslider11 = FAUSTFLOAT(0.0f);
		fCheckbox12 = FAUSTFLOAT(0.0f);
		fCheckbox13 = FAUSTFLOAT(0.0f);
		fCheckbox14 = FAUSTFLOAT(0.0f);
		fHslider12 = FAUSTFLOAT(0.0f);
		fCheckbox15 = FAUSTFLOAT(0.0f);
		fHslider13 = FAUSTFLOAT(0.0f);
		fCheckbox16 = FAUSTFLOAT(0.0f);
		fHslider14 = FAUSTFLOAT(0.0f);
		fCheckbox17 = FAUSTFLOAT(0.0f);
		fHslider15 = FAUSTFLOAT(0.0f);
		fCheckbox18 = FAUSTFLOAT(0.0f);
		fHslider16 = FAUSTFLOAT(0.08f);
		fHslider17 = FAUSTFLOAT(0.0f);
		fCheckbox19 = FAUSTFLOAT(0.0f);
		fHslider18 = FAUSTFLOAT(0.0f);
		fCheckbox20 = FAUSTFLOAT(0.0f);
		fHslider19 = FAUSTFLOAT(0.0f);
		fCheckbox21 = FAUSTFLOAT(0.0f);
		fHslider20 = FAUSTFLOAT(0.0f);
		fCheckbox22 = FAUSTFLOAT(0.0f);
		fHslider21 = FAUSTFLOAT(0.0f);
		fCheckbox23 = FAUSTFLOAT(0.0f);
		fHslider22 = FAUSTFLOAT(0.0f);
		fCheckbox24 = FAUSTFLOAT(0.0f);
		fHslider23 = FAUSTFLOAT(1.35f);
		fCheckbox25 = FAUSTFLOAT(0.0f);
		fCheckbox26 = FAUSTFLOAT(0.0f);
		fCheckbox27 = FAUSTFLOAT(0.0f);
		fHslider24 = FAUSTFLOAT(0.0f);
		fHslider25 = FAUSTFLOAT(0.1f);
		fHslider26 = FAUSTFLOAT(1e+01f);
		fHslider27 = FAUSTFLOAT(1e+01f);
		fCheckbox28 = FAUSTFLOAT(0.0f);
		fCheckbox29 = FAUSTFLOAT(0.0f);
		fCheckbox30 = FAUSTFLOAT(0.0f);
		fHslider28 = FAUSTFLOAT(0.0f);
		fCheckbox31 = FAUSTFLOAT(0.0f);
		fCheckbox32 = FAUSTFLOAT(0.0f);
		fCheckbox33 = FAUSTFLOAT(0.0f);
		fHslider29 = FAUSTFLOAT(0.0f);
		fCheckbox34 = FAUSTFLOAT(0.0f);
		fHslider30 = FAUSTFLOAT(0.79f);
		fCheckbox35 = FAUSTFLOAT(0.0f);
		fCheckbox36 = FAUSTFLOAT(0.0f);
		fCheckbox37 = FAUSTFLOAT(0.0f);
		fCheckbox38 = FAUSTFLOAT(0.0f);
		fHslider31 = FAUSTFLOAT(0.0f);
		fHslider32 = FAUSTFLOAT(0.01f);
		fHslider33 = FAUSTFLOAT(5e+01f);
		fHslider34 = FAUSTFLOAT(5e+01f);
		fCheckbox39 = FAUSTFLOAT(0.0f);
		fCheckbox40 = FAUSTFLOAT(0.0f);
		fCheckbox41 = FAUSTFLOAT(0.0f);
		fHslider35 = FAUSTFLOAT(0.0f);
		fCheckbox42 = FAUSTFLOAT(0.0f);
		fCheckbox43 = FAUSTFLOAT(0.0f);
		fCheckbox44 = FAUSTFLOAT(0.0f);
		fHslider36 = FAUSTFLOAT(0.0f);
		fCheckbox45 = FAUSTFLOAT(0.0f);
		fCheckbox46 = FAUSTFLOAT(0.0f);
		fCheckbox47 = FAUSTFLOAT(0.0f);
		fHslider37 = FAUSTFLOAT(1.0f);
		fCheckbox48 = FAUSTFLOAT(0.0f);
		fCheckbox49 = FAUSTFLOAT(0.0f);
		fCheckbox50 = FAUSTFLOAT(0.0f);
		fCheckbox51 = FAUSTFLOAT(0.0f);
		fCheckbox52 = FAUSTFLOAT(0.0f);
		fCheckbox53 = FAUSTFLOAT(0.0f);
		fCheckbox54 = FAUSTFLOAT(0.0f);
		fCheckbox55 = FAUSTFLOAT(0.0f);
		fCheckbox56 = FAUSTFLOAT(0.0f);
		fCheckbox57 = FAUSTFLOAT(0.0f);
		fCheckbox58 = FAUSTFLOAT(0.0f);
		fCheckbox59 = FAUSTFLOAT(0.0f);
		fCheckbox60 = FAUSTFLOAT(0.0f);
		fCheckbox61 = FAUSTFLOAT(0.0f);
		fCheckbox62 = FAUSTFLOAT(0.0f);
		fCheckbox63 = FAUSTFLOAT(0.0f);
		fCheckbox64 = FAUSTFLOAT(0.0f);
		fCheckbox65 = FAUSTFLOAT(0.0f);
		fCheckbox66 = FAUSTFLOAT(0.0f);
		fCheckbox67 = FAUSTFLOAT(0.0f);
		fCheckbox68 = FAUSTFLOAT(0.0f);
		fCheckbox69 = FAUSTFLOAT(0.0f);
		fCheckbox70 = FAUSTFLOAT(0.0f);
		fCheckbox71 = FAUSTFLOAT(0.0f);
		fCheckbox72 = FAUSTFLOAT(0.0f);
		fCheckbox73 = FAUSTFLOAT(0.0f);
		fCheckbox74 = FAUSTFLOAT(0.0f);
		fCheckbox75 = FAUSTFLOAT(0.0f);
		fCheckbox76 = FAUSTFLOAT(0.0f);
		fHslider38 = FAUSTFLOAT(1.0f);
		fHslider39 = FAUSTFLOAT(1.0f);
		fHslider40 = FAUSTFLOAT(1.0f);
	}

	virtual void instanceClear() {
		for (int l0 = 0; l0 < 2; l0 = l0 + 1) {
			fVec0[l0] = 0.0f;
		}
		for (int l1 = 0; l1 < 2; l1 = l1 + 1) {
			fRec3[l1] = 0.0f;
		}
		iTempPerm0 = 0;
		for (int l2 = 0; l2 < 2; l2 = l2 + 1) {
			iVec1[l2] = 0;
		}
		iTempPerm1 = 0;
		for (int l3 = 0; l3 < 2; l3 = l3 + 1) {
			iRec2[l3] = 0;
		}
		iTempPerm2 = 0;
		for (int l4 = 0; l4 < 2; l4 = l4 + 1) {
			fRec4[l4] = 0.0f;
		}
		iTempPerm3 = 0;
		for (int l5 = 0; l5 < 2; l5 = l5 + 1) {
			iRec0[l5] = 0;
		}
		fTempPerm4 = 0.0f;
		for (int l6 = 0; l6 < 2; l6 = l6 + 1) {
			fVec2[l6] = 0.0f;
		}
		for (int l7 = 0; l7 < 2; l7 = l7 + 1) {
			fRec8[l7] = 0.0f;
		}
		iTempPerm5 = 0;
		for (int l8 = 0; l8 < 2; l8 = l8 + 1) {
			iVec3[l8] = 0;
		}
		iTempPerm6 = 0;
		for (int l9 = 0; l9 < 2; l9 = l9 + 1) {
			iRec7[l9] = 0;
		}
		iTempPerm7 = 0;
		for (int l10 = 0; l10 < 2; l10 = l10 + 1) {
			fRec9[l10] = 0.0f;
		}
		iTempPerm8 = 0;
		for (int l11 = 0; l11 < 2; l11 = l11 + 1) {
			iRec5[l11] = 0;
		}
		fTempPerm9 = 0.0f;
		for (int l12 = 0; l12 < 2; l12 = l12 + 1) {
			fVec4[l12] = 0.0f;
		}
		for (int l13 = 0; l13 < 2; l13 = l13 + 1) {
			fRec13[l13] = 0.0f;
		}
		iTempPerm10 = 0;
		for (int l14 = 0; l14 < 2; l14 = l14 + 1) {
			iVec5[l14] = 0;
		}
		iTempPerm11 = 0;
		for (int l15 = 0; l15 < 2; l15 = l15 + 1) {
			iRec12[l15] = 0;
		}
		iTempPerm12 = 0;
		for (int l16 = 0; l16 < 2; l16 = l16 + 1) {
			fRec14[l16] = 0.0f;
		}
		iTempPerm13 = 0;
		for (int l17 = 0; l17 < 2; l17 = l17 + 1) {
			iRec10[l17] = 0;
		}
		fTempPerm14 = 0.0f;
		for (int l18 = 0; l18 < 2; l18 = l18 + 1) {
			fVec6[l18] = 0.0f;
		}
		for (int l19 = 0; l19 < 2; l19 = l19 + 1) {
			fRec18[l19] = 0.0f;
		}
		iTempPerm15 = 0;
		for (int l20 = 0; l20 < 2; l20 = l20 + 1) {
			iVec7[l20] = 0;
		}
		iTempPerm16 = 0;
		for (int l21 = 0; l21 < 2; l21 = l21 + 1) {
			iRec17[l21] = 0;
		}
		iTempPerm17 = 0;
		for (int l22 = 0; l22 < 2; l22 = l22 + 1) {
			fRec19[l22] = 0.0f;
		}
		iTempPerm18 = 0;
		for (int l23 = 0; l23 < 2; l23 = l23 + 1) {
			iRec15[l23] = 0;
		}
		fTempPerm19 = 0.0f;
		for (int l24 = 0; l24 < 2; l24 = l24 + 1) {
			fVec8[l24] = 0.0f;
		}
		for (int l25 = 0; l25 < 2; l25 = l25 + 1) {
			fRec23[l25] = 0.0f;
		}
		iTempPerm20 = 0;
		for (int l26 = 0; l26 < 2; l26 = l26 + 1) {
			iVec9[l26] = 0;
		}
		iTempPerm21 = 0;
		for (int l27 = 0; l27 < 2; l27 = l27 + 1) {
			iRec22[l27] = 0;
		}
		iTempPerm22 = 0;
		for (int l28 = 0; l28 < 2; l28 = l28 + 1) {
			fRec24[l28] = 0.0f;
		}
		iTempPerm23 = 0;
		for (int l29 = 0; l29 < 2; l29 = l29 + 1) {
			iRec20[l29] = 0;
		}
		fTempPerm24 = 0.0f;
		for (int l30 = 0; l30 < 2; l30 = l30 + 1) {
			fVec10[l30] = 0.0f;
		}
		for (int l31 = 0; l31 < 2; l31 = l31 + 1) {
			fRec28[l31] = 0.0f;
		}
		iTempPerm25 = 0;
		for (int l32 = 0; l32 < 2; l32 = l32 + 1) {
			iVec11[l32] = 0;
		}
		iTempPerm26 = 0;
		for (int l33 = 0; l33 < 2; l33 = l33 + 1) {
			iRec27[l33] = 0;
		}
		iTempPerm27 = 0;
		for (int l34 = 0; l34 < 2; l34 = l34 + 1) {
			fRec29[l34] = 0.0f;
		}
		iTempPerm28 = 0;
		for (int l35 = 0; l35 < 2; l35 = l35 + 1) {
			iRec25[l35] = 0;
		}
		fTempPerm29 = 0.0f;
		for (int l36 = 0; l36 < 2; l36 = l36 + 1) {
			fVec12[l36] = 0.0f;
		}
		for (int l37 = 0; l37 < 2; l37 = l37 + 1) {
			fRec30[l37] = 0.0f;
		}
		fTempPerm30 = 0.0f;
		fTempPerm31 = 0.0f;
		for (int l38 = 0; l38 < 2; l38 = l38 + 1) {
			fVec13[l38] = 0.0f;
		}
		for (int l39 = 0; l39 < 2; l39 = l39 + 1) {
			fRec31[l39] = 0.0f;
		}
		fTempPerm32 = 0.0f;
		fTempPerm33 = 0.0f;
		for (int l40 = 0; l40 < 2; l40 = l40 + 1) {
			fVec14[l40] = 0.0f;
		}
		for (int l41 = 0; l41 < 2; l41 = l41 + 1) {
			fRec32[l41] = 0.0f;
		}
		fTempPerm34 = 0.0f;
		fTempPerm35 = 0.0f;
		for (int l42 = 0; l42 < 2; l42 = l42 + 1) {
			fVec15[l42] = 0.0f;
		}
		for (int l43 = 0; l43 < 2; l43 = l43 + 1) {
			fRec33[l43] = 0.0f;
		}
		fTempPerm36 = 0.0f;
		fTempPerm37 = 0.0f;
		for (int l44 = 0; l44 < 2; l44 = l44 + 1) {
			fVec16[l44] = 0.0f;
		}
		for (int l45 = 0; l45 < 2; l45 = l45 + 1) {
			fRec34[l45] = 0.0f;
		}
		fTempPerm38 = 0.0f;
		fTempPerm39 = 0.0f;
		for (int l46 = 0; l46 < 2; l46 = l46 + 1) {
			fVec17[l46] = 0.0f;
		}
		for (int l47 = 0; l47 < 2; l47 = l47 + 1) {
			fRec35[l47] = 0.0f;
		}
		fTempPerm40 = 0.0f;
		fTempPerm41 = 0.0f;
		for (int l48 = 0; l48 < 2; l48 = l48 + 1) {
			fVec18[l48] = 0.0f;
		}
		for (int l49 = 0; l49 < 2; l49 = l49 + 1) {
			fRec36[l49] = 0.0f;
		}
		fTempPerm42 = 0.0f;
		for (int l50 = 0; l50 < 2; l50 = l50 + 1) {
			fVec19[l50] = 0.0f;
		}
		for (int l51 = 0; l51 < 2; l51 = l51 + 1) {
			fRec37[l51] = 0.0f;
		}
		fTempPerm43 = 0.0f;
		for (int l52 = 0; l52 < 2; l52 = l52 + 1) {
			fVec20[l52] = 0.0f;
		}
		for (int l53 = 0; l53 < 2; l53 = l53 + 1) {
			fRec38[l53] = 0.0f;
		}
		fTempPerm44 = 0.0f;
		for (int l54 = 0; l54 < 2; l54 = l54 + 1) {
			fVec21[l54] = 0.0f;
		}
		for (int l55 = 0; l55 < 2; l55 = l55 + 1) {
			fRec39[l55] = 0.0f;
		}
		fTempPerm45 = 0.0f;
		for (int l56 = 0; l56 < 2; l56 = l56 + 1) {
			fVec22[l56] = 0.0f;
		}
		for (int l57 = 0; l57 < 2; l57 = l57 + 1) {
			fRec40[l57] = 0.0f;
		}
		fTempPerm46 = 0.0f;
		for (int l58 = 0; l58 < 2; l58 = l58 + 1) {
			fVec23[l58] = 0.0f;
		}
		for (int l59 = 0; l59 < 2; l59 = l59 + 1) {
			fRec41[l59] = 0.0f;
		}
		fTempPerm47 = 0.0f;
		for (int l60 = 0; l60 < 2; l60 = l60 + 1) {
			fVec24[l60] = 0.0f;
		}
		for (int l61 = 0; l61 < 2; l61 = l61 + 1) {
			fRec43[l61] = 0.0f;
		}
		fTempPerm48 = 0.0f;
		fTempPerm49 = 0.0f;
		for (int l62 = 0; l62 < 2; l62 = l62 + 1) {
			fRec42[l62] = 0.0f;
		}
		fTempPerm50 = 0.0f;
		for (int l63 = 0; l63 < 2; l63 = l63 + 1) {
			fVec25[l63] = 0.0f;
		}
		for (int l64 = 0; l64 < 2; l64 = l64 + 1) {
			fRec45[l64] = 0.0f;
		}
		fTempPerm51 = 0.0f;
		fTempPerm52 = 0.0f;
		for (int l65 = 0; l65 < 2; l65 = l65 + 1) {
			fRec44[l65] = 0.0f;
		}
		fTempPerm53 = 0.0f;
		for (int l66 = 0; l66 < 2; l66 = l66 + 1) {
			fVec26[l66] = 0.0f;
		}
		for (int l67 = 0; l67 < 2; l67 = l67 + 1) {
			fRec47[l67] = 0.0f;
		}
		fTempPerm54 = 0.0f;
		fTempPerm55 = 0.0f;
		for (int l68 = 0; l68 < 2; l68 = l68 + 1) {
			fRec46[l68] = 0.0f;
		}
		fTempPerm56 = 0.0f;
		fTempPerm57 = 0.0f;
		fTempPerm58 = 0.0f;
		for (int l69 = 0; l69 < 2; l69 = l69 + 1) {
			fRec48[l69] = 0.0f;
		}
		fTempPerm59 = 0.0f;
		fTempPerm60 = 0.0f;
		fTempPerm61 = 0.0f;
		for (int l70 = 0; l70 < 2; l70 = l70 + 1) {
			fRec49[l70] = 0.0f;
		}
		fTempPerm62 = 0.0f;
		fTempPerm63 = 0.0f;
		fTempPerm64 = 0.0f;
		for (int l71 = 0; l71 < 2; l71 = l71 + 1) {
			fRec50[l71] = 0.0f;
		}
		fTempPerm65 = 0.0f;
		fTempPerm66 = 0.0f;
		fTempPerm67 = 0.0f;
		for (int l72 = 0; l72 < 2; l72 = l72 + 1) {
			fRec51[l72] = 0.0f;
		}
		fTempPerm68 = 0.0f;
		fTempPerm69 = 0.0f;
		fTempPerm70 = 0.0f;
		for (int l73 = 0; l73 < 2; l73 = l73 + 1) {
			fRec52[l73] = 0.0f;
		}
		fTempPerm71 = 0.0f;
		fTempPerm72 = 0.0f;
		fTempPerm73 = 0.0f;
		for (int l74 = 0; l74 < 2; l74 = l74 + 1) {
			fRec53[l74] = 0.0f;
		}
		fTempPerm74 = 0.0f;
		fTempPerm75 = 0.0f;
		fTempPerm76 = 0.0f;
		for (int l75 = 0; l75 < 2; l75 = l75 + 1) {
			fRec54[l75] = 0.0f;
		}
		fTempPerm77 = 0.0f;
		for (int l76 = 0; l76 < 2; l76 = l76 + 1) {
			fRec56[l76] = 0.0f;
		}
		fTempPerm78 = 0.0f;
		fTempPerm79 = 0.0f;
		for (int l77 = 0; l77 < 2; l77 = l77 + 1) {
			fRec55[l77] = 0.0f;
		}
		fTempPerm80 = 0.0f;
		for (int l78 = 0; l78 < 2; l78 = l78 + 1) {
			fRec58[l78] = 0.0f;
		}
		fTempPerm81 = 0.0f;
		fTempPerm82 = 0.0f;
		for (int l79 = 0; l79 < 2; l79 = l79 + 1) {
			fRec57[l79] = 0.0f;
		}
		fTempPerm83 = 0.0f;
		for (int l80 = 0; l80 < 2; l80 = l80 + 1) {
			fRec60[l80] = 0.0f;
		}
		fTempPerm84 = 0.0f;
		fTempPerm85 = 0.0f;
		for (int l81 = 0; l81 < 2; l81 = l81 + 1) {
			fRec59[l81] = 0.0f;
		}
		fTempPerm86 = 0.0f;
		fTempPerm87 = 0.0f;
		fTempPerm88 = 0.0f;
		for (int l82 = 0; l82 < 2; l82 = l82 + 1) {
			fRec61[l82] = 0.0f;
		}
		fTempPerm89 = 0.0f;
		fTempPerm90 = 0.0f;
		fTempPerm91 = 0.0f;
		for (int l83 = 0; l83 < 2; l83 = l83 + 1) {
			fRec62[l83] = 0.0f;
		}
		fTempPerm92 = 0.0f;
		fTempPerm93 = 0.0f;
		fTempPerm94 = 0.0f;
		for (int l84 = 0; l84 < 2; l84 = l84 + 1) {
			fRec63[l84] = 0.0f;
		}
		fTempPerm95 = 0.0f;
		fTempPerm96 = 0.0f;
		fTempPerm97 = 0.0f;
		for (int l85 = 0; l85 < 2; l85 = l85 + 1) {
			fRec64[l85] = 0.0f;
		}
		fTempPerm98 = 0.0f;
		fTempPerm99 = 0.0f;
		fTempPerm100 = 0.0f;
		for (int l86 = 0; l86 < 2; l86 = l86 + 1) {
			fRec65[l86] = 0.0f;
		}
		fTempPerm101 = 0.0f;
		fTempPerm102 = 0.0f;
		fTempPerm103 = 0.0f;
		for (int l87 = 0; l87 < 2; l87 = l87 + 1) {
			fRec66[l87] = 0.0f;
		}
		fTempPerm104 = 0.0f;
		fTempPerm105 = 0.0f;
		fTempPerm106 = 0.0f;
		fTempPerm107 = 0.0f;
		for (int l88 = 0; l88 < 2; l88 = l88 + 1) {
			fRec67[l88] = 0.0f;
		}
		fTempPerm108 = 0.0f;
		fTempPerm109 = 0.0f;
		fTempPerm110 = 0.0f;
		fTempPerm111 = 0.0f;
		fTempPerm112 = 0.0f;
		fTempPerm113 = 0.0f;
		fTempPerm114 = 0.0f;
		fTempPerm115 = 0.0f;
		fTempPerm116 = 0.0f;
		fTempPerm117 = 0.0f;
		fTempPerm118 = 0.0f;
		fTempPerm119 = 0.0f;
		fTempPerm120 = 0.0f;
		fTempPerm121 = 0.0f;
		fTempPerm122 = 0.0f;
		fTempPerm123 = 0.0f;
		fTempPerm124 = 0.0f;
		fTempPerm125 = 0.0f;
		fTempPerm126 = 0.0f;
		fTempPerm127 = 0.0f;
		fTempPerm128 = 0.0f;
		fTempPerm129 = 0.0f;
		fTempPerm130 = 0.0f;
		fTempPerm131 = 0.0f;
		fTempPerm132 = 0.0f;
		fTempPerm133 = 0.0f;
		fTempPerm134 = 0.0f;
		fTempPerm135 = 0.0f;
		fTempPerm136 = 0.0f;
		fTempPerm137 = 0.0f;
		fTempPerm138 = 0.0f;
		fTempPerm139 = 0.0f;
		fTempPerm140 = 0.0f;
		fTempPerm141 = 0.0f;
		fTempPerm142 = 0.0f;
		fTempPerm143 = 0.0f;
		fTempPerm144 = 0.0f;
		fTempPerm145 = 0.0f;
		fTempPerm146 = 0.0f;
		fTempPerm147 = 0.0f;
		fTempPerm148 = 0.0f;
		fTempPerm149 = 0.0f;
		fTempPerm150 = 0.0f;
		fTempPerm151 = 0.0f;
		fTempPerm152 = 0.0f;
		for (int l89 = 0; l89 < 2; l89 = l89 + 1) {
			fRec68[l89] = 0.0f;
		}
		fTempPerm153 = 0.0f;
		for (int l90 = 0; l90 < 2; l90 = l90 + 1) {
			fRec69[l90] = 0.0f;
		}
		fTempPerm154 = 0.0f;
		for (int l91 = 0; l91 < 2; l91 = l91 + 1) {
			fRec70[l91] = 0.0f;
		}
		fTempPerm155 = 0.0f;
		fTempPerm156 = 0.0f;
	}

	virtual void init(int sample_rate) {
		classInit(sample_rate);
		instanceInit(sample_rate);
	}

	virtual void instanceInit(int sample_rate) {
		instanceConstants(sample_rate);
		instanceResetUserInterface();
		instanceClear();
	}

	virtual mydsp* clone() {
		return new mydsp();
	}

	virtual int getSampleRate() {
		return fSampleRate;
	}

	virtual void buildUserInterface(UI* ui_interface) {
		ui_interface->openVerticalBox("Motion");
		ui_interface->declare(&fCheckbox0, "00", "");
		ui_interface->declare(&fCheckbox0, "motionName", "sxp");
		ui_interface->addCheckButton("sxpOn", &fCheckbox0);
		ui_interface->declare(&fCheckbox1, "01", "");
		ui_interface->declare(&fCheckbox1, "motionName", "syp");
		ui_interface->addCheckButton("sypOn", &fCheckbox1);
		ui_interface->declare(&fCheckbox2, "02", "");
		ui_interface->declare(&fCheckbox2, "motionName", "szp");
		ui_interface->addCheckButton("szpOn", &fCheckbox2);
		ui_interface->declare(&fCheckbox3, "03", "");
		ui_interface->declare(&fCheckbox3, "motionName", "sxn");
		ui_interface->addCheckButton("sxnOn", &fCheckbox3);
		ui_interface->declare(&fCheckbox4, "04", "");
		ui_interface->declare(&fCheckbox4, "motionName", "syn");
		ui_interface->addCheckButton("synOn", &fCheckbox4);
		ui_interface->declare(&fCheckbox5, "05", "");
		ui_interface->declare(&fCheckbox5, "motionName", "szn");
		ui_interface->addCheckButton("sznOn", &fCheckbox5);
		ui_interface->declare(&fCheckbox6, "06", "");
		ui_interface->declare(&fCheckbox6, "motionName", "ixp");
		ui_interface->addCheckButton("ixpOn", &fCheckbox6);
		ui_interface->declare(&fCheckbox9, "07", "");
		ui_interface->declare(&fCheckbox9, "motionName", "iyp");
		ui_interface->addCheckButton("iypOn", &fCheckbox9);
		ui_interface->declare(&fCheckbox12, "08", "");
		ui_interface->declare(&fCheckbox12, "motionName", "izp");
		ui_interface->addCheckButton("izpOn", &fCheckbox12);
		ui_interface->declare(&fCheckbox15, "09", "");
		ui_interface->declare(&fCheckbox15, "motionName", "ixn");
		ui_interface->addCheckButton("ixnOn", &fCheckbox15);
		ui_interface->declare(&fCheckbox16, "10", "");
		ui_interface->declare(&fCheckbox16, "motionName", "iyn");
		ui_interface->addCheckButton("iynOn", &fCheckbox16);
		ui_interface->declare(&fCheckbox17, "11", "");
		ui_interface->declare(&fCheckbox17, "motionName", "izn");
		ui_interface->addCheckButton("iznOn", &fCheckbox17);
		ui_interface->declare(&fCheckbox18, "12", "");
		ui_interface->declare(&fCheckbox18, "motionName", "pixp");
		ui_interface->addCheckButton("pixpOn", &fCheckbox18);
		ui_interface->declare(&fCheckbox19, "13", "");
		ui_interface->declare(&fCheckbox19, "motionName", "piyp");
		ui_interface->addCheckButton("piypOn", &fCheckbox19);
		ui_interface->declare(&fCheckbox20, "14", "");
		ui_interface->declare(&fCheckbox20, "motionName", "pizp");
		ui_interface->addCheckButton("pizpOn", &fCheckbox20);
		ui_interface->declare(&fCheckbox21, "15", "");
		ui_interface->declare(&fCheckbox21, "motionName", "pixn");
		ui_interface->addCheckButton("pixnOn", &fCheckbox21);
		ui_interface->declare(&fCheckbox22, "16", "");
		ui_interface->declare(&fCheckbox22, "motionName", "piyn");
		ui_interface->addCheckButton("piynOn", &fCheckbox22);
		ui_interface->declare(&fCheckbox23, "17", "");
		ui_interface->declare(&fCheckbox23, "motionName", "pizn");
		ui_interface->addCheckButton("piznOn", &fCheckbox23);
		ui_interface->declare(&fCheckbox24, "18", "");
		ui_interface->declare(&fCheckbox24, "motionName", "axpn");
		ui_interface->addCheckButton("axpnOn", &fCheckbox24);
		ui_interface->declare(&fCheckbox28, "19", "");
		ui_interface->declare(&fCheckbox28, "motionName", "aypn");
		ui_interface->addCheckButton("aypnOn", &fCheckbox28);
		ui_interface->declare(&fHslider0, "201", "");
		ui_interface->declare(&fHslider0, "showName", "highPass");
		ui_interface->addHorizontalSlider("hp_Param", &fHslider0, FAUSTFLOAT(5e+01f), FAUSTFLOAT(1.0f), FAUSTFLOAT(5e+01f), FAUSTFLOAT(0.01f));
		ui_interface->declare(&fHslider2, "202", "");
		ui_interface->declare(&fHslider2, "showName", "shockThred");
		ui_interface->addHorizontalSlider("shock_thr_Param", &fHslider2, FAUSTFLOAT(0.75f), FAUSTFLOAT(0.1f), FAUSTFLOAT(3.0f), FAUSTFLOAT(0.01f));
		ui_interface->declare(&fHslider3, "203", "");
		ui_interface->declare(&fHslider3, "showName", "antirebond");
		ui_interface->declare(&fHslider3, "unit", "ms");
		ui_interface->addHorizontalSlider("antirebon_Param", &fHslider3, FAUSTFLOAT(75.0f), FAUSTFLOAT(0.0f), FAUSTFLOAT(5e+03f), FAUSTFLOAT(1.0f));
		ui_interface->declare(&fHslider9, "204", "");
		ui_interface->declare(&fHslider9, "showName", "lowPass");
		ui_interface->addHorizontalSlider("lp_Param", &fHslider9, FAUSTFLOAT(1.5f), FAUSTFLOAT(0.1f), FAUSTFLOAT(2e+01f), FAUSTFLOAT(0.01f));
		ui_interface->declare(&fHslider16, "205", "");
		ui_interface->declare(&fHslider16, "showName", "osfproj");
		ui_interface->addHorizontalSlider("osfproj_Param", &fHslider16, FAUSTFLOAT(0.08f), FAUSTFLOAT(0.0f), FAUSTFLOAT(0.33f), FAUSTFLOAT(0.01f));
		ui_interface->declare(&fHslider25, "206", "");
		ui_interface->declare(&fHslider25, "showName", "accThred");
		ui_interface->addHorizontalSlider("tacc_thr_Param", &fHslider25, FAUSTFLOAT(0.1f), FAUSTFLOAT(0.0f), FAUSTFLOAT(1.0f), FAUSTFLOAT(0.01f));
		ui_interface->declare(&fHslider23, "207", "");
		ui_interface->declare(&fHslider23, "showName", "accGain");
		ui_interface->addHorizontalSlider("tacc_gain_Param", &fHslider23, FAUSTFLOAT(1.35f), FAUSTFLOAT(0.0f), FAUSTFLOAT(5.0f), FAUSTFLOAT(0.01f));
		ui_interface->declare(&fHslider27, "208", "");
		ui_interface->declare(&fHslider27, "showName", "accEvUp");
		ui_interface->addHorizontalSlider("tacc_up_Param", &fHslider27, FAUSTFLOAT(1e+01f), FAUSTFLOAT(0.0f), FAUSTFLOAT(5e+03f), FAUSTFLOAT(1.0f));
		ui_interface->declare(&fHslider26, "209", "");
		ui_interface->declare(&fHslider26, "showName", "accEvDown");
		ui_interface->addHorizontalSlider("tacc_down_Param", &fHslider26, FAUSTFLOAT(1e+01f), FAUSTFLOAT(0.0f), FAUSTFLOAT(5e+03f), FAUSTFLOAT(1.0f));
		ui_interface->declare(&fCheckbox31, "20", "");
		ui_interface->declare(&fCheckbox31, "motionName", "azpn");
		ui_interface->addCheckButton("azpnOn", &fCheckbox31);
		ui_interface->declare(&fHslider32, "210", "");
		ui_interface->declare(&fHslider32, "showName", "gyoThred");
		ui_interface->addHorizontalSlider("tgyr_thr_Param", &fHslider32, FAUSTFLOAT(0.01f), FAUSTFLOAT(0.0f), FAUSTFLOAT(1.0f), FAUSTFLOAT(0.001f));
		ui_interface->declare(&fHslider30, "211", "");
		ui_interface->declare(&fHslider30, "showName", "gyoGain");
		ui_interface->addHorizontalSlider("tgyr_gain_Param", &fHslider30, FAUSTFLOAT(0.79f), FAUSTFLOAT(0.0f), FAUSTFLOAT(5.0f), FAUSTFLOAT(0.01f));
		ui_interface->declare(&fHslider34, "212", "");
		ui_interface->declare(&fHslider34, "showName", "gyoEvUp");
		ui_interface->addHorizontalSlider("tgyr_up_Param", &fHslider34, FAUSTFLOAT(5e+01f), FAUSTFLOAT(0.0f), FAUSTFLOAT(5e+03f), FAUSTFLOAT(1.0f));
		ui_interface->declare(&fHslider33, "213", "");
		ui_interface->declare(&fHslider33, "showName", "gyoEvDown");
		ui_interface->addHorizontalSlider("tgyr_down_Param", &fHslider33, FAUSTFLOAT(5e+01f), FAUSTFLOAT(0.0f), FAUSTFLOAT(5e+03f), FAUSTFLOAT(1.0f));
		ui_interface->declare(&fHslider38, "216", "");
		ui_interface->declare(&fHslider38, "showName", "shapeJardin");
		ui_interface->addHorizontalSlider("shapeJardin_Param", &fHslider38, FAUSTFLOAT(1.0f), FAUSTFLOAT(0.0f), FAUSTFLOAT(1e+02f), FAUSTFLOAT(0.01f));
		ui_interface->declare(&fHslider39, "217", "");
		ui_interface->declare(&fHslider39, "showName", "shapeFront");
		ui_interface->addHorizontalSlider("shapeFront_Param", &fHslider39, FAUSTFLOAT(1.0f), FAUSTFLOAT(0.0f), FAUSTFLOAT(1e+02f), FAUSTFLOAT(0.01f));
		ui_interface->declare(&fHslider40, "219", "");
		ui_interface->declare(&fHslider40, "showName", "shapeUp");
		ui_interface->addHorizontalSlider("shapeUp_Param", &fHslider40, FAUSTFLOAT(1.0f), FAUSTFLOAT(0.0f), FAUSTFLOAT(1e+02f), FAUSTFLOAT(0.01f));
		ui_interface->declare(&fCheckbox25, "21", "");
		ui_interface->declare(&fCheckbox25, "motionName", "axp");
		ui_interface->addCheckButton("axpOn", &fCheckbox25);
		ui_interface->declare(&fHslider37, "220", "");
		ui_interface->declare(&fHslider37, "showName", "gravityGain");
		ui_interface->addHorizontalSlider("gravityGain_Param", &fHslider37, FAUSTFLOAT(1.0f), FAUSTFLOAT(1.0f), FAUSTFLOAT(1e+01f), FAUSTFLOAT(0.1f));
		ui_interface->declare(&fCheckbox29, "22", "");
		ui_interface->declare(&fCheckbox29, "motionName", "ayp");
		ui_interface->addCheckButton("aypOn", &fCheckbox29);
		ui_interface->declare(&fCheckbox32, "23", "");
		ui_interface->declare(&fCheckbox32, "motionName", "azp");
		ui_interface->addCheckButton("azpOn", &fCheckbox32);
		ui_interface->declare(&fCheckbox26, "24", "");
		ui_interface->declare(&fCheckbox26, "motionName", "axn");
		ui_interface->addCheckButton("axnOn", &fCheckbox26);
		ui_interface->declare(&fCheckbox30, "25", "");
		ui_interface->declare(&fCheckbox30, "motionName", "ayn");
		ui_interface->addCheckButton("aynOn", &fCheckbox30);
		ui_interface->declare(&fCheckbox33, "26", "");
		ui_interface->declare(&fCheckbox33, "motionName", "azn");
		ui_interface->addCheckButton("aznOn", &fCheckbox33);
		ui_interface->declare(&fCheckbox27, "27", "");
		ui_interface->declare(&fCheckbox27, "motionName", "totalaccel");
		ui_interface->addCheckButton("totalaccelOn", &fCheckbox27);
		ui_interface->declare(&fCheckbox34, "28", "");
		ui_interface->declare(&fCheckbox34, "motionName", "gxpn");
		ui_interface->addCheckButton("gxpnOn", &fCheckbox34);
		ui_interface->declare(&fCheckbox39, "29", "");
		ui_interface->declare(&fCheckbox39, "motionName", "gypn");
		ui_interface->addCheckButton("gypnOn", &fCheckbox39);
		ui_interface->declare(&fCheckbox42, "30", "");
		ui_interface->declare(&fCheckbox42, "motionName", "gzpn");
		ui_interface->addCheckButton("gzpnOn", &fCheckbox42);
		ui_interface->declare(&fCheckbox37, "31", "");
		ui_interface->declare(&fCheckbox37, "motionName", "gxp");
		ui_interface->addCheckButton("gxpOn", &fCheckbox37);
		ui_interface->declare(&fCheckbox40, "32", "");
		ui_interface->declare(&fCheckbox40, "motionName", "gyp");
		ui_interface->addCheckButton("gypOn", &fCheckbox40);
		ui_interface->declare(&fCheckbox43, "33", "");
		ui_interface->declare(&fCheckbox43, "motionName", "gzp");
		ui_interface->addCheckButton("gzpOn", &fCheckbox43);
		ui_interface->declare(&fCheckbox35, "34", "");
		ui_interface->declare(&fCheckbox35, "motionName", "gxn");
		ui_interface->addCheckButton("gxnOn", &fCheckbox35);
		ui_interface->declare(&fCheckbox41, "35", "");
		ui_interface->declare(&fCheckbox41, "motionName", "gyn");
		ui_interface->addCheckButton("gynOn", &fCheckbox41);
		ui_interface->declare(&fCheckbox44, "36", "");
		ui_interface->declare(&fCheckbox44, "motionName", "gzn");
		ui_interface->addCheckButton("gznOn", &fCheckbox44);
		ui_interface->declare(&fCheckbox36, "37", "");
		ui_interface->declare(&fCheckbox36, "motionName", "totalgyro");
		ui_interface->addCheckButton("totalgyroOn", &fCheckbox36);
		ui_interface->declare(&fCheckbox7, "38", "");
		ui_interface->declare(&fCheckbox7, "motionName", "ixpn");
		ui_interface->addCheckButton("ixpnOn", &fCheckbox7);
		ui_interface->declare(&fCheckbox10, "39", "");
		ui_interface->declare(&fCheckbox10, "motionName", "iypn");
		ui_interface->addCheckButton("iypnOn", &fCheckbox10);
		ui_interface->declare(&fCheckbox13, "40", "");
		ui_interface->declare(&fCheckbox13, "motionName", "izpn");
		ui_interface->addCheckButton("izpnOn", &fCheckbox13);
		ui_interface->declare(&fCheckbox8, "41", "");
		ui_interface->declare(&fCheckbox8, "motionName", "ixpn_sym");
		ui_interface->addCheckButton("ixpn_symOn", &fCheckbox8);
		ui_interface->declare(&fCheckbox11, "42", "");
		ui_interface->declare(&fCheckbox11, "motionName", "iypn_sym");
		ui_interface->addCheckButton("iypn_symOn", &fCheckbox11);
		ui_interface->declare(&fCheckbox14, "43", "");
		ui_interface->declare(&fCheckbox14, "motionName", "izpn_sym");
		ui_interface->addCheckButton("izpn_symOn", &fCheckbox14);
		ui_interface->declare(&fCheckbox45, "44", "");
		ui_interface->declare(&fCheckbox45, "motionName", "dosx");
		ui_interface->addCheckButton("dosxOn", &fCheckbox45);
		ui_interface->declare(&fCheckbox46, "45", "");
		ui_interface->declare(&fCheckbox46, "motionName", "dosy");
		ui_interface->addCheckButton("dosyOn", &fCheckbox46);
		ui_interface->declare(&fCheckbox47, "46", "");
		ui_interface->declare(&fCheckbox47, "motionName", "MXxraw");
		ui_interface->addCheckButton("MXxrawOn", &fCheckbox47);
		ui_interface->declare(&fCheckbox48, "47", "");
		ui_interface->declare(&fCheckbox48, "motionName", "MXxneg");
		ui_interface->addCheckButton("MXxnegOn", &fCheckbox48);
		ui_interface->declare(&fCheckbox49, "48", "");
		ui_interface->declare(&fCheckbox49, "motionName", "MXxpos");
		ui_interface->addCheckButton("MXxposOn", &fCheckbox49);
		ui_interface->declare(&fCheckbox51, "49", "");
		ui_interface->declare(&fCheckbox51, "motionName", "MXyraw");
		ui_interface->addCheckButton("MXyrawOn", &fCheckbox51);
		ui_interface->declare(&fCheckbox52, "50", "");
		ui_interface->declare(&fCheckbox52, "motionName", "MXyneg");
		ui_interface->addCheckButton("MXynegOn", &fCheckbox52);
		ui_interface->declare(&fCheckbox53, "51", "");
		ui_interface->declare(&fCheckbox53, "motionName", "MXypos");
		ui_interface->addCheckButton("MXyposOn", &fCheckbox53);
		ui_interface->declare(&fCheckbox54, "52", "");
		ui_interface->declare(&fCheckbox54, "motionName", "MXzraw");
		ui_interface->addCheckButton("MXzrawOn", &fCheckbox54);
		ui_interface->declare(&fCheckbox55, "53", "");
		ui_interface->declare(&fCheckbox55, "motionName", "MXzneg");
		ui_interface->addCheckButton("MXznegOn", &fCheckbox55);
		ui_interface->declare(&fCheckbox56, "54", "");
		ui_interface->declare(&fCheckbox56, "motionName", "MXzpos");
		ui_interface->addCheckButton("MXzposOn", &fCheckbox56);
		ui_interface->declare(&fCheckbox57, "55", "");
		ui_interface->declare(&fCheckbox57, "motionName", "MYxraw");
		ui_interface->addCheckButton("MYxrawOn", &fCheckbox57);
		ui_interface->declare(&fCheckbox58, "56", "");
		ui_interface->declare(&fCheckbox58, "motionName", "MYxneg");
		ui_interface->addCheckButton("MYxnegOn", &fCheckbox58);
		ui_interface->declare(&fCheckbox59, "57", "");
		ui_interface->declare(&fCheckbox59, "motionName", "MYxpos");
		ui_interface->addCheckButton("MYxposOn", &fCheckbox59);
		ui_interface->declare(&fCheckbox61, "58", "");
		ui_interface->declare(&fCheckbox61, "motionName", "MYyraw");
		ui_interface->addCheckButton("MYyrawOn", &fCheckbox61);
		ui_interface->declare(&fCheckbox62, "59", "");
		ui_interface->declare(&fCheckbox62, "motionName", "MYyneg");
		ui_interface->addCheckButton("MYynegOn", &fCheckbox62);
		ui_interface->declare(&fCheckbox63, "60", "");
		ui_interface->declare(&fCheckbox63, "motionName", "MYypos");
		ui_interface->addCheckButton("MYyposOn", &fCheckbox63);
		ui_interface->declare(&fCheckbox64, "61", "");
		ui_interface->declare(&fCheckbox64, "motionName", "MYzraw");
		ui_interface->addCheckButton("MYzrawOn", &fCheckbox64);
		ui_interface->declare(&fCheckbox65, "62", "");
		ui_interface->declare(&fCheckbox65, "motionName", "MYzneg");
		ui_interface->addCheckButton("MYznegOn", &fCheckbox65);
		ui_interface->declare(&fCheckbox66, "63", "");
		ui_interface->declare(&fCheckbox66, "motionName", "MYzpos");
		ui_interface->addCheckButton("MYzposOn", &fCheckbox66);
		ui_interface->declare(&fCheckbox67, "64", "");
		ui_interface->declare(&fCheckbox67, "motionName", "MZxraw");
		ui_interface->addCheckButton("MZxrawOn", &fCheckbox67);
		ui_interface->declare(&fCheckbox68, "65", "");
		ui_interface->declare(&fCheckbox68, "motionName", "MZxneg");
		ui_interface->addCheckButton("MZxnegOn", &fCheckbox68);
		ui_interface->declare(&fCheckbox69, "66", "");
		ui_interface->declare(&fCheckbox69, "motionName", "MZxpos");
		ui_interface->addCheckButton("MZxposOn", &fCheckbox69);
		ui_interface->declare(&fCheckbox71, "67", "");
		ui_interface->declare(&fCheckbox71, "motionName", "MZyraw");
		ui_interface->addCheckButton("MZyrawOn", &fCheckbox71);
		ui_interface->declare(&fCheckbox72, "68", "");
		ui_interface->declare(&fCheckbox72, "motionName", "MZyneg");
		ui_interface->addCheckButton("MZynegOn", &fCheckbox72);
		ui_interface->declare(&fCheckbox73, "69", "");
		ui_interface->declare(&fCheckbox73, "motionName", "MZypos");
		ui_interface->addCheckButton("MZyposOn", &fCheckbox73);
		ui_interface->declare(&fCheckbox74, "70", "");
		ui_interface->declare(&fCheckbox74, "motionName", "MZzraw");
		ui_interface->addCheckButton("MZzrawOn", &fCheckbox74);
		ui_interface->declare(&fCheckbox75, "71", "");
		ui_interface->declare(&fCheckbox75, "motionName", "MZzneg");
		ui_interface->addCheckButton("MZznegOn", &fCheckbox75);
		ui_interface->declare(&fCheckbox76, "72", "");
		ui_interface->declare(&fCheckbox76, "motionName", "MZzpos");
		ui_interface->addCheckButton("MZzposOn", &fCheckbox76);
		ui_interface->declare(&fCheckbox50, "73", "");
		ui_interface->declare(&fCheckbox50, "motionName", "AmpX");
		ui_interface->addCheckButton("AmpXOn", &fCheckbox50);
		ui_interface->declare(&fCheckbox60, "74", "");
		ui_interface->declare(&fCheckbox60, "motionName", "AmpY");
		ui_interface->addCheckButton("AmpYOn", &fCheckbox60);
		ui_interface->declare(&fCheckbox70, "75", "");
		ui_interface->declare(&fCheckbox70, "motionName", "AmpZ");
		ui_interface->addCheckButton("AmpZOn", &fCheckbox70);
		ui_interface->declare(&fCheckbox38, "76", "");
		ui_interface->declare(&fCheckbox38, "motionName", "gyro_xy");
		ui_interface->addCheckButton("gyro_xyOn", &fCheckbox38);
		ui_interface->declare(&fHslider24, "acc", "0 0 -30 0 30");
		ui_interface->declare(&fHslider24, "hidden", "1");
		ui_interface->addHorizontalSlider("acc_x", &fHslider24, FAUSTFLOAT(0.0f), FAUSTFLOAT(-1.0f), FAUSTFLOAT(1.0f), FAUSTFLOAT(0.001f));
		ui_interface->declare(&fHslider28, "acc", "1 0 -30 0 30");
		ui_interface->declare(&fHslider28, "hidden", "1");
		ui_interface->addHorizontalSlider("acc_y", &fHslider28, FAUSTFLOAT(0.0f), FAUSTFLOAT(-1.0f), FAUSTFLOAT(1.0f), FAUSTFLOAT(0.001f));
		ui_interface->declare(&fHslider29, "acc", "2 0 -30 0 30");
		ui_interface->declare(&fHslider29, "hidden", "1");
		ui_interface->addHorizontalSlider("acc_z", &fHslider29, FAUSTFLOAT(0.0f), FAUSTFLOAT(-1.0f), FAUSTFLOAT(1.0f), FAUSTFLOAT(0.001f));
		ui_interface->declare(&fHslider31, "gyr", "0 0 -35 0 35");
		ui_interface->declare(&fHslider31, "hidden", "1");
		ui_interface->addHorizontalSlider("gx", &fHslider31, FAUSTFLOAT(0.0f), FAUSTFLOAT(-1.0f), FAUSTFLOAT(1.0f), FAUSTFLOAT(0.001f));
		ui_interface->declare(&fHslider35, "gyr", "1 0 -35 0 35");
		ui_interface->declare(&fHslider35, "hidden", "1");
		ui_interface->addHorizontalSlider("gy", &fHslider35, FAUSTFLOAT(0.0f), FAUSTFLOAT(-1.0f), FAUSTFLOAT(1.0f), FAUSTFLOAT(0.001f));
		ui_interface->declare(&fHslider36, "gyr", "2 0 -35 0 35");
		ui_interface->declare(&fHslider36, "hidden", "1");
		ui_interface->addHorizontalSlider("gz", &fHslider36, FAUSTFLOAT(0.0f), FAUSTFLOAT(-1.0f), FAUSTFLOAT(1.0f), FAUSTFLOAT(0.001f));
		ui_interface->declare(&fHslider13, "acc", "0 1 -10 0 10");
		ui_interface->declare(&fHslider13, "hidden", "1");
		ui_interface->addHorizontalSlider("ixn", &fHslider13, FAUSTFLOAT(0.0f), FAUSTFLOAT(-1.0f), FAUSTFLOAT(1.0f), FAUSTFLOAT(0.001f));
		ui_interface->declare(&fHslider10, "acc", "0 0 -10 0 10");
		ui_interface->declare(&fHslider10, "hidden", "1");
		ui_interface->addHorizontalSlider("ixp", &fHslider10, FAUSTFLOAT(0.0f), FAUSTFLOAT(-1.0f), FAUSTFLOAT(1.0f), FAUSTFLOAT(0.001f));
		ui_interface->declare(&fHslider14, "acc", "1 1 -10 0 10");
		ui_interface->declare(&fHslider14, "hidden", "1");
		ui_interface->addHorizontalSlider("iyn", &fHslider14, FAUSTFLOAT(0.0f), FAUSTFLOAT(-1.0f), FAUSTFLOAT(1.0f), FAUSTFLOAT(0.001f));
		ui_interface->declare(&fHslider11, "acc", "1 0 -10 0 10");
		ui_interface->declare(&fHslider11, "hidden", "1");
		ui_interface->addHorizontalSlider("iyp", &fHslider11, FAUSTFLOAT(0.0f), FAUSTFLOAT(-1.0f), FAUSTFLOAT(1.0f), FAUSTFLOAT(0.001f));
		ui_interface->declare(&fHslider15, "acc", "2 1 -10 0 10");
		ui_interface->declare(&fHslider15, "hidden", "1");
		ui_interface->addHorizontalSlider("izn", &fHslider15, FAUSTFLOAT(0.0f), FAUSTFLOAT(-1.0f), FAUSTFLOAT(1.0f), FAUSTFLOAT(0.001f));
		ui_interface->declare(&fHslider12, "acc", "2 0 -10 0 10");
		ui_interface->declare(&fHslider12, "hidden", "1");
		ui_interface->addHorizontalSlider("izp", &fHslider12, FAUSTFLOAT(0.0f), FAUSTFLOAT(-1.0f), FAUSTFLOAT(1.0f), FAUSTFLOAT(0.001f));
		ui_interface->declare(&fHslider20, "acc", "0 1 -10 0 10");
		ui_interface->declare(&fHslider20, "hidden", "1");
		ui_interface->addHorizontalSlider("pixn", &fHslider20, FAUSTFLOAT(0.0f), FAUSTFLOAT(-1.0f), FAUSTFLOAT(1.0f), FAUSTFLOAT(0.001f));
		ui_interface->declare(&fHslider17, "acc", "0 0 -10 0 10");
		ui_interface->declare(&fHslider17, "hidden", "1");
		ui_interface->addHorizontalSlider("pixp", &fHslider17, FAUSTFLOAT(0.0f), FAUSTFLOAT(-1.0f), FAUSTFLOAT(1.0f), FAUSTFLOAT(0.001f));
		ui_interface->declare(&fHslider21, "acc", "1 1 -10 0 10");
		ui_interface->declare(&fHslider21, "hidden", "1");
		ui_interface->addHorizontalSlider("piyn", &fHslider21, FAUSTFLOAT(0.0f), FAUSTFLOAT(-1.0f), FAUSTFLOAT(1.0f), FAUSTFLOAT(0.001f));
		ui_interface->declare(&fHslider18, "acc", "1 0 -10 0 10");
		ui_interface->declare(&fHslider18, "hidden", "1");
		ui_interface->addHorizontalSlider("piyp", &fHslider18, FAUSTFLOAT(0.0f), FAUSTFLOAT(-1.0f), FAUSTFLOAT(1.0f), FAUSTFLOAT(0.001f));
		ui_interface->declare(&fHslider22, "acc", "2 1 -10 0 10");
		ui_interface->declare(&fHslider22, "hidden", "1");
		ui_interface->addHorizontalSlider("pizn", &fHslider22, FAUSTFLOAT(0.0f), FAUSTFLOAT(-1.0f), FAUSTFLOAT(1.0f), FAUSTFLOAT(0.001f));
		ui_interface->declare(&fHslider19, "acc", "2 0 -10 0 10");
		ui_interface->declare(&fHslider19, "hidden", "1");
		ui_interface->addHorizontalSlider("pizp", &fHslider19, FAUSTFLOAT(0.0f), FAUSTFLOAT(-1.0f), FAUSTFLOAT(1.0f), FAUSTFLOAT(0.001f));
		ui_interface->declare(&fHslider6, "acc", "0 1 -30 0 30");
		ui_interface->declare(&fHslider6, "hidden", "1");
		ui_interface->addHorizontalSlider("sxn", &fHslider6, FAUSTFLOAT(0.0f), FAUSTFLOAT(-3.0f), FAUSTFLOAT(3.0f), FAUSTFLOAT(0.0001f));
		ui_interface->declare(&fHslider1, "acc", "0 0 -30 0 30");
		ui_interface->declare(&fHslider1, "hidden", "1");
		ui_interface->addHorizontalSlider("sxp", &fHslider1, FAUSTFLOAT(0.0f), FAUSTFLOAT(-3.0f), FAUSTFLOAT(3.0f), FAUSTFLOAT(0.0001f));
		ui_interface->declare(&fHslider7, "acc", "1 1 -30 0 30");
		ui_interface->declare(&fHslider7, "hidden", "1");
		ui_interface->addHorizontalSlider("syn", &fHslider7, FAUSTFLOAT(0.0f), FAUSTFLOAT(-3.0f), FAUSTFLOAT(3.0f), FAUSTFLOAT(0.0001f));
		ui_interface->declare(&fHslider4, "acc", "1 0 -30 0 30");
		ui_interface->declare(&fHslider4, "hidden", "1");
		ui_interface->addHorizontalSlider("syp", &fHslider4, FAUSTFLOAT(0.0f), FAUSTFLOAT(-3.0f), FAUSTFLOAT(3.0f), FAUSTFLOAT(0.0001f));
		ui_interface->declare(&fHslider8, "acc", "2 1 -30 0 30");
		ui_interface->declare(&fHslider8, "hidden", "1");
		ui_interface->addHorizontalSlider("szn", &fHslider8, FAUSTFLOAT(0.0f), FAUSTFLOAT(-3.0f), FAUSTFLOAT(3.0f), FAUSTFLOAT(0.0001f));
		ui_interface->declare(&fHslider5, "acc", "2 0 -30 0 30");
		ui_interface->declare(&fHslider5, "hidden", "1");
		ui_interface->addHorizontalSlider("szp", &fHslider5, FAUSTFLOAT(0.0f), FAUSTFLOAT(-3.0f), FAUSTFLOAT(3.0f), FAUSTFLOAT(0.0001f));
		ui_interface->closeBox();
	}

	virtual void compute(int count, FAUSTFLOAT** RESTRICT inputs, FAUSTFLOAT** RESTRICT outputs) {
		FAUSTFLOAT* input0 = inputs[0];
		FAUSTFLOAT* input1 = inputs[1];
		FAUSTFLOAT* input2 = inputs[2];
		FAUSTFLOAT* input3 = inputs[3];
		FAUSTFLOAT* input4 = inputs[4];
		FAUSTFLOAT* input5 = inputs[5];
		FAUSTFLOAT* input6 = inputs[6];
		FAUSTFLOAT* input7 = inputs[7];
		FAUSTFLOAT* input8 = inputs[8];
		FAUSTFLOAT* input9 = inputs[9];
		FAUSTFLOAT* input10 = inputs[10];
		FAUSTFLOAT* input11 = inputs[11];
		FAUSTFLOAT* input12 = inputs[12];
		FAUSTFLOAT* input13 = inputs[13];
		FAUSTFLOAT* input14 = inputs[14];
		FAUSTFLOAT* input15 = inputs[15];
		FAUSTFLOAT* input16 = inputs[16];
		FAUSTFLOAT* input17 = inputs[17];
		FAUSTFLOAT* input18 = inputs[18];
		FAUSTFLOAT* input19 = inputs[19];
		FAUSTFLOAT* input20 = inputs[20];
		FAUSTFLOAT* input21 = inputs[21];
		FAUSTFLOAT* input22 = inputs[22];
		FAUSTFLOAT* input23 = inputs[23];
		FAUSTFLOAT* input24 = inputs[24];
		FAUSTFLOAT* input25 = inputs[25];
		FAUSTFLOAT* input26 = inputs[26];
		FAUSTFLOAT* output0 = outputs[0];
		FAUSTFLOAT* output1 = outputs[1];
		FAUSTFLOAT* output2 = outputs[2];
		FAUSTFLOAT* output3 = outputs[3];
		FAUSTFLOAT* output4 = outputs[4];
		FAUSTFLOAT* output5 = outputs[5];
		FAUSTFLOAT* output6 = outputs[6];
		FAUSTFLOAT* output7 = outputs[7];
		FAUSTFLOAT* output8 = outputs[8];
		FAUSTFLOAT* output9 = outputs[9];
		FAUSTFLOAT* output10 = outputs[10];
		FAUSTFLOAT* output11 = outputs[11];
		FAUSTFLOAT* output12 = outputs[12];
		FAUSTFLOAT* output13 = outputs[13];
		FAUSTFLOAT* output14 = outputs[14];
		FAUSTFLOAT* output15 = outputs[15];
		FAUSTFLOAT* output16 = outputs[16];
		FAUSTFLOAT* output17 = outputs[17];
		FAUSTFLOAT* output18 = outputs[18];
		FAUSTFLOAT* output19 = outputs[19];
		FAUSTFLOAT* output20 = outputs[20];
		FAUSTFLOAT* output21 = outputs[21];
		FAUSTFLOAT* output22 = outputs[22];
		FAUSTFLOAT* output23 = outputs[23];
		FAUSTFLOAT* output24 = outputs[24];
		FAUSTFLOAT* output25 = outputs[25];
		FAUSTFLOAT* output26 = outputs[26];
		FAUSTFLOAT* output27 = outputs[27];
		FAUSTFLOAT* output28 = outputs[28];
		FAUSTFLOAT* output29 = outputs[29];
		FAUSTFLOAT* output30 = outputs[30];
		FAUSTFLOAT* output31 = outputs[31];
		FAUSTFLOAT* output32 = outputs[32];
		FAUSTFLOAT* output33 = outputs[33];
		FAUSTFLOAT* output34 = outputs[34];
		FAUSTFLOAT* output35 = outputs[35];
		FAUSTFLOAT* output36 = outputs[36];
		FAUSTFLOAT* output37 = outputs[37];
		FAUSTFLOAT* output38 = outputs[38];
		FAUSTFLOAT* output39 = outputs[39];
		FAUSTFLOAT* output40 = outputs[40];
		FAUSTFLOAT* output41 = outputs[41];
		FAUSTFLOAT* output42 = outputs[42];
		FAUSTFLOAT* output43 = outputs[43];
		FAUSTFLOAT* output44 = outputs[44];
		FAUSTFLOAT* output45 = outputs[45];
		FAUSTFLOAT* output46 = outputs[46];
		FAUSTFLOAT* output47 = outputs[47];
		FAUSTFLOAT* output48 = outputs[48];
		FAUSTFLOAT* output49 = outputs[49];
		FAUSTFLOAT* output50 = outputs[50];
		FAUSTFLOAT* output51 = outputs[51];
		FAUSTFLOAT* output52 = outputs[52];
		FAUSTFLOAT* output53 = outputs[53];
		FAUSTFLOAT* output54 = outputs[54];
		FAUSTFLOAT* output55 = outputs[55];
		FAUSTFLOAT* output56 = outputs[56];
		FAUSTFLOAT* output57 = outputs[57];
		FAUSTFLOAT* output58 = outputs[58];
		FAUSTFLOAT* output59 = outputs[59];
		FAUSTFLOAT* output60 = outputs[60];
		FAUSTFLOAT* output61 = outputs[61];
		FAUSTFLOAT* output62 = outputs[62];
		FAUSTFLOAT* output63 = outputs[63];
		FAUSTFLOAT* output64 = outputs[64];
		FAUSTFLOAT* output65 = outputs[65];
		FAUSTFLOAT* output66 = outputs[66];
		FAUSTFLOAT* output67 = outputs[67];
		FAUSTFLOAT* output68 = outputs[68];
		FAUSTFLOAT* output69 = outputs[69];
		FAUSTFLOAT* output70 = outputs[70];
		FAUSTFLOAT* output71 = outputs[71];
		FAUSTFLOAT* output72 = outputs[72];
		FAUSTFLOAT* output73 = outputs[73];
		FAUSTFLOAT* output74 = outputs[74];
		FAUSTFLOAT* output75 = outputs[75];
		FAUSTFLOAT* output76 = outputs[76];
		float fSlow0 = float(fCheckbox0);
		int iSlow1 = fSlow0 != 0.0f;
		float fSlow2 = 1.0f / std::tan(fConst1 * float(fHslider0));
		float fSlow3 = 1.0f / (fSlow2 + 1.0f);
		float fSlow4 = 1.0f - fSlow2;
		float fSlow5 = std::max<float>(0.0f, float(fHslider1));
		float fSlow6 = float(fHslider2);
		int iTemp0 = iTempPerm0;
		int iTemp1 = iTempPerm1;
		int iTemp2 = iTempPerm2;
		float fSlow7 = float(fHslider3);
		int iTemp3 = iTempPerm3;
		float fTemp4 = fTempPerm4;
		float fSlow8 = float(fCheckbox1);
		int iSlow9 = fSlow8 != 0.0f;
		float fSlow10 = std::max<float>(0.0f, float(fHslider4));
		int iTemp5 = iTempPerm5;
		int iTemp6 = iTempPerm6;
		int iTemp7 = iTempPerm7;
		int iTemp8 = iTempPerm8;
		float fTemp9 = fTempPerm9;
		float fSlow11 = float(fCheckbox2);
		int iSlow12 = fSlow11 != 0.0f;
		float fSlow13 = std::max<float>(0.0f, float(fHslider5));
		int iTemp10 = iTempPerm10;
		int iTemp11 = iTempPerm11;
		int iTemp12 = iTempPerm12;
		int iTemp13 = iTempPerm13;
		float fTemp14 = fTempPerm14;
		float fSlow14 = float(fCheckbox3);
		int iSlow15 = fSlow14 != 0.0f;
		float fSlow16 = std::max<float>(0.0f, float(fHslider6));
		int iTemp15 = iTempPerm15;
		int iTemp16 = iTempPerm16;
		int iTemp17 = iTempPerm17;
		int iTemp18 = iTempPerm18;
		float fTemp19 = fTempPerm19;
		float fSlow17 = float(fCheckbox4);
		int iSlow18 = fSlow17 != 0.0f;
		float fSlow19 = std::max<float>(0.0f, float(fHslider7));
		int iTemp20 = iTempPerm20;
		int iTemp21 = iTempPerm21;
		int iTemp22 = iTempPerm22;
		int iTemp23 = iTempPerm23;
		float fTemp24 = fTempPerm24;
		float fSlow20 = float(fCheckbox5);
		int iSlow21 = fSlow20 != 0.0f;
		float fSlow22 = std::max<float>(0.0f, float(fHslider8));
		int iTemp25 = iTempPerm25;
		int iTemp26 = iTempPerm26;
		int iTemp27 = iTempPerm27;
		int iTemp28 = iTempPerm28;
		float fTemp29 = fTempPerm29;
		float fSlow23 = float(fCheckbox6);
		int iSlow24 = fSlow23 != 0.0f;
		float fSlow25 = float(fCheckbox7);
		int iSlow26 = fSlow25 != 0.0f;
		float fSlow27 = float(fCheckbox8);
		int iSlow28 = fSlow27 != 0.0f;
		float fSlow29 = 1.0f / std::tan(fConst1 * float(fHslider9));
		float fSlow30 = 1.0f / (fSlow29 + 1.0f);
		float fSlow31 = 1.0f - fSlow29;
		float fSlow32 = std::max<float>(0.0f, float(fHslider10));
		float fTemp30 = fTempPerm30;
		float fTemp31 = fTempPerm31;
		float fSlow33 = float(fCheckbox9);
		int iSlow34 = fSlow33 != 0.0f;
		float fSlow35 = float(fCheckbox10);
		int iSlow36 = fSlow35 != 0.0f;
		float fSlow37 = float(fCheckbox11);
		int iSlow38 = fSlow37 != 0.0f;
		float fSlow39 = std::max<float>(0.0f, float(fHslider11));
		float fTemp32 = fTempPerm32;
		float fTemp33 = fTempPerm33;
		float fSlow40 = float(fCheckbox12);
		int iSlow41 = fSlow40 != 0.0f;
		float fSlow42 = float(fCheckbox13);
		int iSlow43 = fSlow42 != 0.0f;
		float fSlow44 = float(fCheckbox14);
		int iSlow45 = fSlow44 != 0.0f;
		float fSlow46 = std::max<float>(0.0f, float(fHslider12));
		float fTemp34 = fTempPerm34;
		float fTemp35 = fTempPerm35;
		float fSlow47 = float(fCheckbox15);
		int iSlow48 = fSlow47 != 0.0f;
		float fSlow49 = std::max<float>(0.0f, float(fHslider13));
		float fTemp36 = fTempPerm36;
		float fTemp37 = fTempPerm37;
		float fSlow50 = float(fCheckbox16);
		int iSlow51 = fSlow50 != 0.0f;
		float fSlow52 = std::max<float>(0.0f, float(fHslider14));
		float fTemp38 = fTempPerm38;
		float fTemp39 = fTempPerm39;
		float fSlow53 = float(fCheckbox17);
		int iSlow54 = fSlow53 != 0.0f;
		float fSlow55 = std::max<float>(0.0f, float(fHslider15));
		float fTemp40 = fTempPerm40;
		float fTemp41 = fTempPerm41;
		float fSlow56 = float(fCheckbox18);
		int iSlow57 = fSlow56 != 0.0f;
		float fSlow58 = float(fHslider16);
		float fSlow59 = fSlow58 + 1.0f;
		float fSlow60 = float(fHslider17);
		float fTemp42 = fTempPerm42;
		float fSlow61 = float(fCheckbox19);
		int iSlow62 = fSlow61 != 0.0f;
		float fSlow63 = float(fHslider18);
		float fTemp43 = fTempPerm43;
		float fSlow64 = float(fCheckbox20);
		int iSlow65 = fSlow64 != 0.0f;
		float fSlow66 = float(fHslider19);
		float fTemp44 = fTempPerm44;
		float fSlow67 = float(fCheckbox21);
		int iSlow68 = fSlow67 != 0.0f;
		float fSlow69 = float(fHslider20);
		float fTemp45 = fTempPerm45;
		float fSlow70 = float(fCheckbox22);
		int iSlow71 = fSlow70 != 0.0f;
		float fSlow72 = float(fHslider21);
		float fTemp46 = fTempPerm46;
		float fSlow73 = float(fCheckbox23);
		int iSlow74 = fSlow73 != 0.0f;
		float fSlow75 = float(fHslider22);
		float fTemp47 = fTempPerm47;
		float fSlow76 = float(fCheckbox24);
		int iSlow77 = fSlow76 != 0.0f;
		float fSlow78 = float(fHslider23);
		float fSlow79 = float(fCheckbox25);
		int iSlow80 = fSlow79 != 0.0f;
		float fSlow81 = float(fCheckbox26);
		int iSlow82 = fSlow81 != 0.0f;
		float fSlow83 = float(fCheckbox27);
		int iSlow84 = fSlow83 != 0.0f;
		float fSlow85 = float(fHslider24);
		float fSlow86 = float(fHslider25);
		float fTemp48 = fTempPerm48;
		float fSlow87 = 0.001f * float(fHslider26);
		int iSlow88 = std::fabs(fSlow87) < 1.1920929e-07f;
		float fSlow89 = ((iSlow88) ? 0.0f : std::exp(-(fConst2 / ((iSlow88) ? 1.0f : fSlow87))));
		float fSlow90 = 0.001f * float(fHslider27);
		int iSlow91 = std::fabs(fSlow90) < 1.1920929e-07f;
		float fSlow92 = ((iSlow91) ? 0.0f : std::exp(-(fConst2 / ((iSlow91) ? 1.0f : fSlow90))));
		float fTemp49 = fTempPerm49;
		float fTemp50 = fTempPerm50;
		float fSlow93 = float(fCheckbox28);
		int iSlow94 = fSlow93 != 0.0f;
		float fSlow95 = float(fCheckbox29);
		int iSlow96 = fSlow95 != 0.0f;
		float fSlow97 = float(fCheckbox30);
		int iSlow98 = fSlow97 != 0.0f;
		float fSlow99 = float(fHslider28);
		float fTemp51 = fTempPerm51;
		float fTemp52 = fTempPerm52;
		float fTemp53 = fTempPerm53;
		float fSlow100 = float(fCheckbox31);
		int iSlow101 = fSlow100 != 0.0f;
		float fSlow102 = float(fCheckbox32);
		int iSlow103 = fSlow102 != 0.0f;
		float fSlow104 = float(fCheckbox33);
		int iSlow105 = fSlow104 != 0.0f;
		float fSlow106 = float(fHslider29);
		float fTemp54 = fTempPerm54;
		float fTemp55 = fTempPerm55;
		float fTemp56 = fTempPerm56;
		float fTemp57 = fTempPerm57;
		float fTemp58 = fTempPerm58;
		float fTemp59 = fTempPerm59;
		float fTemp60 = fTempPerm60;
		float fTemp61 = fTempPerm61;
		float fTemp62 = fTempPerm62;
		float fTemp63 = fTempPerm63;
		float fTemp64 = fTempPerm64;
		float fTemp65 = fTempPerm65;
		float fTemp66 = fTempPerm66;
		float fTemp67 = fTempPerm67;
		float fTemp68 = fTempPerm68;
		float fTemp69 = fTempPerm69;
		float fTemp70 = fTempPerm70;
		float fTemp71 = fTempPerm71;
		float fTemp72 = fTempPerm72;
		float fTemp73 = fTempPerm73;
		float fTemp74 = fTempPerm74;
		float fTemp75 = fTempPerm75;
		float fTemp76 = fTempPerm76;
		float fTemp77 = fTempPerm77;
		float fSlow107 = float(fCheckbox34);
		int iSlow108 = fSlow107 != 0.0f;
		float fSlow109 = float(fHslider30);
		float fSlow110 = float(fCheckbox35);
		int iSlow111 = fSlow110 != 0.0f;
		float fSlow112 = float(fCheckbox36);
		int iSlow113 = fSlow112 != 0.0f;
		float fSlow114 = float(fCheckbox37);
		int iSlow115 = fSlow114 != 0.0f;
		float fSlow116 = float(fCheckbox38);
		int iSlow117 = fSlow116 != 0.0f;
		float fSlow118 = fConst6 * float(fHslider31);
		float fSlow119 = float(fHslider32);
		float fTemp78 = fTempPerm78;
		float fSlow120 = 0.001f * float(fHslider33);
		int iSlow121 = std::fabs(fSlow120) < 1.1920929e-07f;
		float fSlow122 = ((iSlow121) ? 0.0f : std::exp(-(fConst2 / ((iSlow121) ? 1.0f : fSlow120))));
		float fSlow123 = 0.001f * float(fHslider34);
		int iSlow124 = std::fabs(fSlow123) < 1.1920929e-07f;
		float fSlow125 = ((iSlow124) ? 0.0f : std::exp(-(fConst2 / ((iSlow124) ? 1.0f : fSlow123))));
		float fTemp79 = fTempPerm79;
		float fTemp80 = fTempPerm80;
		float fSlow126 = float(fCheckbox39);
		int iSlow127 = fSlow126 != 0.0f;
		float fSlow128 = float(fCheckbox40);
		int iSlow129 = fSlow128 != 0.0f;
		float fSlow130 = float(fCheckbox41);
		int iSlow131 = fSlow130 != 0.0f;
		float fSlow132 = fConst6 * float(fHslider35);
		float fTemp81 = fTempPerm81;
		float fTemp82 = fTempPerm82;
		float fTemp83 = fTempPerm83;
		float fSlow133 = float(fCheckbox42);
		int iSlow134 = fSlow133 != 0.0f;
		float fSlow135 = float(fCheckbox43);
		int iSlow136 = fSlow135 != 0.0f;
		float fSlow137 = float(fCheckbox44);
		int iSlow138 = fSlow137 != 0.0f;
		float fSlow139 = fConst6 * float(fHslider36);
		float fTemp84 = fTempPerm84;
		float fTemp85 = fTempPerm85;
		float fTemp86 = fTempPerm86;
		float fTemp87 = fTempPerm87;
		float fTemp88 = fTempPerm88;
		float fTemp89 = fTempPerm89;
		float fTemp90 = fTempPerm90;
		float fTemp91 = fTempPerm91;
		float fTemp92 = fTempPerm92;
		float fTemp93 = fTempPerm93;
		float fTemp94 = fTempPerm94;
		float fTemp95 = fTempPerm95;
		float fTemp96 = fTempPerm96;
		float fTemp97 = fTempPerm97;
		float fTemp98 = fTempPerm98;
		float fTemp99 = fTempPerm99;
		float fTemp100 = fTempPerm100;
		float fTemp101 = fTempPerm101;
		float fTemp102 = fTempPerm102;
		float fTemp103 = fTempPerm103;
		float fTemp104 = fTempPerm104;
		float fTemp105 = fTempPerm105;
		float fTemp106 = fTempPerm106;
		float fTemp107 = fTempPerm107;
		float fTemp108 = fTempPerm108;
		float fTemp109 = fTempPerm109;
		float fTemp110 = fTempPerm110;
		float fTemp111 = fTempPerm111;
		float fTemp112 = fTempPerm112;
		float fTemp113 = fTempPerm113;
		float fTemp114 = fTempPerm114;
		float fSlow140 = float(fCheckbox45);
		int iSlow141 = fSlow140 != 0.0f;
		float fTemp115 = fTempPerm115;
		float fSlow142 = float(fCheckbox46);
		int iSlow143 = fSlow142 != 0.0f;
		float fTemp116 = fTempPerm116;
		float fSlow144 = float(fCheckbox47);
		int iSlow145 = fSlow144 != 0.0f;
		float fSlow146 = float(fHslider37);
		float fSlow147 = fSlow146 * fSlow144;
		float fSlow148 = float(fCheckbox48);
		int iSlow149 = fSlow148 != 0.0f;
		float fSlow150 = float(fCheckbox49);
		int iSlow151 = fSlow150 != 0.0f;
		float fSlow152 = float(fCheckbox50);
		int iSlow153 = fSlow152 != 0.0f;
		float fTemp117 = fTempPerm117;
		float fTemp118 = fTempPerm118;
		float fTemp119 = fTempPerm119;
		float fSlow154 = fSlow146 * fSlow150;
		float fTemp120 = fTempPerm120;
		float fSlow155 = float(fCheckbox51);
		int iSlow156 = fSlow155 != 0.0f;
		float fSlow157 = fSlow146 * fSlow155;
		float fSlow158 = float(fCheckbox52);
		int iSlow159 = fSlow158 != 0.0f;
		float fSlow160 = float(fCheckbox53);
		int iSlow161 = fSlow160 != 0.0f;
		float fTemp121 = fTempPerm121;
		float fTemp122 = fTempPerm122;
		float fTemp123 = fTempPerm123;
		float fSlow162 = fSlow146 * fSlow160;
		float fTemp124 = fTempPerm124;
		float fSlow163 = float(fCheckbox54);
		int iSlow164 = fSlow163 != 0.0f;
		float fSlow165 = fSlow146 * fSlow163;
		float fSlow166 = float(fCheckbox55);
		int iSlow167 = fSlow166 != 0.0f;
		float fSlow168 = float(fCheckbox56);
		int iSlow169 = fSlow168 != 0.0f;
		float fTemp125 = fTempPerm125;
		float fTemp126 = fTempPerm126;
		float fTemp127 = fTempPerm127;
		float fSlow170 = fSlow146 * fSlow168;
		float fTemp128 = fTempPerm128;
		float fSlow171 = float(fCheckbox57);
		int iSlow172 = fSlow171 != 0.0f;
		float fSlow173 = fSlow146 * fSlow171;
		float fSlow174 = float(fCheckbox58);
		int iSlow175 = fSlow174 != 0.0f;
		float fSlow176 = float(fCheckbox59);
		int iSlow177 = fSlow176 != 0.0f;
		float fSlow178 = float(fCheckbox60);
		int iSlow179 = fSlow178 != 0.0f;
		float fTemp129 = fTempPerm129;
		float fTemp130 = fTempPerm130;
		float fTemp131 = fTempPerm131;
		float fSlow180 = fSlow146 * fSlow176;
		float fTemp132 = fTempPerm132;
		float fSlow181 = float(fCheckbox61);
		int iSlow182 = fSlow181 != 0.0f;
		float fSlow183 = fSlow146 * fSlow181;
		float fSlow184 = float(fCheckbox62);
		int iSlow185 = fSlow184 != 0.0f;
		float fSlow186 = float(fCheckbox63);
		int iSlow187 = fSlow186 != 0.0f;
		float fTemp133 = fTempPerm133;
		float fTemp134 = fTempPerm134;
		float fTemp135 = fTempPerm135;
		float fSlow188 = fSlow146 * fSlow186;
		float fTemp136 = fTempPerm136;
		float fSlow189 = float(fCheckbox64);
		int iSlow190 = fSlow189 != 0.0f;
		float fSlow191 = fSlow146 * fSlow189;
		float fSlow192 = float(fCheckbox65);
		int iSlow193 = fSlow192 != 0.0f;
		float fSlow194 = float(fCheckbox66);
		int iSlow195 = fSlow194 != 0.0f;
		float fTemp137 = fTempPerm137;
		float fTemp138 = fTempPerm138;
		float fTemp139 = fTempPerm139;
		float fSlow196 = fSlow146 * fSlow194;
		float fTemp140 = fTempPerm140;
		float fSlow197 = float(fCheckbox67);
		int iSlow198 = fSlow197 != 0.0f;
		float fSlow199 = fSlow146 * fSlow197;
		float fSlow200 = float(fCheckbox68);
		int iSlow201 = fSlow200 != 0.0f;
		float fSlow202 = float(fCheckbox69);
		int iSlow203 = fSlow202 != 0.0f;
		float fSlow204 = float(fCheckbox70);
		int iSlow205 = fSlow204 != 0.0f;
		float fTemp141 = fTempPerm141;
		float fTemp142 = fTempPerm142;
		float fTemp143 = fTempPerm143;
		float fSlow206 = fSlow146 * fSlow202;
		float fTemp144 = fTempPerm144;
		float fSlow207 = float(fCheckbox71);
		int iSlow208 = fSlow207 != 0.0f;
		float fSlow209 = fSlow146 * fSlow207;
		float fSlow210 = float(fCheckbox72);
		int iSlow211 = fSlow210 != 0.0f;
		float fSlow212 = float(fCheckbox73);
		int iSlow213 = fSlow212 != 0.0f;
		float fTemp145 = fTempPerm145;
		float fTemp146 = fTempPerm146;
		float fTemp147 = fTempPerm147;
		float fSlow214 = fSlow146 * fSlow212;
		float fTemp148 = fTempPerm148;
		float fSlow215 = float(fCheckbox74);
		int iSlow216 = fSlow215 != 0.0f;
		float fSlow217 = fSlow146 * fSlow215;
		float fSlow218 = float(fCheckbox75);
		int iSlow219 = fSlow218 != 0.0f;
		float fSlow220 = float(fCheckbox76);
		int iSlow221 = fSlow220 != 0.0f;
		float fTemp149 = fTempPerm149;
		float fTemp150 = fTempPerm150;
		float fTemp151 = fTempPerm151;
		float fSlow222 = fSlow146 * fSlow220;
		float fTemp152 = fTempPerm152;
		float fSlow223 = fSlow146 * fSlow152;
		float fSlow224 = float(fHslider38);
		float fTemp153 = fTempPerm153;
		float fSlow225 = fSlow146 * fSlow178;
		float fSlow226 = float(fHslider39);
		float fTemp154 = fTempPerm154;
		float fSlow227 = fSlow146 * fSlow204;
		float fSlow228 = float(fHslider40);
		float fTemp155 = fTempPerm155;
		float fSlow229 = 5.0f * fSlow116;
		float fTemp156 = fTempPerm156;
		for (int i0 = 0; i0 < count; i0 = i0 + 1) {
			int iRec1 = 0;
			int iRec6 = 0;
			int iRec11 = 0;
			int iRec16 = 0;
			int iRec21 = 0;
			int iRec26 = 0;
			if (iSlow1) {
				fVec0[0] = fSlow5;
				fRec3[0] = -(fSlow3 * (fSlow4 * fRec3[1] - fSlow2 * (fSlow5 - fVec0[1])));
				iTemp0 = fRec3[0] > fSlow6;
				iVec1[0] = iTemp0;
				iTemp1 = iTemp0 > iVec1[1];
				iRec2[0] = ((iTemp1) ? iRec2[1] + 1 : iRec2[1]);
				iTemp2 = ((iRec0[1]) ? ((std::min<int>(1, iRec2[0]) == 1) ? iTemp1 : 0) : 1);
				fRec4[0] = (fConst2 + fRec4[1]) * float(iTemp2);
				iTemp3 = iTemp2 * ((1e+03f * fRec4[0]) < fSlow7);
				iRec0[0] = iTemp3 == 0;
				iRec1 = iTemp3;
				fTemp4 = fSlow0 * float(iRec1);
			}
			output0[i0] = FAUSTFLOAT(fTemp4);
			if (iSlow9) {
				fVec2[0] = fSlow10;
				fRec8[0] = -(fSlow3 * (fSlow4 * fRec8[1] - fSlow2 * (fSlow10 - fVec2[1])));
				iTemp5 = fRec8[0] > fSlow6;
				iVec3[0] = iTemp5;
				iTemp6 = iTemp5 > iVec3[1];
				iRec7[0] = ((iTemp6) ? iRec7[1] + 1 : iRec7[1]);
				iTemp7 = ((iRec5[1]) ? ((std::min<int>(1, iRec7[0]) == 1) ? iTemp6 : 0) : 1);
				fRec9[0] = (fConst2 + fRec9[1]) * float(iTemp7);
				iTemp8 = iTemp7 * ((1e+03f * fRec9[0]) < fSlow7);
				iRec5[0] = iTemp8 == 0;
				iRec6 = iTemp8;
				fTemp9 = fSlow8 * float(iRec6);
			}
			output1[i0] = FAUSTFLOAT(fTemp9);
			if (iSlow12) {
				fVec4[0] = fSlow13;
				fRec13[0] = -(fSlow3 * (fSlow4 * fRec13[1] - fSlow2 * (fSlow13 - fVec4[1])));
				iTemp10 = fRec13[0] > fSlow6;
				iVec5[0] = iTemp10;
				iTemp11 = iTemp10 > iVec5[1];
				iRec12[0] = ((iTemp11) ? iRec12[1] + 1 : iRec12[1]);
				iTemp12 = ((iRec10[1]) ? ((std::min<int>(1, iRec12[0]) == 1) ? iTemp11 : 0) : 1);
				fRec14[0] = (fConst2 + fRec14[1]) * float(iTemp12);
				iTemp13 = iTemp12 * ((1e+03f * fRec14[0]) < fSlow7);
				iRec10[0] = iTemp13 == 0;
				iRec11 = iTemp13;
				fTemp14 = fSlow11 * float(iRec11);
			}
			output2[i0] = FAUSTFLOAT(fTemp14);
			if (iSlow15) {
				fVec6[0] = fSlow16;
				fRec18[0] = -(fSlow3 * (fSlow4 * fRec18[1] - fSlow2 * (fSlow16 - fVec6[1])));
				iTemp15 = fRec18[0] > fSlow6;
				iVec7[0] = iTemp15;
				iTemp16 = iTemp15 > iVec7[1];
				iRec17[0] = ((iTemp16) ? iRec17[1] + 1 : iRec17[1]);
				iTemp17 = ((iRec15[1]) ? ((std::min<int>(1, iRec17[0]) == 1) ? iTemp16 : 0) : 1);
				fRec19[0] = (fConst2 + fRec19[1]) * float(iTemp17);
				iTemp18 = iTemp17 * ((1e+03f * fRec19[0]) < fSlow7);
				iRec15[0] = iTemp18 == 0;
				iRec16 = iTemp18;
				fTemp19 = fSlow14 * float(iRec16);
			}
			output3[i0] = FAUSTFLOAT(fTemp19);
			if (iSlow18) {
				fVec8[0] = fSlow19;
				fRec23[0] = -(fSlow3 * (fSlow4 * fRec23[1] - fSlow2 * (fSlow19 - fVec8[1])));
				iTemp20 = fRec23[0] > fSlow6;
				iVec9[0] = iTemp20;
				iTemp21 = iTemp20 > iVec9[1];
				iRec22[0] = ((iTemp21) ? iRec22[1] + 1 : iRec22[1]);
				iTemp22 = ((iRec20[1]) ? ((std::min<int>(1, iRec22[0]) == 1) ? iTemp21 : 0) : 1);
				fRec24[0] = (fConst2 + fRec24[1]) * float(iTemp22);
				iTemp23 = iTemp22 * ((1e+03f * fRec24[0]) < fSlow7);
				iRec20[0] = iTemp23 == 0;
				iRec21 = iTemp23;
				fTemp24 = fSlow17 * float(iRec21);
			}
			output4[i0] = FAUSTFLOAT(fTemp24);
			if (iSlow21) {
				fVec10[0] = fSlow22;
				fRec28[0] = -(fSlow3 * (fSlow4 * fRec28[1] - fSlow2 * (fSlow22 - fVec10[1])));
				iTemp25 = fRec28[0] > fSlow6;
				iVec11[0] = iTemp25;
				iTemp26 = iTemp25 > iVec11[1];
				iRec27[0] = ((iTemp26) ? iRec27[1] + 1 : iRec27[1]);
				iTemp27 = ((iRec25[1]) ? ((std::min<int>(1, iRec27[0]) == 1) ? iTemp26 : 0) : 1);
				fRec29[0] = (fConst2 + fRec29[1]) * float(iTemp27);
				iTemp28 = iTemp27 * ((1e+03f * fRec29[0]) < fSlow7);
				iRec25[0] = iTemp28 == 0;
				iRec26 = iTemp28;
				fTemp29 = fSlow20 * float(iRec26);
			}
			output5[i0] = FAUSTFLOAT(fTemp29);
			if (iSlow26 | (iSlow28 | iSlow24)) {
				fVec12[0] = fSlow32;
				fRec30[0] = -(fSlow30 * (fSlow31 * fRec30[1] - (fSlow32 + fVec12[1])));
				fTemp30 = std::min<float>(1.0f, std::max<float>(0.0f, fRec30[0]));
			}
			if (iSlow24) {
				fTemp31 = fSlow23 * fTemp30;
			}
			output6[i0] = FAUSTFLOAT(fTemp31);
			if (iSlow36 | (iSlow38 | iSlow34)) {
				fVec13[0] = fSlow39;
				fRec31[0] = -(fSlow30 * (fSlow31 * fRec31[1] - (fSlow39 + fVec13[1])));
				fTemp32 = std::min<float>(1.0f, std::max<float>(0.0f, fRec31[0]));
			}
			if (iSlow34) {
				fTemp33 = fSlow33 * fTemp32;
			}
			output7[i0] = FAUSTFLOAT(fTemp33);
			if (iSlow43 | (iSlow45 | iSlow41)) {
				fVec14[0] = fSlow46;
				fRec32[0] = -(fSlow30 * (fSlow31 * fRec32[1] - (fSlow46 + fVec14[1])));
				fTemp34 = std::min<float>(1.0f, std::max<float>(0.0f, fRec32[0]));
			}
			if (iSlow41) {
				fTemp35 = fSlow40 * fTemp34;
			}
			output8[i0] = FAUSTFLOAT(fTemp35);
			if (iSlow26 | (iSlow28 | iSlow48)) {
				fVec15[0] = fSlow49;
				fRec33[0] = -(fSlow30 * (fSlow31 * fRec33[1] - (fSlow49 + fVec15[1])));
				fTemp36 = std::min<float>(1.0f, std::max<float>(0.0f, fRec33[0]));
			}
			if (iSlow48) {
				fTemp37 = fSlow47 * fTemp36;
			}
			output9[i0] = FAUSTFLOAT(fTemp37);
			if (iSlow36 | (iSlow38 | iSlow51)) {
				fVec16[0] = fSlow52;
				fRec34[0] = -(fSlow30 * (fSlow31 * fRec34[1] - (fSlow52 + fVec16[1])));
				fTemp38 = std::min<float>(1.0f, std::max<float>(0.0f, fRec34[0]));
			}
			if (iSlow51) {
				fTemp39 = fSlow50 * fTemp38;
			}
			output10[i0] = FAUSTFLOAT(fTemp39);
			if (iSlow43 | (iSlow45 | iSlow54)) {
				fVec17[0] = fSlow55;
				fRec35[0] = -(fSlow30 * (fSlow31 * fRec35[1] - (fSlow55 + fVec17[1])));
				fTemp40 = std::min<float>(1.0f, std::max<float>(0.0f, fRec35[0]));
			}
			if (iSlow54) {
				fTemp41 = fSlow53 * fTemp40;
			}
			output11[i0] = FAUSTFLOAT(fTemp41);
			if (iSlow57) {
				fVec18[0] = fSlow60;
				fRec36[0] = -(fSlow30 * (fSlow31 * fRec36[1] - (fSlow60 + fVec18[1])));
				fTemp42 = fSlow56 * std::min<float>(1.0f, std::max<float>(0.0f, fSlow59 * std::max<float>(0.0f, 0.5f * (0.63661975f * std::asin(std::min<float>(1.0f, std::max<float>(-1.0f, fRec36[0]))) + 1.0f) - fSlow58)));
			}
			output12[i0] = FAUSTFLOAT(fTemp42);
			if (iSlow62) {
				fVec19[0] = fSlow63;
				fRec37[0] = -(fSlow30 * (fSlow31 * fRec37[1] - (fSlow63 + fVec19[1])));
				fTemp43 = fSlow61 * std::min<float>(1.0f, std::max<float>(0.0f, fSlow59 * std::max<float>(0.0f, 0.5f * (0.63661975f * std::asin(std::min<float>(1.0f, std::max<float>(-1.0f, fRec37[0]))) + 1.0f) - fSlow58)));
			}
			output13[i0] = FAUSTFLOAT(fTemp43);
			if (iSlow65) {
				fVec20[0] = fSlow66;
				fRec38[0] = -(fSlow30 * (fSlow31 * fRec38[1] - (fSlow66 + fVec20[1])));
				fTemp44 = fSlow64 * std::min<float>(1.0f, std::max<float>(0.0f, fSlow59 * std::max<float>(0.0f, 0.5f * (0.63661975f * std::asin(std::min<float>(1.0f, std::max<float>(-1.0f, fRec38[0]))) + 1.0f) - fSlow58)));
			}
			output14[i0] = FAUSTFLOAT(fTemp44);
			if (iSlow68) {
				fVec21[0] = fSlow69;
				fRec39[0] = -(fSlow30 * (fSlow31 * fRec39[1] - (fSlow69 + fVec21[1])));
				fTemp45 = fSlow67 * std::min<float>(1.0f, std::max<float>(0.0f, fSlow59 * std::max<float>(0.0f, 0.5f * (0.63661975f * std::asin(std::min<float>(1.0f, std::max<float>(-1.0f, fRec39[0]))) + 1.0f) - fSlow58)));
			}
			output15[i0] = FAUSTFLOAT(fTemp45);
			if (iSlow71) {
				fVec22[0] = fSlow72;
				fRec40[0] = -(fSlow30 * (fSlow31 * fRec40[1] - (fSlow72 + fVec22[1])));
				fTemp46 = fSlow70 * std::min<float>(1.0f, std::max<float>(0.0f, fSlow59 * std::max<float>(0.0f, 0.5f * (0.63661975f * std::asin(std::min<float>(1.0f, std::max<float>(-1.0f, fRec40[0]))) + 1.0f) - fSlow58)));
			}
			output16[i0] = FAUSTFLOAT(fTemp46);
			if (iSlow74) {
				fVec23[0] = fSlow75;
				fRec41[0] = -(fSlow30 * (fSlow31 * fRec41[1] - (fSlow75 + fVec23[1])));
				fTemp47 = fSlow73 * std::min<float>(1.0f, std::max<float>(0.0f, fSlow59 * std::max<float>(0.0f, 0.5f * (0.63661975f * std::asin(std::min<float>(1.0f, std::max<float>(-1.0f, fRec41[0]))) + 1.0f) - fSlow58)));
			}
			output17[i0] = FAUSTFLOAT(fTemp47);
			if (iSlow77 | (iSlow80 | (iSlow82 | iSlow84))) {
				fVec24[0] = fSlow85;
				fRec43[0] = fConst4 * (fSlow85 - fVec24[1] + fConst5 * fRec43[1]);
			}
			if (iSlow77) {
				fTemp48 = std::fabs(std::min<float>(1.0f, fSlow78 * std::max<float>(0.0f, std::fabs(fRec43[0]) - fSlow86)));
				fTemp49 = ((fTemp48 > fRec42[1]) ? fSlow92 : fSlow89);
				fRec42[0] = fTemp48 * (1.0f - fTemp49) + fRec42[1] * fTemp49;
				fTemp50 = fSlow76 * fRec42[0];
			}
			output18[i0] = FAUSTFLOAT(fTemp50);
			if (iSlow94 | (iSlow96 | (iSlow98 | iSlow84))) {
				fVec25[0] = fSlow99;
				fRec45[0] = fConst4 * (fSlow99 - fVec25[1] + fConst5 * fRec45[1]);
			}
			if (iSlow94) {
				fTemp51 = std::fabs(std::min<float>(1.0f, fSlow78 * std::max<float>(0.0f, std::fabs(fRec45[0]) - fSlow86)));
				fTemp52 = ((fTemp51 > fRec44[1]) ? fSlow92 : fSlow89);
				fRec44[0] = fTemp51 * (1.0f - fTemp52) + fRec44[1] * fTemp52;
				fTemp53 = fSlow93 * fRec44[0];
			}
			output19[i0] = FAUSTFLOAT(fTemp53);
			if (iSlow101 | (iSlow103 | (iSlow105 | iSlow84))) {
				fVec26[0] = fSlow106;
				fRec47[0] = fConst4 * (fSlow106 - fVec26[1] + fConst5 * fRec47[1]);
			}
			if (iSlow101) {
				fTemp54 = std::fabs(std::min<float>(1.0f, fSlow78 * std::max<float>(0.0f, std::fabs(fRec47[0]) - fSlow86)));
				fTemp55 = ((fTemp54 > fRec46[1]) ? fSlow92 : fSlow89);
				fRec46[0] = fTemp54 * (1.0f - fTemp55) + fRec46[1] * fTemp55;
				fTemp56 = fSlow100 * fRec46[0];
			}
			output20[i0] = FAUSTFLOAT(fTemp56);
			if (iSlow80) {
				fTemp57 = std::fabs(std::min<float>(1.0f, fSlow78 * std::max<float>(0.0f, fRec43[0] - fSlow86)));
				fTemp58 = ((fTemp57 > fRec48[1]) ? fSlow92 : fSlow89);
				fRec48[0] = fTemp57 * (1.0f - fTemp58) + fRec48[1] * fTemp58;
				fTemp59 = fSlow79 * fRec48[0];
			}
			output21[i0] = FAUSTFLOAT(fTemp59);
			if (iSlow96) {
				fTemp60 = std::fabs(std::min<float>(1.0f, fSlow78 * std::max<float>(0.0f, fRec45[0] - fSlow86)));
				fTemp61 = ((fTemp60 > fRec49[1]) ? fSlow92 : fSlow89);
				fRec49[0] = fTemp60 * (1.0f - fTemp61) + fRec49[1] * fTemp61;
				fTemp62 = fSlow95 * fRec49[0];
			}
			output22[i0] = FAUSTFLOAT(fTemp62);
			if (iSlow103) {
				fTemp63 = std::fabs(std::min<float>(1.0f, fSlow78 * std::max<float>(0.0f, fRec47[0] - fSlow86)));
				fTemp64 = ((fTemp63 > fRec50[1]) ? fSlow92 : fSlow89);
				fRec50[0] = fTemp63 * (1.0f - fTemp64) + fRec50[1] * fTemp64;
				fTemp65 = fSlow102 * fRec50[0];
			}
			output23[i0] = FAUSTFLOAT(fTemp65);
			if (iSlow82) {
				fTemp66 = std::fabs(std::min<float>(1.0f, fSlow78 * std::max<float>(0.0f, -(fSlow86 + fRec43[0]))));
				fTemp67 = ((fTemp66 > fRec51[1]) ? fSlow92 : fSlow89);
				fRec51[0] = fTemp66 * (1.0f - fTemp67) + fRec51[1] * fTemp67;
				fTemp68 = fSlow81 * fRec51[0];
			}
			output24[i0] = FAUSTFLOAT(fTemp68);
			if (iSlow98) {
				fTemp69 = std::fabs(std::min<float>(1.0f, fSlow78 * std::max<float>(0.0f, -(fSlow86 + fRec45[0]))));
				fTemp70 = ((fTemp69 > fRec52[1]) ? fSlow92 : fSlow89);
				fRec52[0] = fTemp69 * (1.0f - fTemp70) + fRec52[1] * fTemp70;
				fTemp71 = fSlow97 * fRec52[0];
			}
			output25[i0] = FAUSTFLOAT(fTemp71);
			if (iSlow105) {
				fTemp72 = std::fabs(std::min<float>(1.0f, fSlow78 * std::max<float>(0.0f, -(fSlow86 + fRec47[0]))));
				fTemp73 = ((fTemp72 > fRec53[1]) ? fSlow92 : fSlow89);
				fRec53[0] = fTemp72 * (1.0f - fTemp73) + fRec53[1] * fTemp73;
				fTemp74 = fSlow104 * fRec53[0];
			}
			output26[i0] = FAUSTFLOAT(fTemp74);
			if (iSlow84) {
				fTemp75 = std::fabs(std::min<float>(1.0f, fSlow78 * std::max<float>(0.0f, std::sqrt(mydsp_faustpower2_f(fRec43[0]) + mydsp_faustpower2_f(fRec45[0]) + mydsp_faustpower2_f(fRec47[0])) - fSlow86)));
				fTemp76 = ((fTemp75 > fRec54[1]) ? fSlow92 : fSlow89);
				fRec54[0] = fTemp75 * (1.0f - fTemp76) + fRec54[1] * fTemp76;
				fTemp77 = fSlow83 * fRec54[0];
			}
			output27[i0] = FAUSTFLOAT(fTemp77);
			if (iSlow111 | (iSlow113 | (iSlow108 | (iSlow115 | iSlow117)))) {
				fRec56[0] = fSlow118 + fConst7 * fRec56[1];
			}
			if (iSlow108) {
				fTemp78 = std::fabs(std::min<float>(1.0f, fSlow109 * std::max<float>(0.0f, std::fabs(fRec56[0]) - fSlow119)));
				fTemp79 = ((fTemp78 > fRec55[1]) ? fSlow125 : fSlow122);
				fRec55[0] = fTemp78 * (1.0f - fTemp79) + fRec55[1] * fTemp79;
				fTemp80 = fSlow107 * fRec55[0];
			}
			output28[i0] = FAUSTFLOAT(fTemp80);
			if (iSlow129 | (iSlow131 | (iSlow113 | (iSlow127 | iSlow117)))) {
				fRec58[0] = fSlow132 + fConst7 * fRec58[1];
			}
			if (iSlow127) {
				fTemp81 = std::fabs(std::min<float>(1.0f, fSlow109 * std::max<float>(0.0f, std::fabs(fRec58[0]) - fSlow119)));
				fTemp82 = ((fTemp81 > fRec57[1]) ? fSlow125 : fSlow122);
				fRec57[0] = fTemp81 * (1.0f - fTemp82) + fRec57[1] * fTemp82;
				fTemp83 = fSlow126 * fRec57[0];
			}
			output29[i0] = FAUSTFLOAT(fTemp83);
			if (iSlow136 | (iSlow138 | (iSlow113 | iSlow134))) {
				fRec60[0] = fSlow139 + fConst7 * fRec60[1];
			}
			if (iSlow134) {
				fTemp84 = std::fabs(std::min<float>(1.0f, fSlow109 * std::max<float>(0.0f, std::fabs(fRec60[0]) - fSlow119)));
				fTemp85 = ((fTemp84 > fRec59[1]) ? fSlow125 : fSlow122);
				fRec59[0] = fTemp84 * (1.0f - fTemp85) + fRec59[1] * fTemp85;
				fTemp86 = fSlow133 * fRec59[0];
			}
			output30[i0] = FAUSTFLOAT(fTemp86);
			if (iSlow115) {
				fTemp87 = std::fabs(std::min<float>(1.0f, fSlow109 * std::max<float>(0.0f, fRec56[0] - fSlow119)));
				fTemp88 = ((fTemp87 > fRec61[1]) ? fSlow125 : fSlow122);
				fRec61[0] = fTemp87 * (1.0f - fTemp88) + fRec61[1] * fTemp88;
				fTemp89 = fSlow114 * fRec61[0];
			}
			output31[i0] = FAUSTFLOAT(fTemp89);
			if (iSlow129) {
				fTemp90 = std::fabs(std::min<float>(1.0f, fSlow109 * std::max<float>(0.0f, fRec58[0] - fSlow119)));
				fTemp91 = ((fTemp90 > fRec62[1]) ? fSlow125 : fSlow122);
				fRec62[0] = fTemp90 * (1.0f - fTemp91) + fRec62[1] * fTemp91;
				fTemp92 = fSlow128 * fRec62[0];
			}
			output32[i0] = FAUSTFLOAT(fTemp92);
			if (iSlow136) {
				fTemp93 = std::fabs(std::min<float>(1.0f, fSlow109 * std::max<float>(0.0f, fRec60[0] - fSlow119)));
				fTemp94 = ((fTemp93 > fRec63[1]) ? fSlow125 : fSlow122);
				fRec63[0] = fTemp93 * (1.0f - fTemp94) + fRec63[1] * fTemp94;
				fTemp95 = fSlow135 * fRec63[0];
			}
			output33[i0] = FAUSTFLOAT(fTemp95);
			if (iSlow111) {
				fTemp96 = std::fabs(std::min<float>(1.0f, fSlow109 * std::max<float>(0.0f, -(fSlow119 + fRec56[0]))));
				fTemp97 = ((fTemp96 > fRec64[1]) ? fSlow125 : fSlow122);
				fRec64[0] = fTemp96 * (1.0f - fTemp97) + fRec64[1] * fTemp97;
				fTemp98 = fSlow110 * fRec64[0];
			}
			output34[i0] = FAUSTFLOAT(fTemp98);
			if (iSlow131) {
				fTemp99 = std::fabs(std::min<float>(1.0f, fSlow109 * std::max<float>(0.0f, -(fSlow119 + fRec58[0]))));
				fTemp100 = ((fTemp99 > fRec65[1]) ? fSlow125 : fSlow122);
				fRec65[0] = fTemp99 * (1.0f - fTemp100) + fRec65[1] * fTemp100;
				fTemp101 = fSlow130 * fRec65[0];
			}
			output35[i0] = FAUSTFLOAT(fTemp101);
			if (iSlow138) {
				fTemp102 = std::fabs(std::min<float>(1.0f, fSlow109 * std::max<float>(0.0f, -(fSlow119 + fRec60[0]))));
				fTemp103 = ((fTemp102 > fRec66[1]) ? fSlow125 : fSlow122);
				fRec66[0] = fTemp102 * (1.0f - fTemp103) + fRec66[1] * fTemp103;
				fTemp104 = fSlow137 * fRec66[0];
			}
			output36[i0] = FAUSTFLOAT(fTemp104);
			if (iSlow113 | iSlow117) {
				fTemp105 = mydsp_faustpower2_f(fRec56[0]) + mydsp_faustpower2_f(fRec58[0]);
			}
			if (iSlow113) {
				fTemp106 = std::fabs(std::min<float>(1.0f, fSlow109 * std::max<float>(0.0f, std::sqrt(fTemp105 + mydsp_faustpower2_f(fRec60[0])) - fSlow119)));
				fTemp107 = ((fTemp106 > fRec67[1]) ? fSlow125 : fSlow122);
				fRec67[0] = fTemp106 * (1.0f - fTemp107) + fRec67[1] * fTemp107;
				fTemp108 = fSlow112 * fRec67[0];
			}
			output37[i0] = FAUSTFLOAT(fTemp108);
			if (iSlow26) {
				fTemp109 = fSlow25 * std::min<float>(1.0f, std::max<float>(0.0f, -0.5f * (fTemp36 + (-1.0f - fTemp30))));
			}
			output38[i0] = FAUSTFLOAT(fTemp109);
			if (iSlow36) {
				fTemp110 = fSlow35 * std::min<float>(1.0f, std::max<float>(0.0f, -0.5f * (fTemp38 + (-1.0f - fTemp32))));
			}
			output39[i0] = FAUSTFLOAT(fTemp110);
			if (iSlow43) {
				fTemp111 = fSlow42 * std::min<float>(1.0f, std::max<float>(0.0f, -0.5f * (fTemp40 + (-1.0f - fTemp34))));
			}
			output40[i0] = FAUSTFLOAT(fTemp111);
			if (iSlow28) {
				fTemp112 = fSlow27 * std::min<float>(1.0f, std::max<float>(0.0f, 1.0f - (fTemp30 + fTemp36)));
			}
			output41[i0] = FAUSTFLOAT(fTemp112);
			if (iSlow38) {
				fTemp113 = fSlow37 * std::min<float>(1.0f, std::max<float>(0.0f, 1.0f - (fTemp32 + fTemp38)));
			}
			output42[i0] = FAUSTFLOAT(fTemp113);
			if (iSlow45) {
				fTemp114 = fSlow44 * std::min<float>(1.0f, std::max<float>(0.0f, 1.0f - (fTemp34 + fTemp40)));
			}
			output43[i0] = FAUSTFLOAT(fTemp114);
			if (iSlow141) {
				fTemp115 = fSlow140 * std::min<float>(1.0f, 1.6666666f * std::max<float>(0.0f, 0.5f * (1.0f - float(input6[i0])) + -0.2f));
			}
			output44[i0] = FAUSTFLOAT(fTemp115);
			if (iSlow143) {
				fTemp116 = fSlow142 * std::min<float>(1.0f, 1.6666666f * std::max<float>(0.0f, 0.5f * (1.0f - float(input7[i0])) + -0.2f));
			}
			output45[i0] = FAUSTFLOAT(fTemp116);
			if (iSlow145 | (iSlow149 | (iSlow151 | iSlow153))) {
				fTemp117 = float(input18[i0]);
			}
			if (iSlow145) {
				fTemp118 = fSlow147 * fTemp117;
			}
			output46[i0] = FAUSTFLOAT(fTemp118);
			if (iSlow149) {
				fTemp119 = fSlow148 * std::fabs(fSlow146 * std::min<float>(0.0f, std::max<float>(-1.0f, fTemp117)));
			}
			output47[i0] = FAUSTFLOAT(fTemp119);
			if (iSlow151) {
				fTemp120 = fSlow154 * std::max<float>(0.0f, fTemp117);
			}
			output48[i0] = FAUSTFLOAT(fTemp120);
			if (iSlow156 | (iSlow159 | (iSlow161 | iSlow153))) {
				fTemp121 = float(input19[i0]);
			}
			if (iSlow156) {
				fTemp122 = fSlow157 * fTemp121;
			}
			output49[i0] = FAUSTFLOAT(fTemp122);
			if (iSlow159) {
				fTemp123 = fSlow158 * std::fabs(fSlow146 * std::min<float>(0.0f, std::max<float>(-1.0f, fTemp121)));
			}
			output50[i0] = FAUSTFLOAT(fTemp123);
			if (iSlow161) {
				fTemp124 = fSlow162 * std::max<float>(0.0f, fTemp121);
			}
			output51[i0] = FAUSTFLOAT(fTemp124);
			if (iSlow164 | (iSlow167 | (iSlow169 | iSlow153))) {
				fTemp125 = float(input20[i0]);
			}
			if (iSlow164) {
				fTemp126 = fSlow165 * fTemp125;
			}
			output52[i0] = FAUSTFLOAT(fTemp126);
			if (iSlow167) {
				fTemp127 = fSlow166 * std::fabs(fSlow146 * std::min<float>(0.0f, std::max<float>(-1.0f, fTemp125)));
			}
			output53[i0] = FAUSTFLOAT(fTemp127);
			if (iSlow169) {
				fTemp128 = fSlow170 * std::max<float>(0.0f, fTemp125);
			}
			output54[i0] = FAUSTFLOAT(fTemp128);
			if (iSlow172 | (iSlow175 | (iSlow177 | iSlow179))) {
				fTemp129 = float(input21[i0]);
			}
			if (iSlow172) {
				fTemp130 = fSlow173 * fTemp129;
			}
			output55[i0] = FAUSTFLOAT(fTemp130);
			if (iSlow175) {
				fTemp131 = fSlow174 * std::fabs(fSlow146 * std::min<float>(0.0f, std::max<float>(-1.0f, fTemp129)));
			}
			output56[i0] = FAUSTFLOAT(fTemp131);
			if (iSlow177) {
				fTemp132 = fSlow180 * std::max<float>(0.0f, fTemp129);
			}
			output57[i0] = FAUSTFLOAT(fTemp132);
			if (iSlow182 | (iSlow185 | (iSlow187 | iSlow179))) {
				fTemp133 = float(input22[i0]);
			}
			if (iSlow182) {
				fTemp134 = fSlow183 * fTemp133;
			}
			output58[i0] = FAUSTFLOAT(fTemp134);
			if (iSlow185) {
				fTemp135 = fSlow184 * std::fabs(fSlow146 * std::min<float>(0.0f, std::max<float>(-1.0f, fTemp133)));
			}
			output59[i0] = FAUSTFLOAT(fTemp135);
			if (iSlow187) {
				fTemp136 = fSlow188 * std::max<float>(0.0f, fTemp133);
			}
			output60[i0] = FAUSTFLOAT(fTemp136);
			if (iSlow190 | (iSlow193 | (iSlow195 | iSlow179))) {
				fTemp137 = float(input23[i0]);
			}
			if (iSlow190) {
				fTemp138 = fSlow191 * fTemp137;
			}
			output61[i0] = FAUSTFLOAT(fTemp138);
			if (iSlow193) {
				fTemp139 = fSlow192 * std::fabs(fSlow146 * std::min<float>(0.0f, std::max<float>(-1.0f, fTemp137)));
			}
			output62[i0] = FAUSTFLOAT(fTemp139);
			if (iSlow195) {
				fTemp140 = fSlow196 * std::max<float>(0.0f, fTemp137);
			}
			output63[i0] = FAUSTFLOAT(fTemp140);
			if (iSlow198 | (iSlow201 | (iSlow203 | iSlow205))) {
				fTemp141 = float(input24[i0]);
			}
			if (iSlow198) {
				fTemp142 = fSlow199 * fTemp141;
			}
			output64[i0] = FAUSTFLOAT(fTemp142);
			if (iSlow201) {
				fTemp143 = fSlow200 * std::fabs(fSlow146 * std::min<float>(0.0f, std::max<float>(-1.0f, fTemp141)));
			}
			output65[i0] = FAUSTFLOAT(fTemp143);
			if (iSlow203) {
				fTemp144 = fSlow206 * std::max<float>(0.0f, fTemp141);
			}
			output66[i0] = FAUSTFLOAT(fTemp144);
			if (iSlow208 | (iSlow211 | (iSlow213 | iSlow205))) {
				fTemp145 = float(input25[i0]);
			}
			if (iSlow208) {
				fTemp146 = fSlow209 * fTemp145;
			}
			output67[i0] = FAUSTFLOAT(fTemp146);
			if (iSlow211) {
				fTemp147 = fSlow210 * std::fabs(fSlow146 * std::min<float>(0.0f, std::max<float>(-1.0f, fTemp145)));
			}
			output68[i0] = FAUSTFLOAT(fTemp147);
			if (iSlow213) {
				fTemp148 = fSlow214 * std::max<float>(0.0f, fTemp145);
			}
			output69[i0] = FAUSTFLOAT(fTemp148);
			if (iSlow216 | (iSlow219 | (iSlow221 | iSlow205))) {
				fTemp149 = float(input26[i0]);
			}
			if (iSlow216) {
				fTemp150 = fSlow217 * fTemp149;
			}
			output70[i0] = FAUSTFLOAT(fTemp150);
			if (iSlow219) {
				fTemp151 = fSlow218 * std::fabs(fSlow146 * std::min<float>(0.0f, std::max<float>(-1.0f, fTemp149)));
			}
			output71[i0] = FAUSTFLOAT(fTemp151);
			if (iSlow221) {
				fTemp152 = fSlow222 * std::max<float>(0.0f, fTemp149);
			}
			output72[i0] = FAUSTFLOAT(fTemp152);
			if (iSlow153) {
				fRec68[0] = fConst9 * std::max<float>(0.0f, 1.0f - fSlow224 * std::sqrt(mydsp_faustpower2_f(fTemp117 + -1.0f) + mydsp_faustpower2_f(fTemp121) + mydsp_faustpower2_f(fTemp125))) + fConst8 * fRec68[1];
				fTemp153 = fSlow223 * (1.0f - fRec68[0]);
			}
			output73[i0] = FAUSTFLOAT(fTemp153);
			if (iSlow179) {
				fRec69[0] = fConst9 * std::max<float>(0.0f, 1.0f - fSlow226 * std::sqrt(mydsp_faustpower2_f(fTemp129) + mydsp_faustpower2_f(fTemp133 + -1.0f) + mydsp_faustpower2_f(fTemp137))) + fConst8 * fRec69[1];
				fTemp154 = fSlow225 * (1.0f - fRec69[0]);
			}
			output74[i0] = FAUSTFLOAT(fTemp154);
			if (iSlow205) {
				fRec70[0] = fConst9 * std::max<float>(0.0f, 1.0f - fSlow228 * std::sqrt(mydsp_faustpower2_f(fTemp141) + mydsp_faustpower2_f(fTemp145) + mydsp_faustpower2_f(fTemp149 + -1.0f))) + fConst8 * fRec70[1];
				fTemp155 = fSlow227 * (1.0f - fRec70[0]);
			}
			output75[i0] = FAUSTFLOAT(fTemp155);
			if (iSlow117) {
				fTemp156 = fSlow229 * std::min<float>(1.0f, fSlow109 * std::max<float>(0.0f, std::sqrt(fTemp105) - fSlow119));
			}
			output76[i0] = FAUSTFLOAT(fTemp156);
			if (iSlow1) {
				fVec0[1] = fVec0[0];
				fRec3[1] = fRec3[0];
				iVec1[1] = iVec1[0];
				iRec2[1] = iRec2[0];
				fRec4[1] = fRec4[0];
				iRec0[1] = iRec0[0];
			}
			if (iSlow9) {
				fVec2[1] = fVec2[0];
				fRec8[1] = fRec8[0];
				iVec3[1] = iVec3[0];
				iRec7[1] = iRec7[0];
				fRec9[1] = fRec9[0];
				iRec5[1] = iRec5[0];
			}
			if (iSlow12) {
				fVec4[1] = fVec4[0];
				fRec13[1] = fRec13[0];
				iVec5[1] = iVec5[0];
				iRec12[1] = iRec12[0];
				fRec14[1] = fRec14[0];
				iRec10[1] = iRec10[0];
			}
			if (iSlow15) {
				fVec6[1] = fVec6[0];
				fRec18[1] = fRec18[0];
				iVec7[1] = iVec7[0];
				iRec17[1] = iRec17[0];
				fRec19[1] = fRec19[0];
				iRec15[1] = iRec15[0];
			}
			if (iSlow18) {
				fVec8[1] = fVec8[0];
				fRec23[1] = fRec23[0];
				iVec9[1] = iVec9[0];
				iRec22[1] = iRec22[0];
				fRec24[1] = fRec24[0];
				iRec20[1] = iRec20[0];
			}
			if (iSlow21) {
				fVec10[1] = fVec10[0];
				fRec28[1] = fRec28[0];
				iVec11[1] = iVec11[0];
				iRec27[1] = iRec27[0];
				fRec29[1] = fRec29[0];
				iRec25[1] = iRec25[0];
			}
			if (iSlow26 | (iSlow28 | iSlow24)) {
				fVec12[1] = fVec12[0];
				fRec30[1] = fRec30[0];
			}
			if (iSlow36 | (iSlow38 | iSlow34)) {
				fVec13[1] = fVec13[0];
				fRec31[1] = fRec31[0];
			}
			if (iSlow43 | (iSlow45 | iSlow41)) {
				fVec14[1] = fVec14[0];
				fRec32[1] = fRec32[0];
			}
			if (iSlow26 | (iSlow28 | iSlow48)) {
				fVec15[1] = fVec15[0];
				fRec33[1] = fRec33[0];
			}
			if (iSlow36 | (iSlow38 | iSlow51)) {
				fVec16[1] = fVec16[0];
				fRec34[1] = fRec34[0];
			}
			if (iSlow43 | (iSlow45 | iSlow54)) {
				fVec17[1] = fVec17[0];
				fRec35[1] = fRec35[0];
			}
			if (iSlow57) {
				fVec18[1] = fVec18[0];
				fRec36[1] = fRec36[0];
			}
			if (iSlow62) {
				fVec19[1] = fVec19[0];
				fRec37[1] = fRec37[0];
			}
			if (iSlow65) {
				fVec20[1] = fVec20[0];
				fRec38[1] = fRec38[0];
			}
			if (iSlow68) {
				fVec21[1] = fVec21[0];
				fRec39[1] = fRec39[0];
			}
			if (iSlow71) {
				fVec22[1] = fVec22[0];
				fRec40[1] = fRec40[0];
			}
			if (iSlow74) {
				fVec23[1] = fVec23[0];
				fRec41[1] = fRec41[0];
			}
			if (iSlow77 | (iSlow80 | (iSlow82 | iSlow84))) {
				fVec24[1] = fVec24[0];
				fRec43[1] = fRec43[0];
			}
			if (iSlow77) {
				fRec42[1] = fRec42[0];
			}
			if (iSlow94 | (iSlow96 | (iSlow98 | iSlow84))) {
				fVec25[1] = fVec25[0];
				fRec45[1] = fRec45[0];
			}
			if (iSlow94) {
				fRec44[1] = fRec44[0];
			}
			if (iSlow101 | (iSlow103 | (iSlow105 | iSlow84))) {
				fVec26[1] = fVec26[0];
				fRec47[1] = fRec47[0];
			}
			if (iSlow101) {
				fRec46[1] = fRec46[0];
			}
			if (iSlow80) {
				fRec48[1] = fRec48[0];
			}
			if (iSlow96) {
				fRec49[1] = fRec49[0];
			}
			if (iSlow103) {
				fRec50[1] = fRec50[0];
			}
			if (iSlow82) {
				fRec51[1] = fRec51[0];
			}
			if (iSlow98) {
				fRec52[1] = fRec52[0];
			}
			if (iSlow105) {
				fRec53[1] = fRec53[0];
			}
			if (iSlow84) {
				fRec54[1] = fRec54[0];
			}
			if (iSlow111 | (iSlow113 | (iSlow108 | (iSlow115 | iSlow117)))) {
				fRec56[1] = fRec56[0];
			}
			if (iSlow108) {
				fRec55[1] = fRec55[0];
			}
			if (iSlow129 | (iSlow131 | (iSlow113 | (iSlow127 | iSlow117)))) {
				fRec58[1] = fRec58[0];
			}
			if (iSlow127) {
				fRec57[1] = fRec57[0];
			}
			if (iSlow136 | (iSlow138 | (iSlow113 | iSlow134))) {
				fRec60[1] = fRec60[0];
			}
			if (iSlow134) {
				fRec59[1] = fRec59[0];
			}
			if (iSlow115) {
				fRec61[1] = fRec61[0];
			}
			if (iSlow129) {
				fRec62[1] = fRec62[0];
			}
			if (iSlow136) {
				fRec63[1] = fRec63[0];
			}
			if (iSlow111) {
				fRec64[1] = fRec64[0];
			}
			if (iSlow131) {
				fRec65[1] = fRec65[0];
			}
			if (iSlow138) {
				fRec66[1] = fRec66[0];
			}
			if (iSlow113) {
				fRec67[1] = fRec67[0];
			}
			if (iSlow153) {
				fRec68[1] = fRec68[0];
			}
			if (iSlow179) {
				fRec69[1] = fRec69[0];
			}
			if (iSlow205) {
				fRec70[1] = fRec70[0];
			}
		}
		iTempPerm0 = iTemp0;
		iTempPerm1 = iTemp1;
		iTempPerm2 = iTemp2;
		iTempPerm3 = iTemp3;
		fTempPerm4 = fTemp4;
		iTempPerm5 = iTemp5;
		iTempPerm6 = iTemp6;
		iTempPerm7 = iTemp7;
		iTempPerm8 = iTemp8;
		fTempPerm9 = fTemp9;
		iTempPerm10 = iTemp10;
		iTempPerm11 = iTemp11;
		iTempPerm12 = iTemp12;
		iTempPerm13 = iTemp13;
		fTempPerm14 = fTemp14;
		iTempPerm15 = iTemp15;
		iTempPerm16 = iTemp16;
		iTempPerm17 = iTemp17;
		iTempPerm18 = iTemp18;
		fTempPerm19 = fTemp19;
		iTempPerm20 = iTemp20;
		iTempPerm21 = iTemp21;
		iTempPerm22 = iTemp22;
		iTempPerm23 = iTemp23;
		fTempPerm24 = fTemp24;
		iTempPerm25 = iTemp25;
		iTempPerm26 = iTemp26;
		iTempPerm27 = iTemp27;
		iTempPerm28 = iTemp28;
		fTempPerm29 = fTemp29;
		fTempPerm30 = fTemp30;
		fTempPerm31 = fTemp31;
		fTempPerm32 = fTemp32;
		fTempPerm33 = fTemp33;
		fTempPerm34 = fTemp34;
		fTempPerm35 = fTemp35;
		fTempPerm36 = fTemp36;
		fTempPerm37 = fTemp37;
		fTempPerm38 = fTemp38;
		fTempPerm39 = fTemp39;
		fTempPerm40 = fTemp40;
		fTempPerm41 = fTemp41;
		fTempPerm42 = fTemp42;
		fTempPerm43 = fTemp43;
		fTempPerm44 = fTemp44;
		fTempPerm45 = fTemp45;
		fTempPerm46 = fTemp46;
		fTempPerm47 = fTemp47;
		fTempPerm48 = fTemp48;
		fTempPerm49 = fTemp49;
		fTempPerm50 = fTemp50;
		fTempPerm51 = fTemp51;
		fTempPerm52 = fTemp52;
		fTempPerm53 = fTemp53;
		fTempPerm54 = fTemp54;
		fTempPerm55 = fTemp55;
		fTempPerm56 = fTemp56;
		fTempPerm57 = fTemp57;
		fTempPerm58 = fTemp58;
		fTempPerm59 = fTemp59;
		fTempPerm60 = fTemp60;
		fTempPerm61 = fTemp61;
		fTempPerm62 = fTemp62;
		fTempPerm63 = fTemp63;
		fTempPerm64 = fTemp64;
		fTempPerm65 = fTemp65;
		fTempPerm66 = fTemp66;
		fTempPerm67 = fTemp67;
		fTempPerm68 = fTemp68;
		fTempPerm69 = fTemp69;
		fTempPerm70 = fTemp70;
		fTempPerm71 = fTemp71;
		fTempPerm72 = fTemp72;
		fTempPerm73 = fTemp73;
		fTempPerm74 = fTemp74;
		fTempPerm75 = fTemp75;
		fTempPerm76 = fTemp76;
		fTempPerm77 = fTemp77;
		fTempPerm78 = fTemp78;
		fTempPerm79 = fTemp79;
		fTempPerm80 = fTemp80;
		fTempPerm81 = fTemp81;
		fTempPerm82 = fTemp82;
		fTempPerm83 = fTemp83;
		fTempPerm84 = fTemp84;
		fTempPerm85 = fTemp85;
		fTempPerm86 = fTemp86;
		fTempPerm87 = fTemp87;
		fTempPerm88 = fTemp88;
		fTempPerm89 = fTemp89;
		fTempPerm90 = fTemp90;
		fTempPerm91 = fTemp91;
		fTempPerm92 = fTemp92;
		fTempPerm93 = fTemp93;
		fTempPerm94 = fTemp94;
		fTempPerm95 = fTemp95;
		fTempPerm96 = fTemp96;
		fTempPerm97 = fTemp97;
		fTempPerm98 = fTemp98;
		fTempPerm99 = fTemp99;
		fTempPerm100 = fTemp100;
		fTempPerm101 = fTemp101;
		fTempPerm102 = fTemp102;
		fTempPerm103 = fTemp103;
		fTempPerm104 = fTemp104;
		fTempPerm105 = fTemp105;
		fTempPerm106 = fTemp106;
		fTempPerm107 = fTemp107;
		fTempPerm108 = fTemp108;
		fTempPerm109 = fTemp109;
		fTempPerm110 = fTemp110;
		fTempPerm111 = fTemp111;
		fTempPerm112 = fTemp112;
		fTempPerm113 = fTemp113;
		fTempPerm114 = fTemp114;
		fTempPerm115 = fTemp115;
		fTempPerm116 = fTemp116;
		fTempPerm117 = fTemp117;
		fTempPerm118 = fTemp118;
		fTempPerm119 = fTemp119;
		fTempPerm120 = fTemp120;
		fTempPerm121 = fTemp121;
		fTempPerm122 = fTemp122;
		fTempPerm123 = fTemp123;
		fTempPerm124 = fTemp124;
		fTempPerm125 = fTemp125;
		fTempPerm126 = fTemp126;
		fTempPerm127 = fTemp127;
		fTempPerm128 = fTemp128;
		fTempPerm129 = fTemp129;
		fTempPerm130 = fTemp130;
		fTempPerm131 = fTemp131;
		fTempPerm132 = fTemp132;
		fTempPerm133 = fTemp133;
		fTempPerm134 = fTemp134;
		fTempPerm135 = fTemp135;
		fTempPerm136 = fTemp136;
		fTempPerm137 = fTemp137;
		fTempPerm138 = fTemp138;
		fTempPerm139 = fTemp139;
		fTempPerm140 = fTemp140;
		fTempPerm141 = fTemp141;
		fTempPerm142 = fTemp142;
		fTempPerm143 = fTemp143;
		fTempPerm144 = fTemp144;
		fTempPerm145 = fTemp145;
		fTempPerm146 = fTemp146;
		fTempPerm147 = fTemp147;
		fTempPerm148 = fTemp148;
		fTempPerm149 = fTemp149;
		fTempPerm150 = fTemp150;
		fTempPerm151 = fTemp151;
		fTempPerm152 = fTemp152;
		fTempPerm153 = fTemp153;
		fTempPerm154 = fTemp154;
		fTempPerm155 = fTemp155;
		fTempPerm156 = fTemp156;
	}

};
