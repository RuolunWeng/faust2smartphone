#import <UIKit/UIKit.h>

NS_ASSUME_NONNULL_BEGIN
@interface SHCRemoteSurface : UIView
@property (nonatomic, copy, nullable) void (^writeGate)(NSString *address, CGFloat value);
@property (nonatomic, copy, nullable) void (^stepNumber)(NSString *address, NSInteger direction);
@property (nonatomic, copy, nullable) void (^openMenu)(NSString *address, NSArray<NSString *> *labels, NSArray<NSNumber *> *values);
- (BOOL)addMenuWithStyle:(NSString *)style parameterType:(NSString *)type minimum:(double)minimum maximum:(double)maximum
                   label:(NSString *)label address:(NSString *)address layout:(CGRect)layout color:(UIColor *)color
    NS_SWIFT_NAME(addMenu(style:parameterType:minimum:maximum:label:address:layout:color:));
- (void)addControl:(NSString *)type label:(NSString *)label address:(NSString *)address
            layout:(CGRect)layout color:(UIColor *)color NS_SWIFT_NAME(addControl(type:label:address:layout:color:));
- (void)showValue:(CGFloat)value minimum:(CGFloat)minimum maximum:(CGFloat)maximum
        atAddress:(NSString *)address NS_SWIFT_NAME(showValue(_:minimum:maximum:address:));
- (void)showPadGate:(CGFloat)gate x:(CGFloat)x y:(CGFloat)y address:(NSString *)address
    NS_SWIFT_NAME(showPad(gate:x:y:address:));
- (void)showControlsAtAddresses:(NSSet<NSString *> *)addresses NS_SWIFT_NAME(showControls(addresses:));
- (void)clear;
@end
NS_ASSUME_NONNULL_END

NS_ASSUME_NONNULL_BEGIN
@interface SHCLocalInstrument : NSObject
- (void)prepareWithCompletion:(void (^)(NSString * _Nullable, NSString * _Nullable))completion
    NS_SWIFT_NAME(prepare(_:));
- (void)startWithInputs:(NSArray<NSString *> *)inputs completion:(void (^)(NSDictionary<NSString *, NSNumber *> * _Nullable))completion
    NS_SWIFT_NAME(start(inputs:completion:));
- (void)writeValue:(float)value address:(NSString *)address NS_SWIFT_NAME(write(_:address:));
- (void)readMeter:(NSString *)address completion:(void (^)(float))completion
    NS_SWIFT_NAME(readMeter(_:completion:));
- (void)stop;
@end
NS_ASSUME_NONNULL_END
