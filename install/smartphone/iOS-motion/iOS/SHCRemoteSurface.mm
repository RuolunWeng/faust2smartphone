#import "SHCRemoteSurface.h"
#import "CustomButton.h"
#include "SHCStyleDescriptor.h"

// Older Faust WASM descriptors replace the option's quote delimiters with
// dashes. Accept only the complete, bounded form; keep the normal parser for
// numeric syntax, duplicate checks, float representation and range validation.
static NSString *normalizedWasmMenu(NSString *style) {
    if ([style lengthOfBytesUsingEncoding:NSUTF8StringEncoding] > 65536 ||
        ![style hasPrefix:@"menu{"] || ![style hasSuffix:@"}"]) return style;
    NSString *body = [style substringWithRange:NSMakeRange(5, style.length - 6)];
    NSArray<NSString *> *entries = [body componentsSeparatedByString:@";"];
    if (entries.count > 128) return style;
    NSRegularExpression *choice = [NSRegularExpression
        regularExpressionWithPattern:@"^\\s*-([^;{}\\r\\n]{1,256})-\\s*:\\s*([+0-9.eE-]+)\\s*$"
        options:0 error:NULL];
    NSMutableArray<NSString *> *normalized = [NSMutableArray array];
    for (NSString *entry in entries) {
        NSRange whole = NSMakeRange(0, entry.length);
        NSTextCheckingResult *match = [choice firstMatchInString:entry options:0 range:whole];
        if (!match || !NSEqualRanges(match.range, whole)) return style;
        NSString *label = [entry substringWithRange:[match rangeAtIndex:1]];
        label = [label stringByReplacingOccurrencesOfString:@"\\" withString:@"\\\\"];
        label = [label stringByReplacingOccurrencesOfString:@"'" withString:@"\\'"];
        NSString *value = [entry substringWithRange:[match rangeAtIndex:2]];
        [normalized addObject:[NSString stringWithFormat:@"'%@':%@",label,value]];
    }
    return [NSString stringWithFormat:@"menu{%@}",[normalized componentsJoinedByString:@";"]];
}

@interface SHCRemotePad : CustomButton
@property (nonatomic, weak) UITouch *activeTouch;
@end

@implementation SHCRemotePad
- (void)sendPosition:(UITouch *)touch {
    CGPoint point = [touch locationInView:self];
    CGFloat x = MIN(MAX(point.x / self.bounds.size.width, 0), 1);
    CGFloat y = MIN(MAX(1 - point.y / self.bounds.size.height, 0), 1);
    [self.delegate buttonTappedWithPath:[self.pathForButton stringByAppendingString:@"_X"] value:x];
    [self.delegate buttonTappedWithPath:[self.pathForButton stringByAppendingString:@"_Y"] value:y];
}
- (void)touchesBegan:(NSSet<UITouch *> *)touches withEvent:(UIEvent *)event {
    if (self.activeTouch || CGRectIsEmpty(self.bounds)) return;
    self.activeTouch = touches.anyObject;
    [self sendPosition:self.activeTouch];
    [self.delegate buttonTappedWithPath:self.pathForButton value:1];
}
- (void)touchesMoved:(NSSet<UITouch *> *)touches withEvent:(UIEvent *)event {
    UITouch *touch = self.activeTouch;
    if (touch && [touches containsObject:touch] && !CGRectIsEmpty(self.bounds)) [self sendPosition:touch];
}
- (void)releaseTouches:(NSSet<UITouch *> *)touches {
    UITouch *touch = self.activeTouch;
    if (!touch || ![touches containsObject:touch]) return;
    self.activeTouch = nil;
    [self.delegate buttonTappedWithPath:self.pathForButton value:0];
}
- (void)touchesEnded:(NSSet<UITouch *> *)touches withEvent:(UIEvent *)event { [self releaseTouches:touches]; }
- (void)touchesCancelled:(NSSet<UITouch *> *)touches withEvent:(UIEvent *)event { [self releaseTouches:touches]; }
@end

@interface SHCRemoteSurface () <CustomButtonDelegate>
@property (nonatomic, strong) NSMutableDictionary<NSString *, CustomButton *> *controls;
@property (nonatomic, strong) NSMutableDictionary<NSString *, NSValue *> *layouts;
@property (nonatomic, strong) NSMutableDictionary<NSString *, NSArray<NSNumber *> *> *touchPositions;
@end

@implementation SHCRemoteSurface
- (instancetype)initWithFrame:(CGRect)frame {
    if ((self = [super initWithFrame:frame])) {
        _controls = [NSMutableDictionary dictionary];
        _layouts = [NSMutableDictionary dictionary];
        _touchPositions = [NSMutableDictionary dictionary];
    }
    return self;
}
- (void)addControl:(NSString *)type label:(NSString *)label address:(NSString *)address
            layout:(CGRect)layout color:(UIColor *)color {
    if (self.controls[address]) return;
    BOOL isPad = [type isEqualToString:@"pad"];
    Class style = isPad ? SHCRemotePad.class : CustomButton.class;
    BOOL isKnob = [type isEqualToString:@"knob"];
    CustomButton *control = [[style alloc] initWithButtonType:(isKnob ? @"hslider" : type) X:0 Y:0 Width:160 Height:48
                                                       name:label path:address tag:0 selectedColor:color
                                                  lineInits:isPad ? @[@0, @0] : @[@0]];
    if (!control) return;
    control.delegate = self;
    control.isAccessibilityElement = YES;
    control.accessibilityLabel = label;
    control.accessibilityIdentifier = address;
    if (isKnob) [control configureKnobWithValue:0];
    if ([type isEqualToString:@"hbargraph"] || [type isEqualToString:@"vbargraph"]) {
        control.userInteractionEnabled = NO;
        [control configureMeterStyle:@"default" unit:@""];
    }
    self.controls[address] = control;
    self.layouts[address] = [NSValue valueWithCGRect:layout];
    [self addSubview:control];
    [self setNeedsLayout];
}
- (BOOL)addMenuWithStyle:(NSString *)style parameterType:(NSString *)type minimum:(double)minimum maximum:(double)maximum
                   label:(NSString *)label address:(NSString *)address layout:(CGRect)layout color:(UIColor *)color {
    auto options = SHCParseStyle(style.UTF8String ?: "");
    if (!options.valid) options = SHCParseStyle(normalizedWasmMenu(style).UTF8String ?: "");
    if (options.kind != "menu" || !SHCStyleFits(options, type.UTF8String ?: "") ||
        !SHCStyleOptionsFit(options, minimum, maximum)) return NO;
    NSMutableArray<NSString *> *labels = [NSMutableArray array];
    NSMutableArray<NSNumber *> *values = [NSMutableArray array];
    for (const auto &option : options.options) {
        NSString *title = [NSString stringWithUTF8String:option.label.c_str()];
        if (!title) return NO;
        [labels addObject:title];
        [values addObject:@((float)option.value)];
    }
    [self addControl:type label:label address:address layout:layout color:color];
    CustomButton *control = self.controls[address];
    if (!control) return NO;
    [control configureMenuLabels:labels values:values];
    return YES;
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
            NSArray *position = self.touchPositions[address];
            if (position) [self.controls[address] updateTouchUIWithValue:position];
        }
    }
}
- (void)showValue:(CGFloat)value minimum:(CGFloat)minimum maximum:(CGFloat)maximum atAddress:(NSString *)address {
    CustomButton *control = self.controls[address];
    if (!control) return;
    if (control.usesMenu) {
        [control displayEnumValue:value];
        NSUInteger index = [control.enumValues indexOfObject:@((float)value)];
        control.accessibilityValue = index == NSNotFound ? @"Unmatched" : control.enumLabels[index];
    } else if ([control.customButtonType isEqualToString:@"nentry"]) {
        [control displayNentryValue:value unit:@""];
    } else if ([control.customButtonType isEqualToString:@"button"]) {
        control.alpha = value == 0 ? 1.0 : 0.78;
        control.accessibilityValue = value == 0 ? @"0" : @"1";
    } else if ([control.customButtonType isEqualToString:@"checkbox"]) {
        BOOL on = value != 0;
        NSArray *state = @[@(on)];
        self.touchPositions[address] = state;
        [control updateTouchUIWithValue:state];
        control.accessibilityValue = on ? @"On" : @"Off";
    } else if ([control.customButtonType isEqualToString:@"hslider"] ||
               [control.customButtonType isEqualToString:@"vslider"]) {
        if (!(maximum > minimum)) return;
        CGFloat position = MIN(1, MAX(0, (value - minimum) / (maximum - minimum)));
        NSArray *values = @[@(position)];
        self.touchPositions[address] = values;
        if (control.usesKnob) [control configureKnobWithValue:position];
        else [control updateTouchUIWithValue:values];
        control.accessibilityValue = [NSString stringWithFormat:@"%.4g", (double)value];
    } else if (!control.userInteractionEnabled) {
        [control updateMeterRawValue:value minimum:minimum maximum:maximum];
        control.accessibilityValue = [NSString stringWithFormat:@"%.4g", (double)value];
    }
}
- (void)showPadGate:(CGFloat)gate x:(CGFloat)x y:(CGFloat)y address:(NSString *)address {
    CustomButton *pad = self.controls[address];
    NSArray *values = @[@(gate), @(x), @(y)];
    self.touchPositions[address] = values;
    [pad updateTouchUIWithValue:values];
    pad.accessibilityValue = [NSString stringWithFormat:@"%@ %.2f %.2f", gate != 0 ? @"Held" : @"Released", x, y];
}
- (void)showControlsAtAddresses:(NSSet<NSString *> *)addresses {
    [self.controls enumerateKeysAndObjectsUsingBlock:^(NSString *address, CustomButton *control, BOOL *stop) {
        control.hidden = ![addresses containsObject:address];
    }];
}
- (void)clear {
    for (CustomButton *control in self.controls.allValues) {
        control.delegate = nil;
        [control removeFromSuperview];
    }
    [self.controls removeAllObjects];
    [self.layouts removeAllObjects];
    [self.touchPositions removeAllObjects];
}
- (void)buttonTappedWithPath:(NSString *)path value:(CGFloat)value {
    if (self.writeGate) self.writeGate(path, value);
}
- (void)nentryButton:(CustomButton *)button increment:(NSInteger)direction {
    if (button.usesMenu) {
        if (self.openMenu) self.openMenu(button.pathForButton, button.enumLabels, button.enumValues);
    } else if (self.stepNumber && direction) {
        self.stepNumber(button.pathForButton, direction);
    }
}
- (void)knobButton:(CustomButton *)button normalizedValue:(CGFloat)value {
    if (self.writeGate) self.writeGate(button.pathForButton, value);
}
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
