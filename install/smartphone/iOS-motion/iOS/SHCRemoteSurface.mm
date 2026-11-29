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
    } else if (!control.userInteractionEnabled) {
        [control updateMeterRawValue:value minimum:minimum maximum:maximum];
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
