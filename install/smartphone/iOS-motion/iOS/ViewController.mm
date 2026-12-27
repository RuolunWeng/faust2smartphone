//
//  ViewController.m
//  FaustAPInew
//
//  Created by Allen on 03/2017.
//  Copyright © 2016-2024 Allen. All rights reserved.
//

#import "ViewController.h"
#import "SHCStandalone-Swift.h"
#include "SHCControlGeometry.h"
#include "SHCNumericValue.h"
#include "SHCMotionPose.h"
#include "SHCStyleDescriptor.h"
#include "SHCUILabelSnapshot.h"
#import <AVFoundation/AVFoundation.h>
#import <CoreAudioKit/CoreAudioKit.h>
#import <CoreMIDI/CoreMIDI.h>
#import <Network/Network.h>

#define ONE_G 9.81
#define kGUIUpdateRate 30

#define SR 48000
#define bufferSize 256


@interface ViewController () <SHCActiveRelayDelegate> {
    SHCMotionPose _motionPose;
    BOOL _framePending;
    UITouch *_screenTouch;
    BOOL _initializingDSP;
    BOOL _dspReady;
    BOOL _audioReady;
    BOOL _remoteSettingsOpen;
    BOOL _remoteOnly;
    SHCActiveRelay *_activeRelay;
    BOOL _audioInterrupted;
    BOOL _requestedOSCLocalNetwork;
    NSUInteger _audioRequest;
    NSUInteger _motionGeneration;
    double _motionInterval;
    dispatch_queue_t _audioQueue;
    NSArray<NSNumber *> *_midiEndpoints;
    NSTimeInterval _nextMIDIEndpointCheck;
}
@property (nonatomic, retain) CustomButton *editingControl;
@property (nonatomic, assign) UIAlertController *shcuiEditor;
@property (nonatomic, assign) UIAlertAction *shcuiConfirm;

@end



@implementation ViewController


static NSArray<NSString *> *SHCUITokens(NSString *metadata) {
    NSArray *parts = [metadata componentsSeparatedByCharactersInSet:[NSCharacterSet whitespaceAndNewlineCharacterSet]];
    return [parts filteredArrayUsingPredicate:[NSPredicate predicateWithFormat:@"length > 0"]];
}

- (void)viewDidLayoutSubviews {
    [super viewDidLayoutSubviews];
    CGFloat top = CGRectGetMaxY(self.tips.frame);
    CGFloat bottom = CGRectGetMinY(self.customSettingButton.frame);
    self.customTabView.frame = CGRectMake(0, top, self.view.bounds.size.width, MAX(0, bottom - top));
}

- (void)viewDidLoad {
    [super viewDidLoad];
    _audioQueue = dispatch_queue_create("org.faust.motion.audio", DISPATCH_QUEUE_SERIAL);
    NSNotificationCenter *notifications = [NSNotificationCenter defaultCenter];
    [notifications addObserver:self selector:@selector(appResignedActive:)
                           name:UIApplicationWillResignActiveNotification object:nil];
    [notifications addObserver:self selector:@selector(appEnteredBackground:)
                           name:UIApplicationDidEnterBackgroundNotification object:nil];
    [notifications addObserver:self selector:@selector(appBecameActive:)
                           name:UIApplicationDidBecomeActiveNotification object:nil];
    [notifications addObserver:self selector:@selector(audioInterrupted:)
                           name:AVAudioSessionInterruptionNotification object:nil];
    
    // no sleep mode
    [[UIApplication sharedApplication] setIdleTimerDisabled:YES];
    
    ////////////////////
    // init faust motor — deferred to viewDidAppear so AVAudioSession
    // sample rate is known before DSP initialization.
    ////////////////////
    dspFaustMotion = nullptr;
    dspFaust = nullptr;
    
    
    self.view.alpha = 0;
    
    
}

- (void)viewDidAppear:(BOOL)animated {
    [super viewDidAppear:animated];
    
    self.view.alpha = 1;
    if (_initializingDSP || _dspReady) return;
    _initializingDSP = YES;

    _pikerView.delegate = self;
    _pikerView.dataSource = self;

    // 创建另一个标签页
    CGFloat additionalButtonViewY = self.tips.frame.origin.y + self.tips.frame.size.height;
    CGFloat additionalButtonViewYMax = self.customSettingButton.frame.origin.y;
    CGFloat additionalButtonViewHeight = additionalButtonViewYMax - additionalButtonViewY;

    self.customTabView = [[CustomTabView alloc] initWithFrame:CGRectMake(0, additionalButtonViewY, self.view.frame.size.width, additionalButtonViewHeight)];
    self.customTabView.delegate = self;
    [self.view addSubview:self.customTabView];

    // ── Step 1: Configure AVAudioSession FIRST to get the actual sample rate ──
    NSError *audioSessionError = nil;
    [[AVAudioSession sharedInstance] setCategory:AVAudioSessionCategoryPlayback
                                     withOptions:0
                                           error:&audioSessionError];
    [[AVAudioSession sharedInstance] setPreferredSampleRate:48000.0 error:&audioSessionError];
    [[AVAudioSession sharedInstance] setActive:YES error:&audioSessionError];
    int actualSR = (int)[[AVAudioSession sharedInstance] sampleRate];
    if (actualSR <= 0) actualSR = SR;
    NSLog(@"AVAudioSession sampleRate: %f → using DSP SR: %d",
          [AVAudioSession sharedInstance].sampleRate, actualSR);

    // ── Step 2: Create DSP with the actual sample rate ────────────────────────
    // iOS 26 requires AudioUnit initialization off the main thread (CARP policy).
    _motionInterval = (double)bufferSize / actualSR;
    dispatch_async(_audioQueue, ^{
        dspFaustMotion = new DspFaustMotion(actualSR/bufferSize, 1);
        dspFaust = new DspFaust(dspFaustMotion, actualSR, bufferSize);

        NSLog(@"Faust Metadata: %s", dspFaust->getJSONUI());
        NSLog(@"Motion Metadata: %s", dspFaustMotion->getJSONUI());

        // ── Step 3: Load params and OSC (require DSP to be created) ──────────────
        [self loadDefaultParams];
        [self loadPossibleOSC];

        //////////////////////////
        // start FAUST
        ///////////////////////////
        BOOL running = dspFaustMotion->start();
        running = dspFaust->start() && running;

        // load possible preset after start (crash before start with osc)
        [self loadPossiblePreset];

        ///////////////////////////////////
        // check motion key word in address
        ///////////////////////////////////
        dspFaust->checkAdress();

        dispatch_async(dispatch_get_main_queue(), ^{
            _dspReady = YES;
            _initializingDSP = NO;
            [self checkAddress];

            if (checkPass) {
                [self displayTitle];

                if (dspFaust->getOSCIsOn()) {
                    _ip.enabled=true; _inPort.enabled=true; _outPort.enabled=true; _setOSC.enabled=true;
                    _ip.alpha=1; _inPort.alpha=1; _outPort.alpha=1; _setOSC.alpha=1;
                    _ip.text=oscAddress; _inPort.text=oscInPort; _outPort.text=oscOutPort;
                } else {
                    _ip.hidden=false; _inPort.enabled=false; _outPort.enabled=false; _setOSC.enabled=false;
                    _ip.alpha=0; _inPort.alpha=0; _outPort.alpha=0; _setOSC.alpha=0;
                    _ip.text=@"NO"; _inPort.text=@"NO"; _outPort.text=@"NO";
                }

                _init.hidden = !stateIsOn;
                _tips.hidden = !stateIsOn;

                if (cueIsOn && !newCueIsOn && !newCounterIsOn) {
                    _cue.hidden=false; _cueNext.hidden=false;
                    _cueText.hidden=false; _nextCueText.hidden=false;
                    _prevCue.hidden=false; _nextCue.hidden=false; _init.hidden=false;
                } else {
                    _cue.hidden=true; _cueNext.hidden=true;
                    _cueText.hidden=true; _nextCueText.hidden=true;
                    _init.hidden=true; _prevCue.hidden=true; _nextCue.hidden=true;
                }

                _touch.hidden = !(touchGateIsOn || screenYIsOn || screenXIsOn ||
                                  (cueIsOn && !newCueIsOn && !newCounterIsOn));
                [self customTabSelectionDidChange];
            }
            BOOL active = [UIApplication sharedApplication].applicationState == UIApplicationStateActive;
            [self requestOSCLocalNetworkIfNeeded];
            _audioReady = running && active && !_audioInterrupted;
            if (_audioReady) [self resumeMotionAndGUI];
            else [self requestAudio:active && !_audioInterrupted];
        });
    });
}

- (float)shcuiValue:(NSString *)path {
    NSNumber *remote = [_activeRelay value:path];
    return remote ? remote.floatValue : dspFaust->getParamValue(path.UTF8String);
}

- (void)writeShcuiValue:(float)value path:(NSString *)path {
    if (!_remoteOnly) dspFaust->setParamValue(path.UTF8String, value);
    [_activeRelay gesture:path value:value];
}

- (void)buttonTappedWithPath:(NSString *)path value:(CGFloat)value {
    CGFloat scaledValue = scaleValue(value, dspFaust->getParamMin(path.UTF8String),
                                     dspFaust->getParamMax(path.UTF8String));
    [self writeShcuiValue:scaledValue path:path];
    if (!_remoteOnly) {
        [[NSUserDefaults standardUserDefaults] setFloat:scaledValue forKey:path];
        [[NSUserDefaults standardUserDefaults] synchronize];
    }
}

- (void)buttonTappedCue {
    if (cueIsOn and newCueIsOn) {
        [self counter];
    }
}


- (void)buttonTappedNextCue {
    if (cueIsOn) {
        [self nextCue:nil];
    }
}

- (void)buttonTappedPrevCue {
    if (cueIsOn) {
        [self prevCue:nil];
    }
}

- (void)buttonTappedInitCue {
    if (cueIsOn) {
        [self initCue:nil];
    }
}
- (void)buttonTappedSetRef{
    [self initFrame];
}

- (void)buttonTappedCounter:(NSString *)path tag:(NSInteger)ButtonTag {
    if (_remoteOnly) return;
    
    [[self.customCounters objectForKey:@(ButtonTag)] increment];
    // 调用 DSP 相关方法，传递参数
    dspFaust->setParamValue([path UTF8String], [[self.customCounters objectForKey:@(ButtonTag)] currentValue]);
    _tips.text = [NSString stringWithFormat:@"Counter_%@: %0.2f", [path lastPathComponent],[[self.customCounters objectForKey:@(ButtonTag)] currentValue]];
    
}

- (void)buttonCounterReset:(NSString *)path tag:(NSInteger)ButtonTag {
    if (_remoteOnly) return;
    
    [[self.customCounters objectForKey:@(ButtonTag)] reset];
    // 调用 DSP 相关方法，传递参数
    dspFaust->setParamValue([path UTF8String], [[self.customCounters objectForKey:@(ButtonTag)] currentValue]);
    _tips.text = [NSString stringWithFormat:@"Counter_%@: %0.2f", [path lastPathComponent],[[self.customCounters objectForKey:@(ButtonTag)] currentValue]];
    
}

- (void)configureStyle:(CustomButton *)button {
    int index = (int)button.tag;
    SHCStyleDescriptor style = SHCParseStyle(dspFaust->getMetadata(index, "style") ?: "");
    double min = dspFaust->getParamMin(index), max = dspFaust->getParamMax(index);
    const char *unit = dspFaust->getMetadata(index, "unit");
    if (SHCStyleFits(style, [button.customButtonType UTF8String])) {
        if (style.kind == "led" || style.kind == "numerical") {
            [button configureMeterStyle:[NSString stringWithUTF8String:style.kind.c_str()]
                                   unit:unit ? [NSString stringWithUTF8String:unit] : @""];
            [self sendValueToVumeter:button];
        } else if ((style.kind == "menu" || style.kind == "radio") && SHCStyleOptionsFit(style, min, max)) {
            NSMutableArray *labels = [NSMutableArray array], *values = [NSMutableArray array];
            for (const auto &option : style.options) {
                NSString *label = [NSString stringWithUTF8String:option.label.c_str()];
                if (!label) return;
                [labels addObject:label];
                [values addObject:@((float)option.value)];
            }
            if (style.kind == "menu") [button configureMenuLabels:labels values:values];
            else [button configureRadioLabels:labels values:values];
        } else if (style.kind == "knob") {
            const char *raw = dspFaust->getMetadata(index, "scale");
            NSString *scale = raw ? [[NSString stringWithUTF8String:raw]
                stringByTrimmingCharactersInSet:[NSCharacterSet whitespaceAndNewlineCharacterSet]] : @"";
            double next;
            if ((!scale.length || [scale isEqual:@"lin"]) &&
                SHCNumericValue(min, min, max, dspFaust->getParamStep(index), 0, false, next)) {
                [button configureKnobWithValue:scaleBackValue(dspFaust->getParamValue(index), min, max)];
            }
        }
    }
    [self refreshStyledInput:button];
}

- (void)refreshStyledInput:(CustomButton *)button {
    if (button.enumValues.count) {
        [button displayEnumValue:[self shcuiValue:button.pathForButton]];
    } else if (button.usesKnob || [button.customButtonType isEqual:@"nentry"]) {
        int index = (int)button.tag;
        float value = [self shcuiValue:button.pathForButton];
        const char *unit = dspFaust->getMetadata(index, "unit");
        if (button.usesKnob) [button configureKnobWithValue:scaleBackValue(value,
            dspFaust->getParamMin(index), dspFaust->getParamMax(index))];
        [button displayNentryValue:value unit:unit ? [NSString stringWithUTF8String:unit] : @""];
    }
}

- (BOOL)canWriteControl:(CustomButton *)button {
    return (_audioReady || _remoteOnly) && dspFaust &&
        [UIApplication sharedApplication].applicationState == UIApplicationStateActive &&
        [[self.customTabView activePageControls] containsObject:button];
}

- (BOOL)quantizeControl:(CustomButton *)button value:(double)value direction:(NSInteger)direction
                 typed:(BOOL)typed result:(double &)result {
    int index = (int)button.tag;
    return SHCNumericValue(value, dspFaust->getParamMin(index), dspFaust->getParamMax(index),
                           dspFaust->getParamStep(index), (int)direction, typed, result);
}

- (void)knobButton:(CustomButton *)button normalizedValue:(CGFloat)value {
    if (![self canWriteControl:button] || !button.usesKnob || !std::isfinite(value)) return;
    double min = dspFaust->getParamMin((int)button.tag), max = dspFaust->getParamMax((int)button.tag), next;
    if ([self quantizeControl:button value:min + value * (max - min) direction:0 typed:NO result:next]) {
        [self writeShcuiValue:next path:button.pathForButton];
        [self refreshStyledInput:button];
    }
}

- (void)enumButton:(CustomButton *)button optionIndex:(NSInteger)index {
    if (![self canWriteControl:button] || index < 0 || (NSUInteger)index >= button.enumValues.count) return;
    [self writeShcuiValue:[button.enumValues[index] floatValue] path:button.pathForButton];
    [self refreshStyledInput:button];
}

- (BOOL)parseEditorText:(NSString *)text button:(CustomButton *)button value:(double &)value {
    NSString *input = [text stringByTrimmingCharactersInSet:[NSCharacterSet whitespaceAndNewlineCharacterSet]];
    NSPredicate *decimal = [NSPredicate predicateWithFormat:@"SELF MATCHES %@",
        @"[+-]?(?:[0-9]+(?:[.][0-9]*)?|[.][0-9]+)(?:[eE][+-]?[0-9]+)?"];
    if (![decimal evaluateWithObject:input]) return NO;
    return [self quantizeControl:button value:input.doubleValue direction:0 typed:YES result:value];
}

- (void)shcuiEditChanged:(UITextField *)field {
    double value;
    self.shcuiConfirm.enabled = self.editingControl && [self canWriteControl:self.editingControl] &&
        [self parseEditorText:field.text button:self.editingControl value:value];
}

- (void)clearShcuiEditor {
    self.shcuiEditor = nil;
    self.shcuiConfirm = nil;
    self.editingControl = nil;
}

- (void)cancelShcuiEditor {
    [self.shcuiEditor dismissViewControllerAnimated:NO completion:nil];
    [self clearShcuiEditor];
}

- (void)nentryButton:(CustomButton *)button increment:(NSInteger)direction {
    if (![self canWriteControl:button] || self.presentedViewController) return;
    double current = [self shcuiValue:button.pathForButton], next;
    if (direction) {
        if ([self quantizeControl:button value:current direction:direction typed:NO result:next]) {
            [self writeShcuiValue:next path:button.pathForButton];
            [self refreshStyledInput:button];
        }
        return;
    }
    UIAlertController *editor = [UIAlertController alertControllerWithTitle:button.nameForButton
        message:nil preferredStyle:UIAlertControllerStyleAlert];
    self.editingControl = button;
    self.shcuiEditor = editor;
    if (button.usesMenu) {
        for (NSUInteger i = 0; i < button.enumLabels.count; i++) {
            [editor addAction:[UIAlertAction actionWithTitle:button.enumLabels[i] style:UIAlertActionStyleDefault
                handler:^(UIAlertAction *action) { [self enumButton:button optionIndex:i]; [self clearShcuiEditor]; }]];
        }
    } else {
        int index = (int)button.tag;
        if (![self quantizeControl:button value:dspFaust->getParamMin(index) direction:0 typed:YES result:next]) {
            [self clearShcuiEditor];
            return;
        }
        editor.message = [NSString stringWithFormat:@"Enter a number between %g and %g.",
                          dspFaust->getParamMin(index), dspFaust->getParamMax(index)];
        [editor addTextFieldWithConfigurationHandler:^(UITextField *field) {
            field.keyboardType = UIKeyboardTypeNumbersAndPunctuation;
            field.autocorrectionType = UITextAutocorrectionTypeNo;
            field.text = [NSString stringWithFormat:@"%.9g", current];
            [field addTarget:self action:@selector(shcuiEditChanged:) forControlEvents:UIControlEventEditingChanged];
        }];
        self.shcuiConfirm = [UIAlertAction actionWithTitle:@"OK" style:UIAlertActionStyleDefault handler:^(UIAlertAction *action) {
            double value;
            if ([self canWriteControl:button] &&
                [self parseEditorText:self.shcuiEditor.textFields.firstObject.text button:button value:value]) {
                [self writeShcuiValue:value path:button.pathForButton];
                [self refreshStyledInput:button];
            }
            [self clearShcuiEditor];
        }];
        [editor addAction:self.shcuiConfirm];
        [self shcuiEditChanged:editor.textFields.firstObject];
    }
    [editor addAction:[UIAlertAction actionWithTitle:@"Cancel" style:UIAlertActionStyleCancel
        handler:^(UIAlertAction *action) { [self clearShcuiEditor]; }]];
    [self presentViewController:editor animated:YES completion:nil];
}

- (void)customTabSelectionDidChange {
    [self cancelShcuiEditor];
    if (!dspFaust || stateIsOn) return;
    BOOL pageCue = NO;
    for (CustomButton *button in [self.customTabView activePageControls]) {
        if ([button.customButtonType isEqual:@"trigCounter"]) {
            _tips.text = [NSString stringWithFormat:@"Counter_%@: %.2f", button.nameForButton,
                          [self shcuiValue:button.pathForButton]];
            _tips.hidden = NO;
            return;
        }
        if ([@[@"trigCue", @"nextCue", @"prevCue", @"initCue"] containsObject:button.customButtonType]) pageCue = YES;
    }
    BOOL anyCuePage = NO;
    for (CustomButton *button in self.customTabView.customButtons)
        if ([@[@"trigCue", @"nextCue", @"prevCue", @"initCue"] containsObject:button.customButtonType]) anyCuePage = YES;
    BOOL showCue = cueIsOn && (!anyCuePage || pageCue);
    if (showCue && cueIndex >= 0 && (NSUInteger)cueIndex < myCueTipsArrary.count)
        _tips.text = [NSString stringWithFormat:@"Current Cue: %@", myCueTipsArrary[cueIndex]];
    _tips.hidden = !showCue;
}

- (void)sendValueToVumeter:(CustomButton *)vumeterButton  {
    const char *path = vumeterButton.pathForButton.UTF8String;
    NSNumber *hostMeter = [_activeRelay meter:vumeterButton.pathForButton];
    float minimum = dspFaust->getParamMin(path), maximum = dspFaust->getParamMax(path);
    float value = hostMeter ? hostMeter.floatValue : (_remoteOnly ? minimum : dspFaust->getParamValue(path));
    if (vumeterButton.meterStyle.length) {
        [vumeterButton updateMeterRawValue:value minimum:minimum maximum:maximum];
    } else [vumeterButton updateBargraphWithValue:scaleBackValue(value, minimum, maximum)];
}

- (void)sendValueToTouchUI:(CustomButton *)TouchUIButton  {
    
    // current init value scale to 0-1
    NSMutableArray *buttonValues = [NSMutableArray array];
    
    if ([TouchUIButton.customButtonType isEqualToString:@"button"]) {
        [TouchUIButton displayRemoteGate:[self shcuiValue:TouchUIButton.pathForButton] >= 0.5];
    } else if (![TouchUIButton.customButtonType isEqualToString:@"pad"]) {
        // Fetch the value from your data source
        CGFloat newValue = scaleBackValue([self shcuiValue:TouchUIButton.pathForButton], dspFaust->getParamMin([TouchUIButton.pathForButton UTF8String]), dspFaust->getParamMax([TouchUIButton.pathForButton UTF8String]));
        [buttonValues addObject:@(newValue)];
        [TouchUIButton updateTouchUIWithValue:buttonValues];
    } else {
        
        // Fetch the value from your data source
        CGFloat padValue = scaleBackValue([self shcuiValue:TouchUIButton.pathForButton], dspFaust->getParamMin([TouchUIButton.pathForButton UTF8String]), dspFaust->getParamMax([TouchUIButton.pathForButton UTF8String]));
        [buttonValues addObject:@(padValue)];
        
        CGFloat padXValue = scaleBackValue([self shcuiValue:[NSString stringWithFormat:@"%@_X",TouchUIButton.pathForButton]], dspFaust->getParamMin([[NSString stringWithFormat:@"%@_X",TouchUIButton.pathForButton] UTF8String]), dspFaust->getParamMax([[NSString stringWithFormat:@"%@_X",TouchUIButton.pathForButton] UTF8String]));
        
        [buttonValues addObject:@(padXValue)];
        
        CGFloat padYValue = scaleBackValue([self shcuiValue:[NSString stringWithFormat:@"%@_Y",TouchUIButton.pathForButton]], dspFaust->getParamMin([[NSString stringWithFormat:@"%@_Y",TouchUIButton.pathForButton] UTF8String]), dspFaust->getParamMax([[NSString stringWithFormat:@"%@_Y",TouchUIButton.pathForButton] UTF8String]));
        [buttonValues addObject:@(padYValue)];
        
        [TouchUIButton updateTouchUIWithValue:buttonValues];
        
    }
    
}

// 将0到1之间的浮点数值映射到给定范围内的浮点数值
CGFloat scaleValue(CGFloat value, CGFloat min, CGFloat max) {
    return min + (max - min) * value;
}

// 将给定范围内的浮点数值映射到0到1之间的浮点数值
CGFloat scaleBackValue(CGFloat value, CGFloat min, CGFloat max) {
    return max > min && std::isfinite(value) ? MIN(MAX((value - min) / (max - min), 0), 1) : 0;
}

- (IBAction)showCustomSetting:(id)sender {
    if (!_audioReady && !_remoteOnly) return;
    [self releasePerformanceTouches];
    if (_remoteOnly) {
        [self openRemoteSettings];
        return;
    }
//    if (self.dspFaust->isRunningDsp(self.currentDSP)) {
//        self.dspFaust->stopDsp(self.currentDSP);
//    }
    // Initialize UIView
    // between tips and setting button
    CGFloat additionalSettingViewY = self.tips.frame.origin.y + self.tips.frame.size.height;
    CGFloat additionalSettingViewHeight = self.view.frame.size.height - additionalSettingViewY;
    
//    self.myCustomSettingView= [[CustomSettingView alloc] initWithFrame:self.view.bounds];
    self.myCustomSettingView= nil;
    self.myCustomSettingView= [[CustomSettingView alloc] initWithFrame:CGRectMake(0,additionalSettingViewY,self.view.frame.size.width, additionalSettingViewHeight)
                                                       midiEnabled:dspFaust->getMIDIIsOn()];
    self.myCustomSettingView.backgroundColor = [UIColor blackColor];
    self.myCustomSettingView.alpha = 0.95;
    
    if (dspFaust->getOSCIsOn()) {
        
        self.myCustomSettingView.ip.text=[[NSUserDefaults standardUserDefaults] stringForKey:@"oscAddress"];
        self.myCustomSettingView.inPort.text=[[NSUserDefaults standardUserDefaults] stringForKey:@"oscInPort"];
        self.myCustomSettingView.outPort.text=[[NSUserDefaults standardUserDefaults] stringForKey:@"oscOutPort"];
        
    } else {
        
        self.myCustomSettingView.ip.hidden = true;
        self.myCustomSettingView.inPort.hidden = true;
        self.myCustomSettingView.outPort.hidden = true;
        self.myCustomSettingView.setOSC.hidden = true;
    }
    
    
//
//    self.myCustomSettingView.paramArray1 = self._motionLibParamArray;// [self._motionLibParamArray copy];
//    self.myCustomSettingView.paramArray2 = self._motionAudioParamArray;// [self._motionAudioParamArray copy];
    
    [self.view addSubview:self.myCustomSettingView];
    if ([[[NSBundle mainBundle] objectForInfoDictionaryKey:@"SHCRemoteOnlyEnabled"] isEqual:@YES]) {
        UIButton *remote = [UIButton buttonWithType:UIButtonTypeSystem];
        remote.frame = CGRectMake(CGRectGetMidX(self.myCustomSettingView.bounds) - 45, 8, 90, 34);
        remote.autoresizingMask = UIViewAutoresizingFlexibleLeftMargin | UIViewAutoresizingFlexibleRightMargin;
        [remote setTitle:@"Remote" forState:UIControlStateNormal];
        [remote addTarget:self action:@selector(openRemoteSettings) forControlEvents:UIControlEventTouchUpInside];
        [self.myCustomSettingView addSubview:remote];
    }
    self.myCustomSettingView.delegate = self;
    self.myCustomSettingView.pickerView1.delegate = self;
    self.myCustomSettingView.pickerView1.dataSource = self;
    self.myCustomSettingView.pickerView2.delegate = self;
    self.myCustomSettingView.pickerView2.dataSource = self;

    if (self._motionLibParamArray.count != 0) {
        [self.myCustomSettingView.pickerView1 selectRow:0 inComponent:0 animated:NO];
        [self pickerView:self.myCustomSettingView.pickerView1 didSelectRow:0 inComponent:0];
    } else {
        self.myCustomSettingView.pickerView1.hidden = YES;
        self.myCustomSettingView.param1.hidden = YES;
        self.myCustomSettingView.paramSend1.hidden = YES;
        self.myCustomSettingView.paramResetSend1.hidden = YES;
        self.myCustomSettingView.noParamLabel1.hidden = NO;
    }

    if (self._motionAudioParamArray.count != 0) {
        [self.myCustomSettingView.pickerView2 selectRow:0 inComponent:0 animated:NO];
        [self pickerView:self.myCustomSettingView.pickerView2 didSelectRow:0 inComponent:0];
    } else {
        self.myCustomSettingView.pickerView2.hidden = YES;
        self.myCustomSettingView.param2.hidden = YES;
        self.myCustomSettingView.paramSend2.hidden = YES;
        self.myCustomSettingView.paramResetSend2.hidden = YES;
        self.myCustomSettingView.noParamLabel2.hidden = NO;
    }
    
}

- (void)openRemoteSettings {
    if (_activeRelay.isOpen) {
        UIAlertController *choice = [UIAlertController alertControllerWithTitle:@"Remote" message:_activeRelay.sessionStatus
                                                   preferredStyle:UIAlertControllerStyleAlert];
        [choice addAction:[UIAlertAction actionWithTitle:@"Disconnect Remote" style:UIAlertActionStyleDefault handler:^(UIAlertAction *action) {
            [self releasePerformanceTouches];
            [_activeRelay close];
            [self.myCustomSettingView removeFromSuperview];
            self.myCustomSettingView = nil;
        }]];
        [choice addAction:[UIAlertAction actionWithTitle:@"Cancel" style:UIAlertActionStyleCancel handler:nil]];
        [self presentViewController:choice animated:YES completion:nil];
        return;
    }
    [SHCStandaloneLauncher presentSettingsFrom:self onMatchingMode:^(BOOL remoteOnly) {
        if (!_audioReady || !dspFaust) return;
        if (!_activeRelay) {
            _activeRelay = [[SHCActiveRelay alloc] init];
            _activeRelay.delegate = self;
        }
        [self.myCustomSettingView removeFromSuperview];
        self.myCustomSettingView = nil;
        NSString *json = [NSString stringWithUTF8String:dspFaust->getJSONUI()];
        NSString *metadata = [NSString stringWithUTF8String:dspFaust->getJSONMeta()];
        if (json && metadata) [_activeRelay pairFrom:self json:json metadata:metadata remoteOnly:remoteOnly];
    } onOpen:^{
        _remoteSettingsOpen = YES;
        [self.myCustomSettingView removeFromSuperview];
        self.myCustomSettingView = nil;
        [self requestAudio:NO];
    } onClose:^{
        _remoteSettingsOpen = NO;
        if (!_audioInterrupted && UIApplication.sharedApplication.applicationState == UIApplicationStateActive) {
            [self requestAudio:YES];
        }
    }];
}

- (void)activeRelayApply:(NSString *)path value:(double)value {
    if (!_remoteOnly && _audioReady && dspFaust) dspFaust->setParamValue(path.UTF8String, value);
}

- (void)activeRelayRemoteOnlyChanged:(BOOL)enabled {
    if (enabled) {
        [self releasePerformanceTouches];
        _remoteOnly = YES;
        dspFaust->setLocalAudioMuted(true);
        [self requestAudio:NO];
    } else {
        [self appResignedActive:nil];
        _remoteOnly = NO;
        if (!_audioInterrupted && UIApplication.sharedApplication.applicationState == UIApplicationStateActive) {
            [self requestAudio:YES];
        }
    }
}

- (void)activeRelayJoinedGroup:(NSString *)group {
    [self.customTabView selectTabNamed:group];
}

- (void)activeRelayStatus:(NSString *)message {
    _titleApp.text = message;
    if (!_activeRelay.isOpen && dspFaust) {
        for (CustomButton *button in self.customTabView.customButtons) {
            if (button.enumValues.count || button.usesKnob || [button.customButtonType isEqual:@"nentry"]) {
                [self refreshStyledInput:button];
            } else if (![button.customButtonType hasSuffix:@"bargraph"]) {
                [self sendValueToTouchUI:button];
            }
        }
    }
    UIAccessibilityPostNotification(UIAccessibilityAnnouncementNotification, message);
}

- (BOOL) connectedToInternet
{
    NSString *URLString = [NSString stringWithContentsOfURL:[NSURL URLWithString:@"http://www.bing.com"]];
    return ( URLString != NULL ) ? YES : NO;
}


-(void) loadDefaultParams {
    
//    std::vector<std::string>motionParamNames;
//    std::vector<std::string>motionParamAddress;
//    _motionParamArray = [[NSMutableArray alloc] init];
//    _motionParamAddress = [[NSMutableArray alloc] init];
//    
//    for (int i=0; i<dspFaust->getParamsCount(); i++) {
//        const char *dataParamMotion = dspFaust->getMetadata(i, "showName");
//        if (strcmp(dataParamMotion,"") != 0) {
//            motionParamNames.push_back(dataParamMotion);
//            motionParamAddress.push_back(dspFaust->getParamAddress(i));
//        }
//    }
//    for (int i=0; i<motionParamNames.size(); i++) {
//        //printf("%i=%s",i,motionParamNames[i].c_str());
//        [_motionParamArray addObject:[NSString stringWithUTF8String:motionParamNames[i].c_str()]];
//        [_motionParamAddress addObject:[NSString stringWithUTF8String:motionParamAddress[i].c_str()]];
//    }
    
    //    NSMutableDictionary *appDefaultsDictionary = [NSMutableDictionary dictionaryWithCapacity:_motionParamAddress.count];
        // Default ()
        NSMutableDictionary *appDefaultsDictionary = [NSMutableDictionary dictionaryWithCapacity:100];
     
    //    for (int i=0; i<_motionParamAddress.count; i++) {
    //        [appDefaultsDictionary setValue:
    //         [NSNumber numberWithFloat:dspFaust->getParamInit([_motionParamAddress[i] UTF8String])] forKey:_motionParamArray[i]];
    //    }
        
        [appDefaultsDictionary setValue:@"192.168.1.20" forKey:@"oscAddress"];
        [appDefaultsDictionary setValue:@"5510" forKey:@"oscInPort"];
        [appDefaultsDictionary setValue:@"5511" forKey:@"oscOutPort"];
        
        [[NSUserDefaults standardUserDefaults] registerDefaults:appDefaultsDictionary];
    
    // INIT MOTION LIB ShowName
    std::vector<std::string>motionLibParamNames;
    std::vector<std::string>motionLibParamAddress;
    
    self._motionLibParamArray = [[NSMutableArray alloc] init];
    self._motionLibParamAddress = [[NSMutableArray alloc] init];

    for (int i=0; i<dspFaustMotion->getParamsCount(); i++) {
        const char *dataParamMotionLib = dspFaustMotion->getMetadata(i, "showName");
        if (dataParamMotionLib &&  strcmp(dataParamMotionLib,"") != 0) {
            motionLibParamNames.push_back(dataParamMotionLib);
            motionLibParamAddress.push_back(dspFaustMotion->getParamAddress(i));
        }
    }
    for (int i=0; i<motionLibParamNames.size(); i++) {
        [self._motionLibParamArray addObject:[NSString stringWithUTF8String:motionLibParamNames[i].c_str()]];
        [self._motionLibParamAddress addObject:[NSString stringWithUTF8String:motionLibParamAddress[i].c_str()]];
    }
    // Allocate AFTER array is filled
    NSInteger libCount = self._motionLibParamArray.count;
    motionLibParamsOn = new BOOL[libCount > 0 ? libCount : 1]();
    for (int i=0; i<libCount; i++) motionLibParamsOn[i] = false;

    std::vector<std::string>motionAudioParamNames;
    std::vector<std::string>motionAudioParamAddress;

    self._motionAudioParamArray = [[NSMutableArray alloc] init];
    self._motionAudioParamAddress = [[NSMutableArray alloc] init];

    for (int i=0; i<dspFaust->getParamsCount(); i++) {
        const char *dataParamMotionAudio = dspFaust->getMetadata(i, "showName");
        if (dataParamMotionAudio && strcmp(dataParamMotionAudio,"") != 0) {
            motionAudioParamNames.push_back(dataParamMotionAudio);
            motionAudioParamAddress.push_back(dspFaust->getParamAddress(i));
        }
    }
    for (int i=0; i<motionAudioParamNames.size(); i++) {
        [self._motionAudioParamArray addObject:[NSString stringWithUTF8String:motionAudioParamNames[i].c_str()]];
        [self._motionAudioParamAddress addObject:[NSString stringWithUTF8String:motionAudioParamAddress[i].c_str()]];
    }
    // Allocate AFTER array is filled
    NSInteger audioCount = self._motionAudioParamArray.count;
    motionAudioParamsOn = new BOOL[audioCount > 0 ? audioCount : 1]();
    for (int i=0; i<audioCount; i++) motionAudioParamsOn[i] = false;
    
    
}

-(void) loadPossibleOSC {
    
    if (dspFaust->getOSCIsOn()) {
        
        //[self connectedToInternet];
        
        oscAddress = [[NSUserDefaults standardUserDefaults] stringForKey:@"oscAddress"];
        oscInPort = [[NSUserDefaults standardUserDefaults] stringForKey:@"oscInPort"];
        oscOutPort = [[NSUserDefaults standardUserDefaults] stringForKey:@"oscOutPort"];
        
        dspFaust->setOSCValue([oscAddress cStringUsingEncoding:[NSString defaultCStringEncoding]], [oscInPort cStringUsingEncoding:[NSString defaultCStringEncoding]], [oscOutPort cStringUsingEncoding:[NSString defaultCStringEncoding]]);
    }
    
}

-(void) loadPossiblePreset {
    
//    for (int i=0; i<_motionParamAddress.count; i++) {
//        
//        dspFaust->setParamValue([_motionParamAddress[i] UTF8String],
//                                      (float)[[NSUserDefaults standardUserDefaults] floatForKey:_motionParamArray[i]]);
//        
//    }
    
    // load possible preset for motion lib
    for (int i=0; i<self._motionLibParamArray.count; i++) {
        // 从NSUserDefaults中检索motionLibParamAddress的值
        NSString *motionLibParamValue = [[NSUserDefaults standardUserDefaults] stringForKey:self._motionLibParamArray[i]];
        // 检查返回的值是否为nil
        if (motionLibParamValue != nil) {
            // 键存在并且具有一个相应的值
            //NSLog(@"Value for motionLibParamAddress exists: %@", motionLibParamAddressValue);
            dspFaustMotion->setParamValue([self._motionLibParamAddress[i] UTF8String], [motionLibParamValue floatValue]);
        } else {
            // 键不存在或者值为nil
            //NSLog(@"Value for motionLibParamAddress does not exist or is nil");
        }
        
    }
    
    // load possible preset for motion lib
    for (int i=0; i<self._motionAudioParamArray.count; i++) {
        // 从NSUserDefaults中检索motionLibParamAddress的值
        NSString *motionAudioParamValue = [[NSUserDefaults standardUserDefaults] stringForKey:self._motionAudioParamArray[i]];
        // 检查返回的值是否为nil
        if (motionAudioParamValue != nil) {
            // 键存在并且具有一个相应的值
            //NSLog(@"Value for motionLibParamAddress exists: %@", motionLibParamAddressValue);
            dspFaust->setParamValue([self._motionAudioParamAddress[i] UTF8String], [motionAudioParamValue floatValue]);
        } else {
            // 键不存在或者值为nil
            //NSLog(@"Value for motionLibParamAddress does not exist or is nil");
        }
        
    }
    
    for (int i=0; i<dspFaust->getParamsCount(); i++) {
        // 从NSUserDefaults中检索touchUIAddress的值
        NSString *touchUIParamValue = [[NSUserDefaults standardUserDefaults] stringForKey:[NSString stringWithUTF8String:dspFaust->getParamAddress(i)]];
        
        // 检查返回的值是否为nil
        if (touchUIParamValue != nil) {
            // 键存在并且具有一个相应的值
            //NSLog(@"Value for motionLibParamAddress exists: %@", [NSString stringWithUTF8String:dspFaust->getParamAddress(i)]);
            dspFaust->setParamValue(dspFaust->getParamAddress(i), [touchUIParamValue floatValue]);
        } else {
            // 键不存在或者值为nil
            //NSLog(@"Value for motionLibParamAddress does not exist or is nil");
        }
        
    }
    
//    if (_motionParamAddress.count>0) {
//        _motionParam.text = [NSString stringWithFormat:@"%.2f",[[NSUserDefaults standardUserDefaults] floatForKey:_motionParamArray[0]]];
//    }
    
    
}

-(void) resetDefaultParams {
    
    NSDictionary* dict = [[NSUserDefaults standardUserDefaults] dictionaryRepresentation];
    NSArray* keysArray = [dict allKeys];
    int i = 0;
    NSString* key = nil;
    
    for (i = 0; i < [keysArray count]; ++i)
    {
        key = ((NSString*)[keysArray objectAtIndex:i]);
        [[NSUserDefaults standardUserDefaults] removeObjectForKey:key];
    }
    
    [[NSUserDefaults standardUserDefaults] synchronize];
    
    if (dspFaust->getOSCIsOn()) {
        oscAddress = [[NSUserDefaults standardUserDefaults] stringForKey:@"oscAddress"];
        oscInPort = [[NSUserDefaults standardUserDefaults] stringForKey:@"oscInPort"];
        oscOutPort = [[NSUserDefaults standardUserDefaults] stringForKey:@"oscOutPort"];
        
        _ip.text=oscAddress;
        _inPort.text=oscInPort;
        _outPort.text=oscOutPort;
        
        dspFaust->setOSCValue([oscAddress cStringUsingEncoding:[NSString defaultCStringEncoding]], [oscInPort cStringUsingEncoding:[NSString defaultCStringEncoding]], [oscOutPort cStringUsingEncoding:[NSString defaultCStringEncoding]]);
        
        _tips.hidden=false;
        _tips.text = @"RESTART APP for New Setting";
    }
    
}

-(void)textFieldDidBeginEditing:(UITextField *)textField
{
    [UIView beginAnimations:nil context:nil];
    [UIView setAnimationDuration:.3];
    [UIView setAnimationBeginsFromCurrentState:TRUE];
    self.view.frame = CGRectMake(self.view.frame.origin.x, self.view.frame.origin.y -250., self.view.frame.size.width, self.view.frame.size.height);
    
    [UIView commitAnimations];
    
    
}


-(void)textFieldDidEndEditing:(UITextField *)textField
{
    [UIView beginAnimations:nil context:nil];
    [UIView setAnimationDuration:.3];
    [UIView setAnimationBeginsFromCurrentState:TRUE];
    self.view.frame = CGRectMake(self.view.frame.origin.x, self.view.frame.origin.y +250., self.view.frame.size.width, self.view.frame.size.height);
    
    [UIView commitAnimations];
    
}

- (void) checkAddress {
    
    self.customCounters = [[NSMutableDictionary alloc] init];
    
    // Preset array of button names
    NSArray *typeButtonNames = @[@"button", @"checkbox", @"trigCue", @"nextCue", @"prevCue", @"initCue", @"setRef", @"hslider", @"vslider",@"trigCounter", @"pad", @"hbargraph", @"vbargraph", @"nentry"];
    
    NSDictionary *displayLabels = SHCUILabelSnapshot(dspFaust->getJSONUI());
    NSMutableSet<NSString *> *addresses = [NSMutableSet set];
    for (int i = 0; i < dspFaust->getParamsCount(); ++i) {
        NSString *address = [NSString stringWithUTF8String:dspFaust->getParamAddress(i)];
        if (address) [addresses addObject:address];
    }
    NSDictionary *extra = @{};
    if ([[NSBundle.mainBundle objectForInfoDictionaryKey:@"SHCRemoteOnlyEnabled"] boolValue]) {
        extra = SHCExtraPage(dspFaust->getJSONUI());
        if (!extra) NSLog(@"Extra page unavailable: invalid UI or more than four sliders");
    }
    NSString *row = extra.allValues.firstObject;
    self.customTabView.generatedTabTitle = [row componentsSeparatedByString:@" "].firstObject;
    // Stable partition: keep authored tabs first and retain the native parameter index.
    NSMutableArray *order = [NSMutableArray array], *additional = [NSMutableArray array];
    for (int index = 0; index < dspFaust->getParamsCount(); ++index) {
        NSString *path = [NSString stringWithUTF8String:dspFaust->getParamAddress(index)];
        if (!path) continue;
        [(extra[path] ? additional : order) addObject:@(index)];
    }
    [order addObjectsFromArray:additional];
    for (NSNumber *index in order) {
        int i = index.intValue;
        const char *layout = dspFaust->getMetadata(i, "SHCUI");
        NSString *paramMetaString = layout && *layout ? [NSString stringWithUTF8String:layout]
            : extra[[NSString stringWithUTF8String:dspFaust->getParamAddress(i)]];
        if (paramMetaString.length) {
            // Split the string by space
            NSArray *components = SHCUITokens(paramMetaString);
            if (components.count == 10) {
                NSString *buttonType = components[1];
                if (![typeButtonNames containsObject:buttonType]) {
                    NSLog(@"Unknown SHCUI type: %@", buttonType);
                    continue;
                }
                int values[8];
                BOOL valid = YES;
                for (NSUInteger field = 0; field < 8; field++) {
                    NSScanner *scanner = [NSScanner scannerWithString:components[field + 2]];
                    int value;
                    if (![scanner scanInt:&value] || !scanner.isAtEnd ||
                        (field >= 4 && (value < 0 || value > 255))) {
                        valid = NO;
                        break;
                    }
                    values[field] = value;
                }
                if (!valid) {
                    NSLog(@"Invalid SHCUI geometry or color: %@", paramMetaString);
                    continue;
                }
                int x = values[0], y = values[1], width = values[2], height = values[3];
                if (CGRectIsEmpty(SHCControlPercentRect(x, y, width, height))) continue;
                NSString *tabViewName = components[0];
                int colorR = values[4], colorG = values[5], colorB = values[6], colorA = values[7];

                if ([buttonType isEqual:@"trigCue"]) newCueIsOn = true;
                if ([buttonType isEqual:@"trigCounter"]) {
                    newCounterIsOn = true;
                    CustomCounter *counter = [[[CustomCounter alloc] initWithRangeMin:dspFaust->getParamMin(i)
                        max:dspFaust->getParamMax(i) step:dspFaust->getParamStep(i)
                        init:dspFaust->getParamValue(i)] autorelease];
                    self.customCounters[@(i)] = counter;
                }

                // Now you have the button name and the coordinates (x, y) and size (width, height) (R G B)
                // Convert the const char* parameter to an NSString
                NSString *paramShortName = [NSString stringWithUTF8String:dspFaust->getParamShortName(i)];
                // Convert the const char* parameter to an NSString
                NSString *paramPath = [NSString stringWithUTF8String:dspFaust->getParamAddress(i)];
                
                // current init value scale to 0-1
                NSMutableArray *initValues = [NSMutableArray array];
                
                if ([buttonType isEqual:@"pad"]) {
                    NSString *padXPath = [NSString stringWithFormat:@"%@_X",paramPath];
                    NSString *padYPath = [NSString stringWithFormat:@"%@_Y",paramPath];
                    if (![addresses containsObject:padXPath] || ![addresses containsObject:padYPath]) {
                        NSLog(@"[SHCUI] Ignoring pad with missing axes: %@", paramPath);
                        continue;
                    }
                    float initValueX = scaleBackValue(dspFaust->getParamValue([padXPath UTF8String]), dspFaust->getParamMin([padXPath UTF8String]), dspFaust->getParamMax([padXPath UTF8String]));
                    [initValues addObject:@(initValueX)];
                    float initValueY = scaleBackValue(dspFaust->getParamValue([padYPath UTF8String]), dspFaust->getParamMin([padYPath UTF8String]), dspFaust->getParamMax([padYPath UTF8String]));
                    [initValues addObject:@(initValueY)];
                } else {
                    float initValue = scaleBackValue(dspFaust->getParamValue(i), dspFaust->getParamMin(i), dspFaust->getParamMax(i));
                    [initValues addObject:@(initValue)];
                }
                
                
                //NSLog(@"initValue %@: %0.2f",paramShortName, initValue);
                
                CustomButton *control = [self.customTabView setContentViewWithButtonType:buttonType X:x Y:y Width:width Height:height
                    name:displayLabels[paramPath] ?: paramShortName path:paramPath tag:i selectedColorRed:colorR
                    green:colorG blue:colorB alpha:colorA initValues:initValues ContentViewName:tabViewName];
                if (control) [self configureStyle:control];
                
            }
            
            else {
                // Handle incorrect format
                NSLog(@"Incorrect format: %@", paramMetaString);

            }
            
        }
    }
    

    
    //paramsOn = new BOOL[_motionParamAddress.count];
    
    for(int i=0; i<dspFaust->getParamsCount(); i++){
        NSString *data = [[NSString stringWithUTF8String:dspFaust->getParamAddress(i)] lowercaseString];
        if ([data hasSuffix:@"/touchgate"]) {
            touchGateIsOn = true;
            touchGateAddress = dspFaust->getParamAddress(i);
        } else if ([data hasSuffix:@"/screenx"]) {
            screenXIsOn = true;
            screenXAddress = dspFaust->getParamAddress(i);
        } else if ([data hasSuffix:@"/screeny"]) {
            screenYIsOn = true;
            screenYAddress = dspFaust->getParamAddress(i);
        } else if ([data hasSuffix:@"/compass"]) {
            magneticHeadingIsOn = true;
            magneticHeadingAddress = dspFaust->getParamAddress(i);
        } else if ([data hasSuffix:@"/yaw"]) {
            yawIsOn = true;
            yawAddress = dspFaust->getParamAddress(i);
        } else if ([data hasSuffix:@"/pitch"]) {
            pitchIsOn = true;
            pitchAddress = dspFaust->getParamAddress(i);
        } else if (([data hasSuffix:@"/roll"] || [data hasSuffix:@"/raw"])) {
            rollIsOn = true;
            rollAddress = dspFaust->getParamAddress(i);
        } else if ([data hasSuffix:@"/useraccx"]) {
            useraccxIsOn = true;
            useraccxAddress = dspFaust->getParamAddress(i);
        } else if ([data hasSuffix:@"/useraccy"]) {
            useraccyIsOn = true;
            useraccyAddress = dspFaust->getParamAddress(i);
        } else if ([data hasSuffix:@"/useraccz"]) {
            useracczIsOn = true;
            useracczAddress = dspFaust->getParamAddress(i);
        } else if ([data hasSuffix:@"/quaternionw"]) {
            quaternionwIsOn = true;
            quaternionwAddress = dspFaust->getParamAddress(i);
        } else if ([data hasSuffix:@"/quaternionx"]) {
            quaternionxIsOn = true;
            quaternionxAddress = dspFaust->getParamAddress(i);
        } else if ([data hasSuffix:@"/quaterniony"]) {
            quaternionyIsOn = true;
            quaternionyAddress = dspFaust->getParamAddress(i);
        } else if ([data hasSuffix:@"/quaternionz"]) {
            quaternionzIsOn = true;
            quaternionzAddress = dspFaust->getParamAddress(i);
        } else if ([data hasSuffix:@"/state"]) {
            stateIsOn = true;
            stateAddress = dspFaust->getParamAddress(i);
        } else if ([data hasSuffix:@"/setref_comp"]) {
            setref_compIsOn = true;
            setref_compAddress = dspFaust->getParamAddress(i);
        } else if ([data hasSuffix:@"/setref_rota"]) {
            setref_rotaIsOn = true;
            setref_rotaAddress = dspFaust->getParamAddress(i);
        } else if ([data hasSuffix:@"/cue"]) {
            
            cueIsOn = true;
            cueAddress = dspFaust->getParamAddress(i);
            
            // TEST
            [myCueNumArrary release];
            [myCueTipsArrary release];
            myCueNumArrary = [[NSMutableArray alloc] init];
            myCueTipsArrary = [[NSMutableArray alloc] init];
            NSCharacterSet *space = [NSCharacterSet whitespaceAndNewlineCharacterSet];
            const char *rawCue = dspFaust->getMetadata(i, "touchCueManager");
            NSString *metadata = rawCue ? [[NSString stringWithUTF8String:rawCue]
                stringByTrimmingCharactersInSet:space] : nil;

            if (metadata.length) {
                if ([metadata hasPrefix:@"{"] && [metadata hasSuffix:@"}"])
                    metadata = [metadata substringWithRange:NSMakeRange(1, metadata.length - 2)];
                for (NSString *entry in [metadata componentsSeparatedByString:@";"]) {
                    NSRange separator = [entry rangeOfString:@":"];
                    if (separator.location == NSNotFound) continue;
                    NSString *key = [[entry substringToIndex:separator.location] stringByTrimmingCharactersInSet:space];
                    NSString *label = [[entry substringFromIndex:NSMaxRange(separator)] stringByTrimmingCharactersInSet:space];
                    if (label.length >= 2 && [label hasPrefix:@"'"] && [label hasSuffix:@"'"])
                        label = [label substringWithRange:NSMakeRange(1, label.length - 2)];
                    NSScanner *scanner = [NSScanner scannerWithString:key];
                    int number;
                    if (![scanner scanInt:&number] || !scanner.isAtEnd || !label.length ||
                        number < dspFaust->getParamMin(i) || number > dspFaust->getParamMax(i)) continue;
                    key = [NSString stringWithFormat:@"%d", number];
                    if ([myCueNumArrary containsObject:key]) continue;
                    [myCueNumArrary addObject:key];
                    [myCueTipsArrary addObject:label];
                }
            } else {
                NSBundle *bundle = [NSBundle mainBundle];
                NSString *numbers = [NSString stringWithContentsOfFile:[bundle pathForResource:@"cueNums" ofType:@"txt"] ?: @""
                                                            encoding:NSUTF8StringEncoding error:nil];
                NSString *tips = [NSString stringWithContentsOfFile:[bundle pathForResource:@"cueTips" ofType:@"txt"] ?: @""
                                                         encoding:NSUTF8StringEncoding error:nil];
                if (numbers.length && tips.length) {
                    [myCueNumArrary addObjectsFromArray:[numbers componentsSeparatedByString:@";\n"]];
                    [myCueTipsArrary addObjectsFromArray:[tips componentsSeparatedByString:@";\n"]];
                }
            }
            cueIsOn = myCueNumArrary.count && myCueNumArrary.count == myCueTipsArrary.count;
            if (!cueIsOn) NSLog(@"[SHCUI] No valid entries for /cue");
        }
        
    }
    
    if (!cueIsOn && newCueIsOn) NSLog(@"[SHCUI] Cue controls have no valid /cue entries");
    
    [self initCue:nil];
    
    checkPass = true;
}


static NSArray<NSNumber *> *SHCMIDIEndpoints(BOOL inputs) {
    ItemCount count = inputs ? MIDIGetNumberOfSources() : MIDIGetNumberOfDestinations();
    NSMutableArray<NSNumber *> *endpoints = [NSMutableArray arrayWithCapacity:count];
    for (ItemCount index = 0; index < count; ++index) {
        MIDIEndpointRef endpoint = inputs ? MIDIGetSource(index) : MIDIGetDestination(index);
        if (endpoint) [endpoints addObject:@(endpoint)];
    }
    return endpoints;
}

static NSString *SHCMIDIPortList(BOOL inputs) {
    NSMutableArray<NSString *> *names = [NSMutableArray array];
    for (NSNumber *item in SHCMIDIEndpoints(inputs)) {
        CFStringRef name = nullptr;
        MIDIObjectGetStringProperty(item.unsignedIntValue, kMIDIPropertyDisplayName, &name);
        [names addObject:name ? (NSString *)name : @"Unnamed MIDI port"];
        if (name) CFRelease(name);
    }
    return names.count ? [names componentsJoinedByString:@"\n"] : @"None";
}

- (void)customSettingViewShowMIDIDevices {
    NSString *message = [NSString stringWithFormat:@"Inputs\n%@\n\nOutputs\n%@",
                         SHCMIDIPortList(YES), SHCMIDIPortList(NO)];
    UIAlertController *devices = [UIAlertController alertControllerWithTitle:@"MIDI Devices"
        message:message preferredStyle:UIAlertControllerStyleAlert];
    [devices addAction:[UIAlertAction actionWithTitle:@"Scan for BLE MIDI" style:UIAlertActionStyleDefault
        handler:^(UIAlertAction *action) {
            CABTMIDICentralViewController *scanner = [[CABTMIDICentralViewController alloc] init];
            scanner.title = @"Bluetooth MIDI";
            scanner.navigationItem.rightBarButtonItem = [[[UIBarButtonItem alloc]
                initWithBarButtonSystemItem:UIBarButtonSystemItemDone target:self
                action:@selector(closeMIDIScanner:)] autorelease];
            UINavigationController *navigation = [[UINavigationController alloc] initWithRootViewController:scanner];
            [self presentViewController:navigation animated:YES completion:nil];
            [navigation release];
            [scanner release];
        }]];
    [devices addAction:[UIAlertAction actionWithTitle:@"Close" style:UIAlertActionStyleCancel handler:nil]];
    [self presentViewController:devices animated:YES completion:nil];
}

- (void)closeMIDIScanner:(id)sender {
    [self dismissViewControllerAnimated:YES completion:nil];
}

- (void)refreshMIDIPortsIfNeeded {
    if (!dspFaust->getMIDIIsOn()) return;
    NSTimeInterval now = [NSProcessInfo processInfo].systemUptime;
    if (now < _nextMIDIEndpointCheck) return;
    _nextMIDIEndpointCheck = now + 1.0;
    NSArray<NSNumber *> *endpoints =
        [SHCMIDIEndpoints(YES) arrayByAddingObjectsFromArray:SHCMIDIEndpoints(NO)];
    if ([_midiEndpoints isEqualToArray:endpoints]) return;
    [_midiEndpoints release];
    _midiEndpoints = [endpoints copy];
    dispatch_async(_audioQueue, ^{
        if (dspFaust->isRunning()) dspFaust->reconnectMIDIPorts();
    });
}

- (void)customSettingViewSetOSCWithAddress:(nonnull NSString *)ip inPort:(nonnull NSString *)inPort outPort:(nonnull NSString *)outPort {
    
    dspFaust->setOSCValue([ip cStringUsingEncoding:[NSString defaultCStringEncoding]], [inPort cStringUsingEncoding:[NSString defaultCStringEncoding]], [outPort cStringUsingEncoding:[NSString defaultCStringEncoding]]);
    
    _tips.hidden=false;
    _tips.text = @"Run Piece Again for New OSC Config";
    
    [[NSUserDefaults standardUserDefaults] setObject:ip forKey:@"oscAddress"];
    [[NSUserDefaults standardUserDefaults] setObject:inPort forKey:@"oscInPort"];
    [[NSUserDefaults standardUserDefaults] setObject:outPort forKey:@"oscOutPort"];
    
    [[NSUserDefaults standardUserDefaults] synchronize];
    
}

- (void)resumeMotionAndGUI {
    if ((!_audioReady && !_remoteOnly) || !checkPass || _motionManager) return;
    if (!_remoteOnly) [self initFrame];
    _motionManager = [[CMMotionManager alloc] init];
    NSUInteger generation = ++_motionGeneration;
    NSOperationQueue *queue = [NSOperationQueue mainQueue];
    CMMotionManager *manager = _motionManager;
    manager.accelerometerUpdateInterval = _motionInterval;
    manager.gyroUpdateInterval = _motionInterval;
    manager.deviceMotionUpdateInterval = _motionInterval;

    if (manager.accelerometerAvailable)
        [manager startAccelerometerUpdatesToQueue:queue withHandler:^(CMAccelerometerData *data, NSError *error) {
            if (error || !data || generation != _motionGeneration) return;
            const double values[] = {data.acceleration.x, data.acceleration.y, data.acceleration.z};
            [_activeRelay accelerationWithX:values[0] * ONE_G y:values[1] * ONE_G z:values[2] * ONE_G];
            if (!_audioReady) return;
            for (int axis = 0; axis < 3; ++axis) if (std::isfinite(values[axis])) {
                dspFaust->propagateAcc(axis, values[axis] * ONE_G);
                dspFaustMotion->propagateAcc(axis, values[axis] * ONE_G);
            }
        }];

    if (_remoteOnly) {
        [self startUpdateGUI];
        return;
    }
    if (manager.gyroAvailable)
        [manager startGyroUpdatesToQueue:queue withHandler:^(CMGyroData *data, NSError *error) {
            if (error || !data || generation != _motionGeneration || !_audioReady) return;
            const double values[] = {data.rotationRate.x, data.rotationRate.y, data.rotationRate.z};
            for (int axis = 0; axis < 3; ++axis) if (std::isfinite(values[axis])) {
                dspFaust->propagateGyr(axis, values[axis]);
                dspFaustMotion->propagateGyr(axis, values[axis]);
            }
        }];

    if (manager.deviceMotionAvailable)
        [manager startDeviceMotionUpdatesToQueue:queue withHandler:^(CMDeviceMotion *motion, NSError *error) {
            if (error || !motion || generation != _motionGeneration || !_audioReady) return;
            CMQuaternion q = motion.attitude.quaternion;
            if (!_motionPose.update(q.w, q.x, q.y, q.z)) return;
            CMRotationMatrix m = motion.attitude.rotationMatrix;
            dspFaust->motionRender(m.m11, m.m12, m.m13, m.m21, m.m22, m.m23, m.m31, m.m32, m.m33);
            if (_framePending) {
                dspFaust->initFrame();
                _framePending = NO;
            }
            if (yawIsOn) dspFaust->setParamValue(yawAddress, _motionPose.yaw);
            if (pitchIsOn) dspFaust->setParamValue(pitchAddress, _motionPose.pitch);
            if (rollIsOn) dspFaust->setParamValue(rollAddress, _motionPose.roll);
            if (quaternionwIsOn) dspFaust->setParamValue(quaternionwAddress, _motionPose.rotation[0]);
            if (quaternionxIsOn) dspFaust->setParamValue(quaternionxAddress, _motionPose.rotation[1]);
            if (quaternionyIsOn) dspFaust->setParamValue(quaternionyAddress, _motionPose.rotation[2]);
            if (quaternionzIsOn) dspFaust->setParamValue(quaternionzAddress, _motionPose.rotation[3]);

            CMAcceleration acc = motion.userAcceleration;
            if (useraccxIsOn && std::isfinite(acc.x)) dspFaust->setParamValue(useraccxAddress, acc.x);
            if (useraccyIsOn && std::isfinite(acc.y)) dspFaust->setParamValue(useraccyAddress, acc.y);
            if (useracczIsOn && std::isfinite(acc.z)) dspFaust->setParamValue(useracczAddress, acc.z);
        }];

    if ((magneticHeadingIsOn || setref_compIsOn) && [CLLocationManager headingAvailable]) {
        _locationManager = [[CLLocationManager alloc] init];
        _locationManager.delegate = self;
        _locationManager.headingFilter = 5;
        [_locationManager startUpdatingHeading];
    }
    [self startUpdateGUI];
}

- (void)stopMotion {
    ++_motionGeneration;
    [_motionManager stopAccelerometerUpdates];
    [_motionManager stopGyroUpdates];
    [_motionManager stopDeviceMotionUpdates];
    [_motionManager release];
    _motionManager = nil;
    [_locationManager stopUpdatingHeading];
    _locationManager.delegate = nil;
    [_locationManager release];
    _locationManager = nil;
}

- (void)releasePerformanceTouches {
    [self cancelShcuiEditor];
    for (CustomButton *button in self.customTabView.customButtons) [button cancelInput];
    [self releaseScreenTouch];
}

- (void)appResignedActive:(NSNotification *)notification {
    [self releasePerformanceTouches];
    [self stopMotion];
    [self stopUpdateGUI];
}

- (void)appEnteredBackground:(NSNotification *)notification {
    [_activeRelay close];
    [self requestAudio:NO];
}

- (void)requestOSCLocalNetworkIfNeeded {
    if (_requestedOSCLocalNetwork || !_dspReady || !dspFaust->getOSCIsOn() ||
        [UIApplication sharedApplication].applicationState != UIApplicationStateActive ||
        oscAddress.length == 0 || oscOutPort.length == 0) return;

    // A foreground UDP connection lets iOS request access even if the first
    // OSC send happened while the app was still becoming active.
    nw_endpoint_t endpoint = nw_endpoint_create_host(oscAddress.UTF8String, oscOutPort.UTF8String);
    nw_parameters_t parameters = nw_parameters_create_secure_udp(
        NW_PARAMETERS_DISABLE_PROTOCOL, NW_PARAMETERS_DEFAULT_CONFIGURATION);
    nw_connection_t connection = nw_connection_create(endpoint, parameters);
    [endpoint release];
    [parameters release];
    if (!connection) return;
    _requestedOSCLocalNetwork = YES;
    nw_connection_set_queue(connection, dispatch_get_main_queue());
    nw_connection_set_state_changed_handler(connection, ^(nw_connection_state_t state, nw_error_t error) {
        if (state == nw_connection_state_waiting) {
            nw_path_t path = nw_connection_copy_current_path(connection);
            if (path && nw_path_get_unsatisfied_reason(path) == nw_path_unsatisfied_reason_local_network_denied)
                NSLog(@"OSC is waiting for Local Network access");
            [path release];
        } else if (state == nw_connection_state_ready || state == nw_connection_state_failed) {
            nw_connection_set_state_changed_handler(connection, nil);
            nw_connection_cancel(connection);
        }
    });
    nw_connection_start(connection);
    dispatch_after(dispatch_time(DISPATCH_TIME_NOW, 30 * NSEC_PER_SEC), dispatch_get_main_queue(), ^{
        nw_connection_set_state_changed_handler(connection, nil);
        nw_connection_cancel(connection);
    });
    [connection release];
}

- (void)appBecameActive:(NSNotification *)notification {
    [self requestOSCLocalNetworkIfNeeded];
    if (_remoteOnly) [self resumeMotionAndGUI];
    else if (!_audioInterrupted) [self requestAudio:YES];
}

- (void)audioInterrupted:(NSNotification *)notification {
    dispatch_async(dispatch_get_main_queue(), ^{
        BOOL began = [notification.userInfo[AVAudioSessionInterruptionTypeKey] unsignedIntegerValue]
                     == AVAudioSessionInterruptionTypeBegan;
        _audioInterrupted = began;
        if (began && _remoteOnly) [_activeRelay close];
        [self requestAudio:!began && [UIApplication sharedApplication].applicationState == UIApplicationStateActive
                                    && ([notification.userInfo[AVAudioSessionInterruptionOptionKey] unsignedIntegerValue]
                                        & AVAudioSessionInterruptionOptionShouldResume)];
    });
}

- (void)requestAudio:(BOOL)start {
    if (!_dspReady) return;
    if (start && (_remoteSettingsOpen || _remoteOnly)) return;
    if (!start) {
        [self appResignedActive:nil];
        _audioReady = NO;
    }
    NSUInteger request = ++_audioRequest;
    BOOL deactivateSession = !start && _remoteOnly;
    dispatch_async(_audioQueue, ^{
        BOOL running = NO;
        if (start) {
            BOOL session = [[AVAudioSession sharedInstance] setActive:YES error:nil];
            if (session) {
                BOOL motion = dspFaustMotion->isRunning() || dspFaustMotion->start();
                running = motion && (dspFaust->isRunning() || dspFaust->start());
            }
        } else {
            if (dspFaust->isRunning()) dspFaust->stop();
            if (dspFaustMotion->isRunning()) dspFaustMotion->stop();
            if (deactivateSession) {
                NSError *error = nil;
                if (![[AVAudioSession sharedInstance] setActive:NO error:&error]) {
                    NSLog(@"Remote Only audio session deactivation failed: %@", error);
                }
            }
        }
        dispatch_async(dispatch_get_main_queue(), ^{
            if (request != _audioRequest) return;
            _audioReady = running && [UIApplication sharedApplication].applicationState == UIApplicationStateActive;
            if (_audioReady && !_remoteOnly) dspFaust->setLocalAudioMuted(false);
            if ((_audioReady || _remoteOnly) && UIApplication.sharedApplication.applicationState == UIApplicationStateActive)
                [self resumeMotionAndGUI];
        });
    });
}

- (void)initFrame {
    _motionPose.reset();
    _framePending = YES;
}

- (IBAction)setRef:(id)sender {
    
    [self initFrame];
    
    
}



- (void)locationManager:(CLLocationManager *)manager didUpdateHeading:(CLHeading *)newHeading{
    
    if (manager != _locationManager || !_audioReady || newHeading.headingAccuracy < 0) return;
    magnetic = newHeading.magneticHeading;
    
    if (magnetic-offset>0) {
        magneticNormal = magnetic-offset;
    } else {
        magneticNormal = magnetic-offset+360.00f;
    }
    
    if (magneticNormal<=180) {
        magneticNew = magneticNormal/180.00f;
    } else {
        magneticNew = (360.00f - magneticNormal)/180.00f;
    }
    
    if (magneticHeadingIsOn) {
        dspFaust->setParamValue(magneticHeadingAddress, magneticNew);
    }
    
    
}

- (void)startUpdateGUI
{
    if (_guiTimer) return;
    _guiTimer = [NSTimer scheduledTimerWithTimeInterval:1./kGUIUpdateRate target:self
                                               selector:@selector(updateGUI) userInfo:nil repeats:YES];
}

// Stop updating
- (void)stopUpdateGUI
{
    [_guiTimer invalidate];
    _guiTimer = nil;
}


- (void)updateGUI
{
    if (!_audioReady && !_remoteOnly) return;
    if (_audioReady && !_remoteOnly) [self refreshMIDIPortsIfNeeded];
    if (stateIsOn) {
        NSString *path = [NSString stringWithUTF8String:stateAddress];
        NSNumber *remote = _remoteOnly ? [_activeRelay meter:path] ?: [_activeRelay value:path] : nil;
        _tips.text = [NSString stringWithFormat:@"State = %1.f",
            _remoteOnly ? remote.floatValue : dspFaust->getParamValue(stateAddress)];
    }
    
    if (_audioReady && setref_compIsOn && dspFaust->getParamValue(setref_compAddress)==1) {
        
        if (cnt<2) {
            offset = magnetic;
            NSLog(@"initCompass");
            cnt++;
        }
    } else{
        cnt=1;
    }
    
    if (_audioReady && setref_rotaIsOn && dspFaust->getParamValue(setref_rotaAddress)==1) {
        if (cnt2<2) {
            [self initFrame];
            NSLog(@"initRotation");
            cnt2++;
        }
    } else{
        cnt2=1;
    }
    
    
    //Vumeter
    for (CustomButton *button in self.customTabView.customBargraphs) {
        [self sendValueToVumeter:button];
    }
    
    for (CustomButton *button in [self.customTabView activePageControls]) {
        if (button.enumValues.count || button.usesKnob || [button.customButtonType isEqual:@"nentry"]) {
            [self refreshStyledInput:button];
        } else if ((_remoteOnly || _activeRelay.isOpen || dspFaust->getOSCIsOn() || dspFaust->getMIDIIsOn()) &&
                   ![button.customButtonType hasSuffix:@"bargraph"]) {
            [self sendValueToTouchUI:button];
        }
    }

}

- (void)writeScreenValue:(float)value address:(const char *)address {
    if (_remoteOnly) [_activeRelay gesture:[NSString stringWithUTF8String:address] value:value];
    else if (_audioReady) dspFaust->setParamValue(address, value);
}

- (void)sendScreenTouch:(UITouch *)touch {
    CGPoint point = [touch locationInView:self.view];
    CGSize size = self.view.bounds.size;
    if (size.width <= 0 || size.height <= 0) return;
    if (screenXIsOn) [self writeScreenValue:MIN(MAX(point.x / size.width, 0), 1) address:screenXAddress];
    if (screenYIsOn) [self writeScreenValue:1 - MIN(MAX(point.y / (size.height / 2), 0), 1) address:screenYAddress];
}

- (void)touchesBegan:(NSSet<UITouch *> *)touches withEvent:(UIEvent *)event {
    if ((!_audioReady && !_remoteOnly) || _screenTouch || self.myCustomSettingView.superview ||
        !(touchGateIsOn || screenXIsOn || screenYIsOn || (cueIsOn && !newCueIsOn))) return;
    UITouch *touch = touches.anyObject;
    if ([touch locationInView:self.view].y >= self.view.bounds.size.height / 2) return;
    _screenTouch = [touch retain];
    if (touchGateIsOn) [self writeScreenValue:1 address:touchGateAddress];
    if (!_remoteOnly && cueIsOn && !newCueIsOn) [self counter];
    _touch.alpha = 1;
    [self sendScreenTouch:touch];
}

- (void)touchesMoved:(NSSet<UITouch *> *)touches withEvent:(UIEvent *)event {
    if ((_audioReady || _remoteOnly) && _screenTouch && [touches containsObject:_screenTouch]) [self sendScreenTouch:_screenTouch];
}

- (void)touchesEnded:(NSSet<UITouch *> *)touches withEvent:(UIEvent *)event {
    if (!_screenTouch || ![touches containsObject:_screenTouch]) return;
    if (_audioReady || _remoteOnly) [self sendScreenTouch:_screenTouch];
    [self releaseScreenTouch];
}

- (void)touchesCancelled:(NSSet<UITouch *> *)touches withEvent:(UIEvent *)event {
    if (_screenTouch && [touches containsObject:_screenTouch]) [self releaseScreenTouch];
}

- (void)releaseScreenTouch {
    if (!_screenTouch) return;
    [_screenTouch release];
    _screenTouch = nil;
    if (touchGateIsOn) [self writeScreenValue:0 address:touchGateAddress];
    _touch.alpha = 0.1;
}

-(void) counter {
    if (_remoteOnly) return;
    if (cueIndexNext < 0 || cueIndexNext >= (NSInteger)myCueNumArrary.count ||
        myCueNumArrary.count != myCueTipsArrary.count) return;
    
    cueIndex = cueIndexNext;
    cueNum = [[myCueNumArrary objectAtIndex:cueIndex] integerValue];
    _cue.text= [NSString stringWithFormat:@"%ld",(long)cueNum];
    _tips.text = [NSString stringWithFormat:@"Current Cue: %@", [myCueTipsArrary objectAtIndex:cueIndex]];
    if (cueIsOn) {
        dspFaust->setParamValue(cueAddress, cueNum);
    }
    if (cueIndexNext + 1 < (NSInteger)myCueNumArrary.count && myCueNumArrary.count == myCueTipsArrary.count) {
        cueIndexNext++;
        cueNumNext = [[myCueNumArrary objectAtIndex:cueIndexNext] integerValue];
        _cueNext.text= [NSString stringWithFormat:@"%ld",(long)cueNumNext];
    }
}



- (IBAction)setOSC:(id)sender {
    
    [_ip resignFirstResponder];
    [_inPort resignFirstResponder];
    [_outPort resignFirstResponder];
    
    NSString* _oscIPOutputText = _ip.text;
    NSString* _oscInputPortText = _inPort.text;
    NSString* _oscOutputPortText = _outPort.text;
    
    dspFaust->setOSCValue([_oscIPOutputText cStringUsingEncoding:[NSString defaultCStringEncoding]], [_oscInputPortText cStringUsingEncoding:[NSString defaultCStringEncoding]], [_oscOutputPortText cStringUsingEncoding:[NSString defaultCStringEncoding]]);
    
    _tips.hidden=false;
    _tips.text = @"RESTART APP for New Setting";
    
    [[NSUserDefaults standardUserDefaults] setObject:_oscIPOutputText forKey:@"oscAddress"];
    [[NSUserDefaults standardUserDefaults] setObject:_oscInputPortText forKey:@"oscInPort"];
    [[NSUserDefaults standardUserDefaults] setObject:_oscOutputPortText forKey:@"oscOutPort"];
    
    [[NSUserDefaults standardUserDefaults] synchronize];
}

- (IBAction)setParam:(id)sender {
    
    if (_setParam.isOn) {
        _ip.hidden=false;
        _inPort.hidden=false;
        _outPort.hidden=false;
        _setOSC.hidden=false;
        if (self._motionAudioParamArray.count != 0) {
            // Select the first row by default
            [_pikerView selectRow:0 inComponent:0 animated:NO];
                // Manually call the delegate method to initialize based on the selected row
            [self pickerView:_pikerView didSelectRow:0 inComponent:0];
            _pikerView.hidden = false;
            _motionParam.hidden=false;
            _motionParamSend.hidden=false;
            _initParam.hidden=false;
        }
        _setRefrence.hidden=false;
        
    } else {
        _ip.hidden=true;
        _inPort.hidden=true;
        _outPort.hidden=true;
        _setOSC.hidden=true;
        _initParam.hidden=true;
        _pikerView.hidden= true;
        _motionParam.hidden=true;
        _motionParamSend.hidden=true;
        _setRefrence.hidden=true;
        [_ip resignFirstResponder];
        [_inPort resignFirstResponder];
        [_outPort resignFirstResponder];
        [_motionParam resignFirstResponder];
    }
    
}

- (IBAction)initCue:(id)sender {
    if (_remoteOnly) return;
    
    if (cueIsOn && myCueNumArrary.count && myCueNumArrary.count == myCueTipsArrary.count) {
        cueIndex = 0;
        cueNum = [[myCueNumArrary objectAtIndex:cueIndex] integerValue];
        _cue.text= [NSString stringWithFormat:@"%ld",(long)cueNum];
        cueIndexNext = MIN(1, (NSInteger)myCueNumArrary.count - 1);
        cueNumNext = [[myCueNumArrary objectAtIndex:cueIndexNext] integerValue];
        _cueNext.text= [NSString stringWithFormat:@"%ld",(long)cueNumNext];
        
        dspFaust->setParamValue(cueAddress, cueNum);
        
        _tips.text = [NSString stringWithFormat:@"Current Cue: %@", [myCueTipsArrary objectAtIndex:cueIndex]];
    }
    
    /*  comment init part for now
     if (stateIsOn) {
     dspFaust->setParamValue(initAddress, 1);
     // delay pour init
     dispatch_time_t popTime = dispatch_time(DISPATCH_TIME_NOW, (int64_t)(1 * NSEC_PER_SEC));
     dispatch_after(popTime, dispatch_get_main_queue(), ^(void){
     dspFaust->setParamValue(initAddress, 0);
     });
     }
     */
}



- (IBAction)nextCue:(id)sender {
    if (_remoteOnly) return;
    
    if (cueIndexNext + 1 < (NSInteger)myCueNumArrary.count && myCueNumArrary.count == myCueTipsArrary.count) {
        cueIndexNext++;
        cueNumNext = [[myCueNumArrary objectAtIndex:cueIndexNext] integerValue];
        _cueNext.text= [NSString stringWithFormat:@"%ld",(long)cueNumNext];
        _tips.text = [NSString stringWithFormat:@"Next Cue: %@", [myCueTipsArrary objectAtIndex:cueIndexNext]];
    }
    
}

- (IBAction)prevCue:(id)sender {
    if (_remoteOnly) return;
    
    if (cueIndexNext > 0 && cueIndexNext <= (NSInteger)myCueNumArrary.count && myCueNumArrary.count == myCueTipsArrary.count) {
        cueIndexNext--;
        cueNumNext = [[myCueNumArrary objectAtIndex:cueIndexNext] integerValue];
        _cueNext.text= [NSString stringWithFormat:@"%ld",(long)cueNumNext];
        _tips.text = [NSString stringWithFormat:@"Next Cue: %@", [myCueTipsArrary objectAtIndex:cueIndexNext]];
    }
}

- (IBAction)defaultMotionLibParam:(id)sender {

    // Find the label index of the edited parameter
    int i = -1;
    for (i=0; i<self._motionLibParamArray.count; i++) {
        if (motionLibParamsOn[i]) {
            break;
        }
    }
    
    // Find the label of the edited parameter using its index
    std::string param = [self._motionLibParamArray[i] UTF8String];
    
    // Change value of all addresses with the same label
    for (int i=0; i<self._motionLibParamArray.count; i++) {
        if ([self._motionLibParamArray[i] UTF8String] ==  param) {
            dspFaustMotion->setParamValue([self._motionLibParamAddress[i] UTF8String], dspFaustMotion->getParamInit([self._motionLibParamAddress[i] UTF8String]));
            
            [[NSUserDefaults standardUserDefaults] setFloat:dspFaustMotion->getParamInit([self._motionLibParamAddress[i] UTF8String]) forKey:self._motionLibParamArray[i]];
            [[NSUserDefaults standardUserDefaults] synchronize];
        }
    }
    
    
    [self.myCustomSettingView.pickerView1 selectRow:0 inComponent:0 animated:NO];
    
    // Manually call the delegate method to initialize based on the selected row
    [self pickerView:self.myCustomSettingView.pickerView1 didSelectRow:0 inComponent:0];
    
}

- (IBAction)defaultMotionAudioParam:(id)sender {
    
    
    [_ip resignFirstResponder];
    [_inPort resignFirstResponder];
    [_outPort resignFirstResponder];
    [_motionParam resignFirstResponder];
    
//    for (int i=0; i<self.dspFaustMotion->getParamsCount(); i++) {
//        self.dspFaustMotion->setParamValue(i, self.dspFaustMotion->getParamInit(i));
//    }
    
    for (int i=0; i<dspFaust->getParamsCount(); i++) {
        dspFaust->setParamValue(i, dspFaust->getParamInit(i));
    }
    
    _motionParam.text = @"Done";
    [_pikerView selectRow:0 inComponent:0 animated:NO];
    
    // Find the label index of the edited parameter
    int i = -1;
    for (i=0; i<self._motionAudioParamArray.count; i++) {
        if (motionAudioParamsOn[i]) {
            break;
        }
    }
    
    // Find the label of the edited parameter using its index
    std::string param = [self._motionAudioParamArray[i] UTF8String];
    
    // Change value of all addresses with the same label
    for (int i=0; i<self._motionAudioParamArray.count; i++) {
        if ([self._motionAudioParamArray[i] UTF8String] ==  param) {
            dspFaust->setParamValue([self._motionAudioParamAddress[i] UTF8String], dspFaust->getParamInit([self._motionAudioParamAddress[i] UTF8String]));
            
            [[NSUserDefaults standardUserDefaults] setFloat:dspFaust->getParamInit([self._motionAudioParamAddress[i] UTF8String]) forKey:self._motionAudioParamArray[i]];
            [[NSUserDefaults standardUserDefaults] synchronize];
        }
    }
    
    // Manually call the delegate method to initialize based on the selected row
    [self pickerView:_pikerView didSelectRow:0 inComponent:0];
    

    [self.myCustomSettingView.pickerView2 selectRow:0 inComponent:0 animated:NO];
    
    // Manually call the delegate method to initialize based on the selected row
    [self pickerView:self.myCustomSettingView.pickerView2 didSelectRow:0 inComponent:0];
    
    
    [self releasePerformanceTouches];
    [self.customTabView removeFromSuperview];
    self.customTabView = nil;
    
    // between tips and setting button
    CGFloat additionalButtonViewY = self.tips.frame.origin.y + self.tips.frame.size.height;
    CGFloat additionalButtonViewYMax = self.customSettingButton.frame.origin.y;
    //CGFloat additionalButtonViewYMax = self.ip.frame.origin.y;
    CGFloat additionalButtonViewHeight = additionalButtonViewYMax - additionalButtonViewY;
    
    // 创建一个 CustomTabView 实例
    self.customTabView = [[CustomTabView alloc] initWithFrame:CGRectMake(0, additionalButtonViewY, self.view.frame.size.width, additionalButtonViewHeight)];
    self.customTabView.delegate = self;
    [self.view addSubview:self.customTabView];
    
    
    dspFaust->checkAdress();
    [self checkAddress];
    
    // 将第一个子视图移到最前面显示
    [self.view bringSubviewToFront:self.myCustomSettingView];
    
    //[self resetDefaultParams];
    
    
}

- (IBAction)defautParam:(id)sender {
    
    
    [_ip resignFirstResponder];
    [_inPort resignFirstResponder];
    [_outPort resignFirstResponder];
    [_motionParam resignFirstResponder];
    
    for (int i=0; i<dspFaustMotion->getParamsCount(); i++) {
        dspFaustMotion->setParamValue(i, dspFaustMotion->getParamInit(i));
    }
    
    for (int i=0; i<dspFaust->getParamsCount(); i++) {
        dspFaust->setParamValue(i, dspFaust->getParamInit(i));
    }
    
    //_motionParam.text = @"Done";
    

   
    [self releasePerformanceTouches];
    [self.customTabView removeFromSuperview];
    
    // 创建另一个标签页
    // between tips and setting button
//    CGFloat additionalButtonViewY = self.tips.frame.origin.y + self.tips.frame.size.height;
//    CGFloat additionalButtonViewYMax = self.ip.frame.origin.y;
//    CGFloat additionalButtonViewHeight = additionalButtonViewYMax - additionalButtonViewY;
    // between tips and setting button
    CGFloat additionalButtonViewY = self.tips.frame.origin.y + self.tips.frame.size.height;
    CGFloat additionalButtonViewYMax = self.customSettingButton.frame.origin.y;
    //CGFloat additionalButtonViewYMax = self.ip.frame.origin.y;
    CGFloat additionalButtonViewHeight = additionalButtonViewYMax - additionalButtonViewY;
    
    // 创建一个 CustomTabView 实例
    self.customTabView = [[CustomTabView alloc] initWithFrame:CGRectMake(0, additionalButtonViewY, self.view.frame.size.width, additionalButtonViewHeight)];
    self.customTabView.delegate = self;
    [self.view addSubview:self.customTabView];
    
    dspFaust->checkAdress();
    [self checkAddress];
    
    [self resetDefaultParams];
    
    // Select the first row by default
    [_pikerView selectRow:0 inComponent:0 animated:NO];
        
        // Manually call the delegate method to initialize based on the selected row
    [self pickerView:_pikerView didSelectRow:0 inComponent:0];
    
    
}


- (UIView *)pickerView:(UIPickerView *)pickerView viewForRow:(NSInteger)row forComponent:(NSInteger)component reusingView:(UIView *)view
{
    UILabel *label = [[UILabel alloc] initWithFrame:CGRectMake(0, 0, pickerView.frame.size.width, 44)];
    label.backgroundColor = [UIColor clearColor];
    label.textColor = [UIColor whiteColor];
    label.textAlignment = NSTextAlignmentCenter;
    label.font = [UIFont boldSystemFontOfSize:16];
    label.adjustsFontSizeToFitWidth = YES;

    NSArray *arr = nil;
    if (pickerView.tag == 1)      arr = self._motionLibParamArray;
    else if (pickerView.tag == 2) arr = self._motionAudioParamArray;
    else                          arr = self._motionAudioParamArray;
    if (arr && row >= 0 && row < (NSInteger)arr.count) label.text = arr[row];
    return label;
}


-(void)pickerView:(UIPickerView *)pickerView didSelectRow:(NSInteger)row inComponent:(NSInteger)component {

    if (pickerView.tag == 1) {
        if (!self._motionLibParamArray || row >= (NSInteger)self._motionLibParamArray.count) return;
        for (int i=0; i< self._motionLibParamArray.count; i++) motionLibParamsOn[i]=false;
        motionLibParamsOn[row]=true;
        self.myCustomSettingView.param1.text = [NSString stringWithFormat:@"%.2f", dspFaustMotion->getParamValue([self._motionLibParamAddress[row] UTF8String])];

    } else if (pickerView.tag == 2) {
        if (!self._motionAudioParamArray || row >= (NSInteger)self._motionAudioParamArray.count) return;
        for (int i=0; i< self._motionAudioParamArray.count; i++) motionAudioParamsOn[i]=false;
        motionAudioParamsOn[row]=true;
        [self.myCustomSettingView.param2 setText:[NSString stringWithFormat:@"%.2f", dspFaust->getParamValue([self._motionAudioParamAddress[row] UTF8String])]];

    } else {
        if (!self._motionAudioParamArray || row >= (NSInteger)self._motionAudioParamArray.count) return;
        for (int i=0; i< self._motionAudioParamArray.count; i++) motionAudioParamsOn[i]=false;
        motionAudioParamsOn[row]=true;
        _motionParam.text = [NSString stringWithFormat:@"%.2f", dspFaust->getParamValue([self._motionAudioParamAddress[row] UTF8String])];
    }
}

// number Of Components
- (NSInteger)numberOfComponentsInPickerView:(UIPickerView *)pickerView
{
    return 1;
}

// number Of Rows In Component
- (NSInteger)pickerView:(UIPickerView *)pickerView numberOfRowsInComponent:   (NSInteger)component
{
    
    // for setting view
    if (pickerView.tag == 2) {
        
        return self._motionAudioParamArray.count;
        
    } else if (pickerView.tag == 1) {
        
        return self._motionLibParamArray.count;
        
    } else {
        return self._motionAudioParamArray.count;
    }
    
    
}


- (NSString*)pickerView:(UIPickerView *)pickerView titleForRow:(NSInteger)row forComponent:(NSInteger)component{
    NSArray *arr = nil;
    if (pickerView.tag == 1)      arr = self._motionLibParamArray;
    else if (pickerView.tag == 2) arr = self._motionAudioParamArray;
    else                          arr = self._motionAudioParamArray;
    if (arr && row >= 0 && row < (NSInteger)arr.count) return arr[row];
    return @"";
}


- (IBAction)motionParamSend:(id)sender {
//    
    [_motionParam resignFirstResponder];
    /*
     for (int i=0; i< self._motionAudioParamArray.count; i++) {
     if (paramsOn[i]) {
     self.dspFaustMotion->setParamValue([self._motionAudioParamAddress[i] UTF8String], [_motionParam.text floatValue]);
     [[NSUserDefaults standardUserDefaults] setFloat:[_motionParam.text floatValue] forKey:self._motionAudioParamArray[i]];
     }
     }
     */
    // Find the label index of the edited parameter
    int i = -1;
    for (i=0; i<self._motionAudioParamArray.count; i++) {
        if (motionAudioParamsOn[i]) {
            break;
        }
    }
    
    // Find the label of the edited parameter using its index
    std::string param = [self._motionAudioParamArray[i] UTF8String];
    
    // Change value of all addresses with the same label
    for (int i=0; i<self._motionAudioParamArray.count; i++) {
        if ([self._motionAudioParamArray[i] UTF8String] ==  param) {
            dspFaust->setParamValue([self._motionAudioParamAddress[i] UTF8String], [_motionParam.text floatValue]);
            //[[NSUserDefaults standardUserDefaults] setFloat:[_motionParam.text floatValue] forKey:self._motionAudioParamArray[i]];
        }
    }
    
}

- (void)customSettingViewSetMotionLibParamWithValue:(NSString *)value{
    
    // Find the label index of the edited parameter
    int i = -1;
    for (i=0; i<self._motionLibParamArray.count; i++) {
        if (motionLibParamsOn[i]) {
            break;
        }
    }
    
    // Find the label of the edited parameter using its index
    std::string param = [self._motionLibParamArray[i] UTF8String];
    
    // Change value of all addresses with the same label
    for (int i=0; i<self._motionLibParamArray.count; i++) {
        if ([self._motionLibParamArray[i] UTF8String] ==  param) {
            dspFaustMotion->setParamValue([self._motionLibParamAddress[i] UTF8String], [value floatValue]);
            [[NSUserDefaults standardUserDefaults] setFloat:[value floatValue] forKey:self._motionLibParamArray[i]];
            [[NSUserDefaults standardUserDefaults] synchronize];
        }
    }
    
}

- (void)customSettingViewSetParamWithValue:(NSString *)value {
    
    // Find the label index of the edited parameter
    int i = -1;
    for (i=0; i<self._motionAudioParamArray.count; i++) {
        if (motionAudioParamsOn[i]) {
            break;
        }
    }
    
    // Find the label of the edited parameter using its index
    std::string param = [self._motionAudioParamArray[i] UTF8String];
    
    // Change value of all addresses with the same label
    for (int i=0; i<self._motionAudioParamArray.count; i++) {
        if ([self._motionAudioParamArray[i] UTF8String] ==  param) {
            dspFaust->setParamValue([self._motionAudioParamAddress[i] UTF8String], [value floatValue]);
            [[NSUserDefaults standardUserDefaults] setFloat:[value floatValue] forKey:self._motionAudioParamArray[i]];
            [[NSUserDefaults standardUserDefaults] synchronize];
        }
    }
    
    
    
}


- (void)dealloc {
    _activeRelay.delegate = nil;
    [_activeRelay close];
    [_activeRelay release];
    [[NSNotificationCenter defaultCenter] removeObserver:self];
    if (_audioQueue) dispatch_release(_audioQueue);
    [_touch release];
    [_cue release];
    [_tips release];
    [_ip release];
    [_inPort release];
    [_outPort release];
    [_setParam release];
    [_setOSC release];
    [_titleApp release];
    [_init release];
    [_pikerView release];
    [_motionParam release];
    [_motionParamSend release];
    [_initParam release];
    [_nextCue release];
    [_prevCue release];
    [_cueNext release];
    [_nextCueText release];
    [_cueText release];
    [_setRefrence release];
    [_editingControl release];
    [_midiEndpoints release];
    [myCueNumArrary release];
    [myCueTipsArrary release];
    [_screenTouch release];
    [super dealloc];
}
- (void)viewDidUnload {
    [super viewDidUnload];
    [self stopMotion];
    [self stopUpdateGUI];
}




// Display the title
- (void)displayTitle
{
    NSString* titleString = nil;
    
    
    if (dspFaust->getMeta("name") != NULL)
    {
        const char* name = dspFaust->getMeta("name");
        titleString = [[NSString alloc] initWithCString:name encoding:NSASCIIStringEncoding];
    }
    
    if (dspFaust->getMeta("author") != NULL)
    {
        const char* name = dspFaust->getMeta("author");
        if (titleString)
        {
            titleString = [titleString stringByAppendingFormat:@" | %s", name];
        }
        else
        {
            titleString = [[NSString alloc] initWithCString:name encoding:NSASCIIStringEncoding];
        }
    }
    
    if (!titleString) titleString = @"faust2smartphone | Allen";
    
    _titleApp.text = titleString;
    _titleApp.textAlignment = NSTextAlignmentCenter;
    _titleApp.adjustsFontSizeToFitWidth = YES;
    
}




- (NSUInteger) supportedInterfaceOrientations {
    return UIInterfaceOrientationMaskPortrait;
}

- (UIInterfaceOrientation) preferredInterfaceOrientationForPresentation {
    return UIInterfaceOrientationPortrait;
}
-(BOOL)prefersStatusBarHidden{
    return YES;
}

@end
