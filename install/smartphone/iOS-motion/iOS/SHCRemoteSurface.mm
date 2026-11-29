#import "SHCRemoteSurface.h"
#import "CustomButton.h"

@interface SHCRemoteSurface () <CustomButtonDelegate>
@property (nonatomic, strong) NSMutableDictionary<NSString *, CustomButton *> *controls;
@property (nonatomic, strong) NSMutableDictionary<NSString *, NSValue *> *layouts;
@end

@implementation SHCRemoteSurface
- (instancetype)initWithFrame:(CGRect)frame {
    if ((self = [super initWithFrame:frame])) {
        _controls = [NSMutableDictionary dictionary];
        _layouts = [NSMutableDictionary dictionary];
    }
    return self;
}
- (void)addControl:(NSString *)type label:(NSString *)label address:(NSString *)address
            layout:(CGRect)layout color:(UIColor *)color {
    if (self.controls[address]) return;
    CustomButton *control = [[CustomButton alloc] initWithButtonType:type X:0 Y:0 Width:160 Height:48
                                                                name:label path:address tag:0 selectedColor:color lineInits:@[@0]];
    if (!control) return;
    control.delegate = self;
    control.isAccessibilityElement = YES;
    control.accessibilityLabel = label;
    control.accessibilityIdentifier = address;
    if ([type isEqualToString:@"hbargraph"] || [type isEqualToString:@"vbargraph"]) {
        control.userInteractionEnabled = NO;
        [control configureMeterStyle:@"default" unit:@""];
    }
    self.controls[address] = control;
    self.layouts[address] = [NSValue valueWithCGRect:layout];
    [self addSubview:control];
    [self setNeedsLayout];
}
- (void)layoutSubviews {
    [super layoutSubviews];
    for (NSString *address in self.controls) {
        CGRect box = self.layouts[address].CGRectValue;
        CGRect frame = CGRectMake(box.origin.x * self.bounds.size.width, box.origin.y * self.bounds.size.height,
                                  box.size.width * self.bounds.size.width, box.size.height * self.bounds.size.height);
        if (!CGRectEqualToRect(self.controls[address].frame, frame)) {
            self.controls[address].frame = frame;
            [self.controls[address] initStatus];
        }
    }
}
- (void)showValue:(CGFloat)value minimum:(CGFloat)minimum maximum:(CGFloat)maximum atAddress:(NSString *)address {
    CustomButton *control = self.controls[address];
    if ([control.customButtonType isEqualToString:@"nentry"]) {
        [control displayNentryValue:value unit:@""];
    } else if ([control.customButtonType isEqualToString:@"button"]) {
        control.alpha = value == 0 ? 1.0 : 0.78;
        control.accessibilityValue = value == 0 ? @"0" : @"1";
    } else if (!control.userInteractionEnabled) {
        [control updateMeterRawValue:value minimum:minimum maximum:maximum];
        control.accessibilityValue = [NSString stringWithFormat:@"%.4g", (double)value];
    }
}
- (void)clear {
    for (CustomButton *control in self.controls.allValues) {
        control.delegate = nil;
        [control removeFromSuperview];
    }
    [self.controls removeAllObjects];
    [self.layouts removeAllObjects];
}
- (void)buttonTappedWithPath:(NSString *)path value:(CGFloat)value {
    if (self.writeGate) self.writeGate(path, value);
}
- (void)nentryButton:(CustomButton *)button increment:(NSInteger)direction {
    if (self.stepNumber && direction) self.stepNumber(button.pathForButton, direction);
}
- (void)knobButton:(CustomButton *)button normalizedValue:(CGFloat)value {}
- (void)enumButton:(CustomButton *)button optionIndex:(NSInteger)index {}
- (void)buttonTappedCue {}
- (void)buttonTappedNextCue {}
- (void)buttonTappedPrevCue {}
- (void)buttonTappedInitCue {}
- (void)buttonTappedSetRef {}
- (void)buttonTappedCounter:(NSString *)path tag:(NSInteger)tag {}
- (void)buttonCounterReset:(NSString *)path tag:(NSInteger)tag {}
@end

#import <AVFoundation/AVFoundation.h>
#include "DspFaustMotion.h"
#include "DspFaust.h"
#include <memory>

@implementation SHCLocalInstrument {
    std::unique_ptr<DspFaustMotion> _motion;
    std::unique_ptr<DspFaust> _dsp;
    BOOL _running;
    BOOL _activeSession;
}

static dispatch_queue_t SHCLocalAudioQueue(void) {
    static dispatch_queue_t queue;
    static dispatch_once_t once;
    dispatch_once(&once, ^{
        queue = dispatch_queue_create("org.faust.motion.local-remote", DISPATCH_QUEUE_SERIAL);
    });
    return queue;
}

- (void)prepareWithCompletion:(void (^)(NSString * _Nullable, NSString * _Nullable))completion {
    dispatch_async(SHCLocalAudioQueue(), ^{
        AVAudioSession *session = AVAudioSession.sharedInstance;
        NSError *error = nil;
        NSString *description = nil;
        NSString *metadata = nil;
        if ([session setCategory:AVAudioSessionCategoryPlayback error:&error] &&
            [session setActive:YES error:&error]) {
            self->_activeSession = YES;
            int rate = session.sampleRate > 0 ? (int)session.sampleRate : 48000;
            int frames = 256;
            self->_motion.reset(new DspFaustMotion(rate / frames, 1));
            self->_dsp.reset(new DspFaust(self->_motion.get(), rate, frames));
            const char *json = self->_dsp->getJSONUI();
            if (json) description = [NSString stringWithUTF8String:json];
            const char *meta = self->_dsp->getJSONMeta();
            if (meta) metadata = [NSString stringWithUTF8String:meta];
        }
        dispatch_async(dispatch_get_main_queue(), ^{ completion(description, metadata); });
    });
}

- (void)startWithInputs:(NSArray<NSString *> *)inputs completion:(void (^)(NSDictionary<NSString *, NSNumber *> * _Nullable))completion {
    dispatch_async(SHCLocalAudioQueue(), ^{
        NSMutableDictionary *values = nil;
        if (self->_dsp && (self->_running = self->_dsp->start())) {
            values = [NSMutableDictionary dictionaryWithCapacity:inputs.count];
            for (NSString *address in inputs) {
                values[address] = @(self->_dsp->getParamValue(address.UTF8String));
            }
        }
        dispatch_async(dispatch_get_main_queue(), ^{ completion(values); });
    });
}

- (void)writeValue:(float)value address:(NSString *)address {
    dispatch_async(SHCLocalAudioQueue(), ^{
        if (self->_running) self->_dsp->setParamValue(address.UTF8String, value);
    });
}

- (void)readMeter:(NSString *)address completion:(void (^)(float))completion {
    dispatch_async(SHCLocalAudioQueue(), ^{
        float value = self->_running ? self->_dsp->getParamValue(address.UTF8String) : 0;
        dispatch_async(dispatch_get_main_queue(), ^{ completion(value); });
    });
}

- (void)stop {
    dispatch_async(SHCLocalAudioQueue(), ^{
        if (self->_running) self->_dsp->stop();
        self->_running = NO;
        self->_dsp.reset();
        self->_motion.reset();
        if (self->_activeSession) {
            [AVAudioSession.sharedInstance setActive:NO
                withOptions:AVAudioSessionSetActiveOptionNotifyOthersOnDeactivation error:nil];
            self->_activeSession = NO;
        }
    });
}
@end
