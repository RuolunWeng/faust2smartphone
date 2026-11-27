#pragma once
#import <UIKit/UIKit.h>
#import <objc/runtime.h>

// Fit actual glyph width and font line height inside a single-line region.
static inline void SHCFitLabel(UILabel *label, CGFloat preferredSize, BOOL italic = NO,
                              CGSize available = CGSizeZero) {
    if (!label) return;
    if (CGSizeEqualToSize(available, CGSizeZero)) available = label.bounds.size;
    if (available.width <= 0 || available.height <= 0) return;
    NSString *text = label.text ?: @"";
    NSArray *signature = @[text, @(available.width), @(available.height),
                           @(preferredSize), @(italic)];
    NSArray *cached = objc_getAssociatedObject(label, "SHCTextFitSignature");
    UIFont *cachedFont = objc_getAssociatedObject(label, "SHCTextFitFont");
    if ([cached isEqual:signature] && [cachedFont isEqual:label.font]) return;
    objc_setAssociatedObject(label, "SHCTextFitSignature", signature, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    CGFloat low = 0.1, high = MAX(low, preferredSize);
    auto fontAt = [=](CGFloat size) {
        return italic ? [UIFont italicSystemFontOfSize:size] : [UIFont boldSystemFontOfSize:size];
    };
    for (int i = 0; i < 14; ++i) {
        CGFloat middle = (low + high) / 2;
        UIFont *font = fontAt(middle);
        CGSize measured = [text sizeWithAttributes:@{NSFontAttributeName:font}];
        if (measured.width <= available.width * 0.96 &&
            font.lineHeight <= available.height * 0.96) low = middle;
        else high = middle;
    }
    UIFont *font = fontAt(low);
    if (fabs(label.font.pointSize - low) > 0.05 ||
        ![label.font.fontName isEqualToString:font.fontName]) label.font = font;
    objc_setAssociatedObject(label, "SHCTextFitFont", label.font, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    if (label.numberOfLines != 1) label.numberOfLines = 1;
    if (!label.adjustsFontSizeToFitWidth) label.adjustsFontSizeToFitWidth = YES;
    if (label.minimumScaleFactor != 0.01) label.minimumScaleFactor = 0.01;
    if (![label.accessibilityLabel isEqualToString:text]) label.accessibilityLabel = text;
}
