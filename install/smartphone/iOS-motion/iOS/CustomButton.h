// CustomButton.h

#import <UIKit/UIKit.h>

NS_ASSUME_NONNULL_BEGIN
@class CustomButton;

@protocol CustomButtonDelegate <NSObject>

- (void)buttonTappedWithPath:(NSString *)path value:(CGFloat)ButtonValue;
- (void)nentryButton:(CustomButton *)button increment:(NSInteger)direction;
- (void)knobButton:(CustomButton *)button normalizedValue:(CGFloat)value;
- (void)enumButton:(CustomButton *)button optionIndex:(NSInteger)index;

- (void)buttonTappedCue;
- (void)buttonTappedNextCue;
- (void)buttonTappedPrevCue;
- (void)buttonTappedInitCue;

- (void)buttonTappedSetRef;

- (void)buttonTappedCounter:(NSString *)path tag:(NSInteger)ButtonTag;

- (void)buttonCounterReset:(NSString *)path tag:(NSInteger)ButtonTag;

@end

@interface CustomButton : UIButton


@property (nonatomic, assign, nullable) id<CustomButtonDelegate> delegate;


@property (nonatomic, strong) NSString *customButtonType;
@property (nonatomic, strong) UIColor *selectedColor;
@property (nonatomic, strong) NSArray *lineInits;
@property (nonatomic, assign) CGFloat lineWidth;

@property (nonatomic, strong) NSString *nameForButton;
@property (nonatomic, strong) NSString *pathForButton;
@property (nonatomic, assign) BOOL usesKnob;
@property (nonatomic, assign) CGFloat knobValue;
@property (nonatomic, assign) CGFloat knobStartValue;
@property (nonatomic, assign) CGFloat knobStartY;
@property (nonatomic, retain) UITouch * _Nullable knobTouch;
@property (nonatomic, copy) NSArray *enumLabels;
@property (nonatomic, copy) NSArray *enumValues;
@property (nonatomic, assign) BOOL usesMenu;
- (void)configureMenuLabels:(NSArray *)labels values:(NSArray *)values;
@property (nonatomic, retain) UIScrollView *radioScroll;
- (void)configureRadioLabels:(NSArray *)labels values:(NSArray *)values;
- (void)displayEnumValue:(CGFloat)value;
- (void)configureKnobWithValue:(CGFloat)value;
- (void)displayNentryValue:(CGFloat)value unit:(NSString *)unit;
@property (nonatomic, copy) NSString *meterStyle;
@property (nonatomic, copy) NSString *meterUnit;
@property (nonatomic, assign) CGFloat meterLevel;
@property (nonatomic, strong) CAShapeLayer *meterIndicator;
@property (nonatomic, retain) UILabel *controlHeading;
@property (nonatomic, retain) UILabel *controlValue;
@property (nonatomic, retain) UILabel *entryMinus;
@property (nonatomic, retain) UILabel *entryPlus;

- (void)configureMeterStyle:(NSString *)style unit:(NSString *)unit;
- (void)updateMeterRawValue:(CGFloat)value minimum:(CGFloat)minimum maximum:(CGFloat)maximum;

- (instancetype)initWithButtonType:(NSString *)buttonType
                                 X:(CGFloat)X
                                 Y:(CGFloat)Y
                             Width:(CGFloat)width
                            Height:(CGFloat)height
                              name:(NSString *)name
                              path:(NSString *)path
                               tag:(NSInteger)tag
                      selectedColor:(UIColor *)selectedColor
                         lineInits:(NSArray *)lineInits;

- (void)initStatus;
- (void)cancelInput;
- (void)displayRemoteGate:(BOOL)pressed;

// New method to update vumeter UI based on external value
- (void)updateBargraphWithValue:(CGFloat)ButtonValue;

// New method to update other UI based on external value
- (void)updateTouchUIWithValue:(NSArray*)ButtonValues;

@end

NS_ASSUME_NONNULL_END
