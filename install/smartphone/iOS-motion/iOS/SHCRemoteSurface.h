#import <UIKit/UIKit.h>

NS_ASSUME_NONNULL_BEGIN
@interface SHCRemoteSurface : UIView
@property (nonatomic, copy, nullable) void (^writeGate)(NSString *address, CGFloat value);
@property (nonatomic, copy, nullable) void (^stepNumber)(NSString *address, NSInteger direction);
- (void)addControl:(NSString *)type label:(NSString *)label address:(NSString *)address
            layout:(CGRect)layout color:(UIColor *)color NS_SWIFT_NAME(addControl(type:label:address:layout:color:));
- (void)showValue:(CGFloat)value minimum:(CGFloat)minimum maximum:(CGFloat)maximum
        atAddress:(NSString *)address NS_SWIFT_NAME(showValue(_:minimum:maximum:address:));
- (void)clear;
@end
NS_ASSUME_NONNULL_END
