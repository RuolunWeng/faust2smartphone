// CustomButton.mm

#import <objc/runtime.h>

#import "CustomButton.h"
#include "SHCNumericValue.h"
#include "SHCTextFit.h"


@implementation CustomButton {
    id<CustomButtonDelegate> __unsafe_unretained _delegate;
    UITouch *_legacyTouch;
}

- (void)setDelegate:(id<CustomButtonDelegate>)delegate {
    _delegate = delegate;
}

- (id<CustomButtonDelegate>)delegate {
    return _delegate;
}

- (void)dealloc {
    _delegate = nil;
    [_lineInits release];
    [_customButtonType release];
    [_selectedColor release];
    [_nameForButton release];
    [_pathForButton release];
    [_meterStyle release];
    [_meterUnit release];
    [_meterIndicator release];
    [_knobTouch release];
    [_legacyTouch release];
    [_enumLabels release];
    [_enumValues release];
    [_radioScroll release];
    [_controlHeading release];
    [_controlValue release];
    [_entryMinus release];
    [_entryPlus release];
    [super dealloc];
}

- (instancetype)initWithButtonType:(NSString *)buttonType
                                 X:(CGFloat)x
                                 Y:(CGFloat)y
                             Width:(CGFloat)width
                            Height:(CGFloat)height
                              name:(NSString *)name
                              path:(NSString *)path
                               tag:(NSInteger)tag
                     selectedColor:(UIColor *)selectedColor
                         lineInits:(NSArray *)lineInits
{
    self = [super initWithFrame:CGRectMake(x, y, width, height)];
    if (self) {
        self.userInteractionEnabled = YES;
        self.multipleTouchEnabled = YES; // Required for multi-touch SHC UI controls
        
        self.customButtonType = buttonType;
        self.selectedColor = selectedColor;
        self.lineInits = lineInits;    // TODO: button INIT
        self.lineWidth = 2;
        self.nameForButton = name;
        self.pathForButton = path;
        self.accessibilityIdentifier = path;
        self.tag = tag; // 设置按钮的标签
        
            if ([buttonType isEqualToString:@"checkbox"]) {
            [self setupToggleButton];
        } else if ([buttonType isEqualToString:@"button"]) {
            [self setupButton];
        } else if ([buttonType isEqualToString:@"trigCue"]) {
            [self setupTrigCueButton];
        } else if ([buttonType isEqualToString:@"nextCue"]) {
            [self setupNextCueButton];
        } else if ([buttonType isEqualToString:@"prevCue"]) {
            [self setupPrevCueButton];
        } else if ([buttonType isEqualToString:@"initCue"]) {
            [self setupInitCueButton];
        } else if ([buttonType isEqualToString:@"setRef"]) {
            [self setupSetRefButton];
        } else if ([buttonType isEqualToString:@"nentry"]) {
            [self setupButton];
        } else if ([buttonType isEqualToString:@"hslider"]) {
            [self setupTouchScreenXButton];
        } else if ([buttonType isEqualToString:@"vslider"]) {
            [self setupTouchScreenYButton];
        } else if ([buttonType isEqualToString:@"pad"]) {
            [self setupPadButton];
        } else if ([buttonType isEqualToString:@"trigCounter"]) {
            [self setupTrigCounterButton];
        } else if ([buttonType isEqualToString:@"hbargraph"]) {
            [self setupVumeterXButton];
            //[self setupTouchScreenXButton];
        } else if ([buttonType isEqualToString:@"vbargraph"]) {
            //[self setupTouchScreenYButton];
            [self setupVumeterYButton];
        }
        
        // BUILD-40: iOS 18 fix - Set dynamic font size based on button dimensions
        // Calculate font size as 30% of the smaller dimension (width or height)
        // Use adjustsFontSizeToFitWidth to automatically scale down if text is too long
        CGFloat fontSize = MIN(width * 0.3, height * 0.3);
        UIFont *font = [UIFont fontWithName:@"HelveticaNeue-Bold" size:fontSize];

        // BUILD-40: iOS 18 workaround - Delay font setting to avoid CoreText crash
        // Setting titleLabel.font immediately after init can trigger CoreText crash in iOS 18
        // Delay by 0.1 seconds to let UIButton fully initialize first
        dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (int64_t)(0.1 * NSEC_PER_SEC)), dispatch_get_main_queue(), ^{
            @try {
                self.titleLabel.font = font;
                self.titleLabel.adjustsFontSizeToFitWidth = YES;
                self.titleLabel.minimumScaleFactor = 0.3; // Allow shrinking to 30% of original size
                self.titleLabel.lineBreakMode = NSLineBreakByClipping; // Don't break lines, just shrink
            } @catch (NSException *exception) {
                NSLog(@"⚠️ Failed to set CustomButton font (iOS 18 bug): %@", exception);
                // Font will remain at system default if this fails
            }
        });
        
        [self setTitleColor:[UIColor blackColor] forState:UIControlStateNormal];
        
        self.layer.borderWidth = 2.0; // Set the border width as needed
        self.layer.borderColor = [UIColor blackColor].CGColor; // Set the border color as needed
        
        self.layer.cornerRadius = 5.0; // 圆角
        // Make sure to enable masksToBounds to apply the corner radius
        self.layer.masksToBounds = YES;
        
        // BUILD-40: Skip font and adjustsFontSizeToFitWidth to avoid titleLabel access
        //        [self setNeedsDisplay];
        //        [self setNeedsDisplay];
        
        
    }
    return self;
}

- (void)setFrame:(CGRect)frame {
    CGSize oldSize = self.bounds.size;
    [super setFrame:frame];
    CGSize size = self.bounds.size;
    if (CGSizeEqualToSize(oldSize, size) || size.width <= 0 || size.height <= 0) return;

    CAGradientLayer *gradientX = objc_getAssociatedObject(self, "gradientLayerX");
    CAGradientLayer *gradientY = objc_getAssociatedObject(self, "gradientLayerY");
    [CATransaction begin];
    [CATransaction setDisableActions:YES];
    gradientX.frame = self.bounds;
    gradientY.frame = self.bounds;
    [CATransaction commit];

    if (oldSize.width <= 0 || oldSize.height <= 0) return;
    self.titleLabel.font = [UIFont fontWithName:@"HelveticaNeue-Bold" size:MIN(size.width, size.height) * 0.3];
    UIView *vertical = objc_getAssociatedObject(self, "verticalLine");
    UIView *horizontal = objc_getAssociatedObject(self, "horizontalLine");
    BOOL pad = [self.customButtonType isEqual:@"pad"];
    if (vertical) {
        CGRect line = vertical.frame;
        CGFloat scale = size.width / oldSize.width;
        vertical.frame = CGRectMake(line.origin.x * scale, 0, pad ? line.size.width : line.size.width * scale, size.height);
    }
    if (horizontal) {
        CGRect line = horizontal.frame;
        CGFloat scale = size.height / oldSize.height;
        horizontal.frame = CGRectMake(0, line.origin.y * scale, size.width, pad ? line.size.height : line.size.height * scale);
    }
}

- (void)initStatus {
    
    if ([self.customButtonType isEqualToString:@"trigCounter"]) {
        [self.delegate buttonCounterReset:self.pathForButton tag:self.tag];
    } else if ([self.customButtonType isEqualToString:@"hslider"]) {
        
        UIView *verticalLine = objc_getAssociatedObject(self, "verticalLine");
        
        CGFloat lineInitX = mapValue([self.lineInits[0] floatValue], 0, 1, 0, self.frame.size.width);
        
        verticalLine.frame = CGRectMake(0, 0, lineInitX, self.frame.size.height);
        
        
    } else if ([self.customButtonType isEqualToString:@"vslider"]) {
        
        UIView *horizontalLine = objc_getAssociatedObject(self, "horizontalLine");
        
        CGFloat lineInitY = mapValue([self.lineInits[0] floatValue], 0, 1, 0, self.frame.size.height);
        
        horizontalLine.frame = CGRectMake(0, self.frame.size.height-lineInitY, self.frame.size.width, lineInitY);
        
        
    } else if ([self.customButtonType isEqualToString:@"pad"]) {
        
        UIView *horizontalLine = objc_getAssociatedObject(self, "horizontalLine");
        UIView *verticalLine = objc_getAssociatedObject(self, "verticalLine");
        
        CGFloat lineInitX = mapValue([self.lineInits[0] floatValue], 0, 1, 0, self.frame.size.width);
        CGFloat lineInitY = mapValue([self.lineInits[1] floatValue], 0, 1, 0, self.frame.size.height);
        
        horizontalLine.frame = CGRectMake(0, self.frame.size.height- lineInitY, self.frame.size.width, self.lineWidth);
        
        
        verticalLine.frame = CGRectMake(lineInitX, 0, self.lineWidth, self.frame.size.height);
        
    } else if ([self.customButtonType isEqualToString:@"hbargraph"]) {
        
        UIView *verticalLine = objc_getAssociatedObject(self, "verticalLine");
        
        CGFloat lineInitX = mapValue([self.lineInits[0] floatValue], 0, 1, 0, self.frame.size.width);
        
        verticalLine.frame = CGRectMake(0, 0, lineInitX, self.frame.size.height);
        
        
    } else if ([self.customButtonType isEqualToString:@"vbargraph"]) {
        
        UIView *horizontalLine = objc_getAssociatedObject(self, "horizontalLine");
        
        CGFloat lineInitY = mapValue([self.lineInits[0] floatValue], 0, 1, 0, self.frame.size.height);
        
        horizontalLine.frame = CGRectMake(0, self.frame.size.height-lineInitY, self.frame.size.width, lineInitY);
        
        
    }
    
    [self.titleLabel sizeToFit];
    [self setNeedsDisplay];
    
}

- (void)setupToggleButton {
    [self setTitle:self.nameForButton forState:UIControlStateNormal];
    [self setBackgroundImage:[self imageWithColor:self.selectedColor] forState:UIControlStateSelected];
    CGFloat red, green, blue, alpha;
    [self.selectedColor getRed:&red green:&green blue:&blue alpha:&alpha];
    [self setBackgroundImage:[self imageWithColor:[UIColor colorWithRed:0.5 green:0.5  blue:0.5  alpha:alpha]] forState:UIControlStateNormal];
    // init
    self.selected = [self.lineInits[0] intValue];
}

- (void)setupButton {
    [self setTitle:self.nameForButton forState:UIControlStateNormal];
    [self setBackgroundColor:self.selectedColor];
}

- (void)setupTrigCueButton {
    [self setTitle:self.nameForButton forState:UIControlStateNormal];
    [self setBackgroundColor:self.selectedColor];
}

- (void)setupNextCueButton {
    [self setTitle:self.nameForButton forState:UIControlStateNormal];
    [self setBackgroundColor:self.selectedColor];
}

- (void)setupPrevCueButton {
    [self setTitle:self.nameForButton forState:UIControlStateNormal];
    [self setBackgroundColor:self.selectedColor];
}

- (void)setupInitCueButton {
    [self setTitle:self.nameForButton forState:UIControlStateNormal];
    [self setBackgroundColor:self.selectedColor];
}

- (void)setupSetRefButton {
    [self setTitle:self.nameForButton forState:UIControlStateNormal];
    [self setBackgroundColor:self.selectedColor];
}

- (void)setupTrigCounterButton {
    [self setTitle:self.nameForButton forState:UIControlStateNormal];
    [self setBackgroundColor:self.selectedColor];
    
}

- (void)setupVumeterXButton {
    // Set the button title if needed
    [self setTitle:self.nameForButton forState:UIControlStateNormal];
    
    CGFloat red, green, blue, alpha;
    [self.selectedColor getRed:&red green:&green blue:&blue alpha:&alpha];
    
    // Initialize a gradient layer if it doesn’t exist
    CAGradientLayer *gradientLayer = objc_getAssociatedObject(self, "gradientLayerX");
    if (!gradientLayer) {
        gradientLayer = [CAGradientLayer layer];
        gradientLayer.frame = self.bounds;
        
        // Define colors for the gradient
        UIColor *startColor = [UIColor colorWithWhite:0.25 alpha:0];
        
        // Adjust end color based on the value (scale between 0 to 1)
        UIColor *endColor = [self.selectedColor colorWithAlphaComponent:[self.lineInits[0] floatValue] * alpha + 0.1];
        // Apply colors to gradient layer
        gradientLayer.colors = @[(__bridge id)startColor.CGColor, (__bridge id)endColor.CGColor];
        
        // Set the direction of the gradient (left to right)
        gradientLayer.startPoint = CGPointMake(1.0, 0.0); // Left to right
        gradientLayer.endPoint = CGPointMake(0.0, 0.0);
        
        // Calculate the initial position of the vertical line based on lineInits
        gradientLayer.locations = @[self.lineInits[0], @(1.0)];
        
        // Add the gradient layer to the button
        [self.layer insertSublayer:gradientLayer atIndex:0];
        
        // Store the gradient layer for future updates
        objc_setAssociatedObject(self, "gradientLayerX", gradientLayer, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    }
    
    [self setBackgroundImage:[self imageWithColor:[UIColor colorWithWhite:0.25 alpha:1]] forState:UIControlStateNormal];
}

- (void)setupVumeterYButton {
    // Set the button title if needed
    [self setTitle:self.nameForButton forState:UIControlStateNormal];
    
    CGFloat red, green, blue, alpha;
    [self.selectedColor getRed:&red green:&green blue:&blue alpha:&alpha];
    
    // Initialize a gradient layer if it doesn’t exist
    CAGradientLayer *gradientLayer = objc_getAssociatedObject(self, "gradientLayerY");
    if (!gradientLayer) {
        gradientLayer = [CAGradientLayer layer];
        gradientLayer.frame = self.bounds;
        
        // Define colors for the gradient
        UIColor *startColor = [UIColor colorWithWhite:0.25 alpha:0];
        
        // Adjust end color based on the value (scale between 0 to 1)
        UIColor *endColor = [self.selectedColor colorWithAlphaComponent:[self.lineInits[0] floatValue] * alpha + 0.1];
        // Apply colors to gradient layer
        gradientLayer.colors = @[(__bridge id)startColor.CGColor, (__bridge id)endColor.CGColor];
        
        // Set the direction of the gradient (bottom to top)
        gradientLayer.startPoint = CGPointMake(0.0, 0.0); // Bottom
        gradientLayer.endPoint = CGPointMake(0.0, 1.0);   // Top
        
        // Initial line position based on the normalized Y coordinate (0 to 1 scale)
        gradientLayer.locations = @[self.lineInits[0], @(1.0)];
        
        // Add the gradient layer to the button
        [self.layer insertSublayer:gradientLayer atIndex:0];
        
        // Store the gradient layer for future updates
        objc_setAssociatedObject(self, "gradientLayerY", gradientLayer, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    }
    
    [self setBackgroundImage:[self imageWithColor:[UIColor colorWithWhite:0.25 alpha:1]] forState:UIControlStateNormal];
    
}

- (void)setupTouchScreenXButton {
    // Implement setup for touchScreenXButton
    [self setTitle:self.nameForButton forState:UIControlStateNormal];
    
    UIView *verticalLine = objc_getAssociatedObject(self, "verticalLine");
    
    CGFloat lineInitX = mapValue([self.lineInits[0] floatValue], 0, 1, 0, self.frame.size.width);
    
    if (!verticalLine) {
        verticalLine = [[UIView alloc] initWithFrame:CGRectMake(0, 0, lineInitX, self.frame.size.height)];
        verticalLine.backgroundColor = self.selectedColor;
        [self addSubview:verticalLine];
        objc_setAssociatedObject(self, "verticalLine", verticalLine, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    }
    
    CGFloat red, green, blue, alpha;
    [self.selectedColor getRed:&red green:&green blue:&blue alpha:&alpha];
    [self setBackgroundImage:[self imageWithColor:[UIColor colorWithRed:0.25 green:0.25  blue:0.25  alpha:alpha]] forState:UIControlStateNormal];
    
}

- (void)setupTouchScreenYButton {
    // Implement setup for touchScreenYButton
    [self setTitle:self.nameForButton forState:UIControlStateNormal];
    UIView *horizontalLine = objc_getAssociatedObject(self, "horizontalLine");
    
    CGFloat lineInitY = mapValue([self.lineInits[0] floatValue], 0, 1, 0, self.frame.size.height);
    
    if (!horizontalLine) {
        horizontalLine = [[UIView alloc] initWithFrame:CGRectMake(0, self.frame.size.height-lineInitY, self.frame.size.width, lineInitY)];
        horizontalLine.backgroundColor = self.selectedColor;
        [self addSubview:horizontalLine];
        objc_setAssociatedObject(self, "horizontalLine", horizontalLine, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    }
    
    CGFloat red, green, blue, alpha;
    [self.selectedColor getRed:&red green:&green blue:&blue alpha:&alpha];
    [self setBackgroundImage:[self imageWithColor:[UIColor colorWithRed:0.25 green:0.25  blue:0.25  alpha:alpha]] forState:UIControlStateNormal];
    
}

- (void)setupPadButton {
    // Implement setup for padButton
    [self setTitle:self.nameForButton forState:UIControlStateNormal];
    
    UIView *horizontalLine = objc_getAssociatedObject(self, "horizontalLine");
    UIView *verticalLine = objc_getAssociatedObject(self, "verticalLine");
    
    CGFloat lineInitX = mapValue([self.lineInits[0] floatValue], 0, 1, 0, self.frame.size.width);
    CGFloat lineInitY = mapValue([self.lineInits[1] floatValue], 0, 1, 0, self.frame.size.height);
    
    if (!horizontalLine) {
        //        horizontalLine = [[UIView alloc] initWithFrame:CGRectMake(0, self.frame.size.height-self.lineWidth*2, self.frame.size.width, self.lineWidth)];
        horizontalLine = [[UIView alloc] initWithFrame:CGRectMake(0, self.frame.size.height- lineInitY, self.frame.size.width, self.lineWidth)];
        horizontalLine.backgroundColor = [UIColor blackColor];
        [self addSubview:horizontalLine];
        objc_setAssociatedObject(self, "horizontalLine", horizontalLine, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    }
    if (!verticalLine) {
        //        verticalLine = [[UIView alloc] initWithFrame:CGRectMake(self.lineWidth, 0, self.lineWidth, self.frame.size.height)];
        verticalLine = [[UIView alloc] initWithFrame:CGRectMake(lineInitX, 0, self.lineWidth, self.frame.size.height)];
        verticalLine.backgroundColor = [UIColor blackColor];
        [self addSubview:verticalLine];
        objc_setAssociatedObject(self, "verticalLine", verticalLine, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    }
    
    CGFloat red, green, blue, alpha;
    [self.selectedColor getRed:&red green:&green blue:&blue alpha:&alpha];
    
    [self setBackgroundImage:[self imageWithColor:[UIColor colorWithRed:red green:green blue:blue alpha:alpha*0.5]] forState:UIControlStateSelected];
    
    [self setBackgroundImage:[self imageWithColor:self.selectedColor] forState:UIControlStateNormal];
    
}



- (UIImage *)imageWithColor:(UIColor *)color {
    CGRect rect = CGRectMake(0.0f, 0.0f, 1.0f, 1.0f);
    UIGraphicsBeginImageContext(rect.size);
    CGContextRef context = UIGraphicsGetCurrentContext();
    CGContextSetFillColorWithColor(context, [color CGColor]);
    CGContextFillRect(context, rect);
    UIImage *image = UIGraphicsGetImageFromCurrentImageContext();
    UIGraphicsEndImageContext();
    return image;
}


// Another way to gerer multi touch
- (void)touchesBegan:(NSSet<UITouch *> *)touches withEvent:(UIEvent *)event {
    if (self.radioScroll || [self.customButtonType hasSuffix:@"bargraph"]) return;
    if (self.usesMenu) {
        [self.delegate nentryButton:self increment:0];
        return;
    }
    if (self.usesKnob) {
        if (!self.knobTouch) {
            self.knobTouch = [touches anyObject];
            self.knobStartY = [self.knobTouch locationInView:self].y;
            self.knobStartValue = self.knobValue;
        }
        return;
    }
    if ([self.customButtonType isEqualToString:@"nentry"]) {
        if (touches.count == 1) {
            CGFloat x = [[touches anyObject] locationInView:self].x;
            NSInteger direction = x < self.bounds.size.width * 0.25 ? -1 :
                                  x > self.bounds.size.width * 0.75 ? 1 : 0;
            [self.delegate nentryButton:self increment:direction];
        }
        return;
    }
    if (_legacyTouch) return;
    _legacyTouch = [[touches anyObject] retain];
    touches = [NSSet setWithObject:_legacyTouch];
    //[super touchesBegan:touches withEvent:event];
    
    for (UITouch *touch in touches) {
        CGPoint touchPoint = [touch locationInView:self];
        
        if ([self.customButtonType isEqual:@"button"]) {
            // Handle touch event for the button
            // 处理普通按钮点击事件
            
            //NSLog(@"Button tapped Down with name: %@, path: %@", self.nameForButton, self.pathForButton);
            [self.delegate buttonTappedWithPath:self.pathForButton value:1];
            
            self.layer.borderColor= self.selectedColor.CGColor;
            
            // Get the current background color
            UIColor *currentColor = self.backgroundColor;
            
            // Extract the RGBA components from the current color
            CGFloat red, green, blue, alpha;
            [currentColor getRed:&red green:&green blue:&blue alpha:&alpha];
            
            // Create a new color with adjusted alpha value
            UIColor *newColor = [UIColor colorWithRed:red green:green blue:blue alpha:alpha / 2.0];
            
            // Assign the new color to the background color property
            self.backgroundColor = newColor;
            
            //self.alpha -= 0.5;
        } else if ([self.customButtonType isEqual:@"trigCue"]) {
            // Handle touch event for the button
            // 处理trigCue按钮点击事件
            
            //NSLog(@"Button tapped Down for Cue Action with name: %@, path: %@", self.nameForButton, self.pathForButton);
            
            //            self.alpha -= 0.3;
            
            self.layer.borderColor= self.selectedColor.CGColor;
            
            // Get the current background color
            UIColor *currentColor = self.backgroundColor;
            
            // Extract the RGBA components from the current color
            CGFloat red, green, blue, alpha;
            [currentColor getRed:&red green:&green blue:&blue alpha:&alpha];
            
            // Create a new color with adjusted alpha value
            UIColor *newColor = [UIColor colorWithRed:red green:green blue:blue alpha:alpha / 2.0];
            
            // Assign the new color to the background color property
            self.backgroundColor = newColor;
            

            
        } else if ([self.customButtonType isEqual:@"nextCue"]) {
            // Handle touch event for the button
            // 处理trigCue按钮点击事件
            
            //NSLog(@"Button tapped Down for nextCue Action with name: %@, path: %@", self.nameForButton, self.pathForButton);
            
            //            self.alpha -= 0.3;
            self.layer.borderColor= self.selectedColor.CGColor;
            
            // Get the current background color
            UIColor *currentColor = self.backgroundColor;
            
            // Extract the RGBA components from the current color
            CGFloat red, green, blue, alpha;
            [currentColor getRed:&red green:&green blue:&blue alpha:&alpha];
            
            // Create a new color with adjusted alpha value
            UIColor *newColor = [UIColor colorWithRed:red green:green blue:blue alpha:alpha / 2.0];
            
            // Assign the new color to the background color property
            self.backgroundColor = newColor;
            

            
        } else if ([self.customButtonType isEqual:@"prevCue"]) {
            // Handle touch event for the button
            // 处理prevCue按钮点击事件
            
            //NSLog(@"Button tapped Down for prevCue Action with name: %@, path: %@", self.nameForButton, self.pathForButton);
            
            //            self.alpha -= 0.3;
            self.layer.borderColor= self.selectedColor.CGColor;
            
            // Get the current background color
            UIColor *currentColor = self.backgroundColor;
            
            // Extract the RGBA components from the current color
            CGFloat red, green, blue, alpha;
            [currentColor getRed:&red green:&green blue:&blue alpha:&alpha];
            
            // Create a new color with adjusted alpha value
            UIColor *newColor = [UIColor colorWithRed:red green:green blue:blue alpha:alpha / 2.0];
            
            // Assign the new color to the background color property
            self.backgroundColor = newColor;
            

            
        } else if ([self.customButtonType isEqual:@"initCue"]) {
            // Handle touch event for the button
            // 处理initCue按钮点击事件
            
            //NSLog(@"Button tapped Down for initCue Action with name: %@, path: %@", self.nameForButton, self.pathForButton);
            
            //            self.alpha -= 0.3;
            self.layer.borderColor= self.selectedColor.CGColor;
            
            // Get the current background color
            UIColor *currentColor = self.backgroundColor;
            
            // Extract the RGBA components from the current color
            CGFloat red, green, blue, alpha;
            [currentColor getRed:&red green:&green blue:&blue alpha:&alpha];
            
            // Create a new color with adjusted alpha value
            UIColor *newColor = [UIColor colorWithRed:red green:green blue:blue alpha:alpha / 2.0];
            
            // Assign the new color to the background color property
            self.backgroundColor = newColor;
            

            
        } else if ([self.customButtonType isEqual:@"setRef"]) {
            // Handle touch event for the button
            // 处理setRef按钮点击事件
            
            //NSLog(@"Button tapped Down for setRef Action with name: %@, path: %@", self.nameForButton, self.pathForButton);
            
            //            self.alpha -= 0.3;
            self.layer.borderColor= self.selectedColor.CGColor;
            
            // Get the current background color
            UIColor *currentColor = self.backgroundColor;
            
            // Extract the RGBA components from the current color
            CGFloat red, green, blue, alpha;
            [currentColor getRed:&red green:&green blue:&blue alpha:&alpha];
            
            // Create a new color with adjusted alpha value
            UIColor *newColor = [UIColor colorWithRed:red green:green blue:blue alpha:alpha / 2.0];
            
            // Assign the new color to the background color property
            self.backgroundColor = newColor;
            

            
        } else if ([self.customButtonType isEqual:@"trigCounter"]) {
            // Handle touch event for the button
            // 处理trigCounter按钮点击事件
            
            //NSLog(@"Button tapped Down for Counter Action with name: %@, path: %@", self.nameForButton, self.pathForButton);
            
            //            self.alpha -= 0.3;
            self.layer.borderColor= self.selectedColor.CGColor;
            
            // Get the current background color
            UIColor *currentColor = self.backgroundColor;
            
            // Extract the RGBA components from the current color
            CGFloat red, green, blue, alpha;
            [currentColor getRed:&red green:&green blue:&blue alpha:&alpha];
            
            // Create a new color with adjusted alpha value
            UIColor *newColor = [UIColor colorWithRed:red green:green blue:blue alpha:alpha / 2.0];
            
            // Assign the new color to the background color property
            self.backgroundColor = newColor;
            

            
        } else if ([self.customButtonType isEqual:@"hslider"]) {
            
            UIView *verticalLine = objc_getAssociatedObject(self, "verticalLine");
            
            // 计算normalised坐标
            CGFloat normalisedX = [self clampValue:touchPoint.x / self.frame.size.width min:0 max:1];
            
            // 输出触摸点位的x/y坐标
            //NSLog(@"%@: touchScreenX Down: X = %f,(Normalised: X = %f)", self.nameForButton, touchPoint.x, normalisedX);
            
            verticalLine.frame = CGRectMake(0, 0, touchPoint.x, self.bounds.size.height);
            //        self.verticalLines[button].frame = CGRectMake(touchPoint.x, 0, 4, button.bounds.size.height);
            
            [self.delegate buttonTappedWithPath:self.pathForButton value:normalisedX];
            
        } else if ([self.customButtonType isEqual:@"vslider"]) {
            
            UIView *horizontalLine = objc_getAssociatedObject(self, "horizontalLine");
            
            // 计算normalised坐标
            CGFloat normalisedY = [self clampValue:1.0f - touchPoint.y / self.frame.size.height min:0 max:1];
            
            // 输出触摸点位的x/y坐标
            //NSLog(@"%@: touchScreenY Down: Y = %f,(Normalised: Y = %f)", self.nameForButton, touchPoint.y, normalisedY);
            
            
            // Update the positions of the lines
            horizontalLine.frame = CGRectMake(0,
                                              touchPoint.y, self.bounds.size.width, self.bounds.size.height-touchPoint.y);
            
            [self.delegate buttonTappedWithPath:self.pathForButton value:normalisedY];
            
        } else if ([self.customButtonType isEqual:@"pad"]) {
            // Get or create the horizontal and vertical lines associated with this button
            UIView *horizontalLine = objc_getAssociatedObject(self, "horizontalLine");
            UIView *verticalLine = objc_getAssociatedObject(self, "verticalLine");
            
            self.selected = YES;
            [self.delegate buttonTappedWithPath:self.pathForButton value:1];
            
            NSString *padXPath = [NSString stringWithFormat:@"%@_X",self.pathForButton];
            NSString *padYPath = [NSString stringWithFormat:@"%@_Y",self.pathForButton];
            
            // 计算normalised坐标
            CGFloat normalisedX = [self clampValue:touchPoint.x / self.frame.size.width min:0 max:1];
            CGFloat normalisedY = [self clampValue:1.0f - touchPoint.y / self.frame.size.height min:0 max:1];
            
            // 输出触摸点位的x/y坐标
            //NSLog(@"%@: Pad TochDown Inside: X = %f,(Normalised: X = %f)", self.nameForButton, touchPoint.x, normalisedX);
            //NSLog(@"%@: Pad TochDown Inside: Y = %f,(Normalised: Y = %f)", self.nameForButton, touchPoint.y, normalisedY);
            
            // Update the positions of the lines
            horizontalLine.frame = CGRectMake(0, touchPoint.y, self.bounds.size.width, self.lineWidth);
            verticalLine.frame = CGRectMake(touchPoint.x, 0, self.lineWidth, self.bounds.size.height);
            
            horizontalLine.backgroundColor = self.selectedColor;
            verticalLine.backgroundColor = self.selectedColor;
            
            [self.delegate buttonTappedWithPath:padXPath value:normalisedX];
            [self.delegate buttonTappedWithPath:padYPath value:normalisedY];
        }
        
    }
    
    //[self setNeedsDisplay];
}

- (void) touchesMoved:(NSSet *)touches
            withEvent:(UIEvent *)event {
    // Styled selectors must never fall through to the underlying slider.
    if (self.usesMenu || self.radioScroll) return;
    if (self.usesKnob) {
        if (self.knobTouch && [touches containsObject:self.knobTouch]) {
            CGFloat y = [self.knobTouch locationInView:self].y;
            CGFloat value = SHCKnobDrag(self.knobStartValue, self.knobStartY - y,
                                       self.bounds.size.height, [event touchesForView:self].count > 1);
            self.knobStartValue = value;
            self.knobStartY = y;
            [self.delegate knobButton:self normalizedValue:MIN(MAX(value, 0), 1)];
        }
        return;
    }
    
    if (!_legacyTouch || ![touches containsObject:_legacyTouch]) return;
    touches = [NSSet setWithObject:_legacyTouch];
    for (UITouch *touch in touches) {
        CGPoint touchPoint = [touch locationInView:self];
        
        // Determine if touch point is still inside button's bounds
        if (CGRectContainsPoint(self.bounds, touchPoint)) {
            
            if ([self.customButtonType isEqual:@"hslider"]) {
                
                UIView *verticalLine = objc_getAssociatedObject(self, "verticalLine");
                
                // 计算normalised坐标
                CGFloat normalisedX = [self clampValue:touchPoint.x / self.frame.size.width min:0 max:1];
                
                // 输出触摸点位的x/y坐标
                //NSLog(@"%@: touchScreenX Moved: X = %f,(Normalised: X = %f)", self.nameForButton, touchPoint.x, normalisedX);
                
                verticalLine.frame = CGRectMake(0, 0, touchPoint.x, self.bounds.size.height);
                //        self.verticalLines[button].frame = CGRectMake(touchPoint.x, 0, 4, button.bounds.size.height);
                
                [self.delegate buttonTappedWithPath:self.pathForButton value:normalisedX];
                
            } else if ([self.customButtonType isEqual:@"vslider"]) {
                
                UIView *horizontalLine = objc_getAssociatedObject(self, "horizontalLine");
                
                // 计算normalised坐标
                CGFloat normalisedY = [self clampValue:1.0f - touchPoint.y / self.frame.size.height min:0 max:1];
                
                // 输出触摸点位的x/y坐标
                //NSLog(@"%@: touchScreenY Moved: Y = %f,(Normalised: Y = %f)", self.nameForButton, touchPoint.y, normalisedY);
                
                
                // Update the positions of the lines
                horizontalLine.frame = CGRectMake(0,
                                                  touchPoint.y, self.bounds.size.width, self.bounds.size.height-touchPoint.y);
                
                [self.delegate buttonTappedWithPath:self.pathForButton value:normalisedY];
                
            } else if ([self.customButtonType isEqual:@"pad"]) {
                // Get or create the horizontal and vertical lines associated with this button
                UIView *horizontalLine = objc_getAssociatedObject(self, "horizontalLine");
                UIView *verticalLine = objc_getAssociatedObject(self, "verticalLine");
                
                NSString *padXPath = [NSString stringWithFormat:@"%@_X",self.pathForButton];
                NSString *padYPath = [NSString stringWithFormat:@"%@_Y",self.pathForButton];
                
                // 计算normalised坐标
                CGFloat normalisedX = [self clampValue:touchPoint.x / self.frame.size.width min:0 max:1];
                CGFloat normalisedY = [self clampValue:1.0f - touchPoint.y / self.frame.size.height min:0 max:1];
                
                // 输出触摸点位的x/y坐标
                //NSLog(@"%@: Pad TochUp Inside: X = %f,(Normalised: X = %f)", self.nameForButton, touchPoint.x, normalisedX);
                //NSLog(@"%@: Pad TochUp Inside: Y = %f,(Normalised: Y = %f)", self.nameForButton, touchPoint.y, normalisedY);
                
                // Update the positions of the lines
                horizontalLine.frame = CGRectMake(0, touchPoint.y, self.bounds.size.width, self.lineWidth);
                verticalLine.frame = CGRectMake(touchPoint.x, 0, self.lineWidth, self.bounds.size.height);
                horizontalLine.backgroundColor = self.selectedColor;
                verticalLine.backgroundColor = self.selectedColor;
                
                [self.delegate buttonTappedWithPath:padXPath value:normalisedX];
                [self.delegate buttonTappedWithPath:padYPath value:normalisedY];
            }
            
            
            
        }
    }
    
    //[self setNeedsDisplay];
    
}

- (void)touchesEnded:(NSSet<UITouch *> *)touches withEvent:(UIEvent *)event {
    if (self.usesMenu || self.radioScroll) return;
    if (self.usesKnob) {
        if (self.knobTouch && [touches containsObject:self.knobTouch]) {
            BOOL edit = self.knobTouch.tapCount == 2;
            self.knobTouch = nil;
            if (edit) [self.delegate nentryButton:self increment:0];
        }
        return;
    }
    if (!_legacyTouch || ![touches containsObject:_legacyTouch]) return;
    UITouch *touch = [[_legacyTouch retain] autorelease];
    if (!CGRectContainsPoint(self.bounds, [touch locationInView:self])) {
        [self cancelInput];
        return;
    }
    [_legacyTouch release];
    _legacyTouch = nil;
    touches = [NSSet setWithObject:touch];
    //[super touchesEnded:touches withEvent:event];
    
    for (UITouch *touch in touches) {
        CGPoint touchPoint = [touch locationInView:self];
        
        // Determine if touch point is still inside button's bounds
        if (CGRectContainsPoint(self.bounds, touchPoint)) {
            if ([self.customButtonType isEqual:@"button"]) {
                // Handle touch event for the button
                // 处理普通按钮点击事件
                
                //NSLog(@"Button tapped Up with name: %@, path: %@", self.nameForButton, self.pathForButton);
                [self.delegate buttonTappedWithPath:self.pathForButton value:0];
                
                self.layer.borderColor = [UIColor blackColor].CGColor;
                // Get the current background color
                UIColor *currentColor = self.backgroundColor;
                
                // Extract the RGBA components from the current color
                CGFloat red, green, blue, alpha;
                [currentColor getRed:&red green:&green blue:&blue alpha:&alpha];
                
                // Create a new color with adjusted alpha value
                UIColor *newColor = [UIColor colorWithRed:red green:green blue:blue alpha:alpha* 2.0];
                
                // Assign the new color to the background color property
                self.backgroundColor = newColor;
                
                //self.alpha += 0.5;
            } else if ([self.customButtonType isEqual:@"checkbox"]) {
                // Handle touch event for the button
                // 处理TOGGLE按钮点击事件
                
                self.selected = !self.selected;
                
                if (self.isSelected) {
                    //NSLog(@"Toggled button isSelected with name: %@, path: %@", self.nameForButton, self.pathForButton);
                    [self.delegate buttonTappedWithPath:self.pathForButton value:1];
                } else {
                    //NSLog(@"Toggled button isNotSelected with name: %@, path: %@", self.nameForButton, self.pathForButton);
                    [self.delegate buttonTappedWithPath:self.pathForButton value:0];
                }
                
            } else if ([self.customButtonType isEqual:@"trigCue"]) {
                [self.delegate buttonTappedCue];
                // Handle touch event for the button
                // 处理trigCue按钮点击事件
                
                //NSLog(@"Button tapped Up for Action Cue with name: %@, path: %@", self.nameForButton, self.pathForButton);
                
                //self.alpha += 0.3;
                self.layer.borderColor = [UIColor blackColor].CGColor;
                // Get the current background color
                UIColor *currentColor = self.backgroundColor;
                
                // Extract the RGBA components from the current color
                CGFloat red, green, blue, alpha;
                [currentColor getRed:&red green:&green blue:&blue alpha:&alpha];
                
                // Create a new color with adjusted alpha value
                UIColor *newColor = [UIColor colorWithRed:red green:green blue:blue alpha:alpha* 2.0];
                
                // Assign the new color to the background color property
                self.backgroundColor = newColor;
                
            } else if ([self.customButtonType isEqual:@"nextCue"]) {
                [self.delegate buttonTappedNextCue];
                // Handle touch event for the button
                // 处理trigCue按钮点击事件
                
                //NSLog(@"Button tapped Up for Action nextCue with name: %@, path: %@", self.nameForButton, self.pathForButton);
                
                //self.alpha += 0.3;
                self.layer.borderColor = [UIColor blackColor].CGColor;
                // Get the current background color
                UIColor *currentColor = self.backgroundColor;
                
                // Extract the RGBA components from the current color
                CGFloat red, green, blue, alpha;
                [currentColor getRed:&red green:&green blue:&blue alpha:&alpha];
                
                // Create a new color with adjusted alpha value
                UIColor *newColor = [UIColor colorWithRed:red green:green blue:blue alpha:alpha* 2.0];
                
                // Assign the new color to the background color property
                self.backgroundColor = newColor;
                
            } else if ([self.customButtonType isEqual:@"prevCue"]) {
                [self.delegate buttonTappedPrevCue];
                // Handle touch event for the button
                // 处理trigCue按钮点击事件
                
                //NSLog(@"Button tapped Up for Action prevCue with name: %@, path: %@", self.nameForButton, self.pathForButton);
                
                //self.alpha += 0.3;
                self.layer.borderColor = [UIColor blackColor].CGColor;
                // Get the current background color
                UIColor *currentColor = self.backgroundColor;
                
                // Extract the RGBA components from the current color
                CGFloat red, green, blue, alpha;
                [currentColor getRed:&red green:&green blue:&blue alpha:&alpha];
                
                // Create a new color with adjusted alpha value
                UIColor *newColor = [UIColor colorWithRed:red green:green blue:blue alpha:alpha* 2.0];
                
                // Assign the new color to the background color property
                self.backgroundColor = newColor;
                
            } else if ([self.customButtonType isEqual:@"initCue"]) {
                [self.delegate buttonTappedInitCue];
                // Handle touch event for the button
                // 处理trigCue按钮点击事件
                
                //NSLog(@"Button tapped Up for Action initCue with name: %@, path: %@", self.nameForButton, self.pathForButton);
                
                //self.alpha += 0.3;
                self.layer.borderColor = [UIColor blackColor].CGColor;
                // Get the current background color
                UIColor *currentColor = self.backgroundColor;
                
                // Extract the RGBA components from the current color
                CGFloat red, green, blue, alpha;
                [currentColor getRed:&red green:&green blue:&blue alpha:&alpha];
                
                // Create a new color with adjusted alpha value
                UIColor *newColor = [UIColor colorWithRed:red green:green blue:blue alpha:alpha* 2.0];
                
                // Assign the new color to the background color property
                self.backgroundColor = newColor;
                
            } else if ([self.customButtonType isEqual:@"setRef"]) {
                [self.delegate buttonTappedSetRef];
                // Handle touch event for the button
                // 处理setRef按钮点击事件
                
                //NSLog(@"Button tapped Up for Action setRef with name: %@, path: %@", self.nameForButton, self.pathForButton);
                
                //self.alpha += 0.3;
                self.layer.borderColor = [UIColor blackColor].CGColor;
                // Get the current background color
                UIColor *currentColor = self.backgroundColor;
                
                // Extract the RGBA components from the current color
                CGFloat red, green, blue, alpha;
                [currentColor getRed:&red green:&green blue:&blue alpha:&alpha];
                
                // Create a new color with adjusted alpha value
                UIColor *newColor = [UIColor colorWithRed:red green:green blue:blue alpha:alpha* 2.0];
                
                // Assign the new color to the background color property
                self.backgroundColor = newColor;
                
            } else if ([self.customButtonType isEqual:@"trigCounter"]) {
                [self.delegate buttonTappedCounter:self.pathForButton tag:self.tag];
                // Handle touch event for the button
                // 处理trigCounter按钮点击事件
                
                //NSLog(@"Button tapped Up for Action Counter with name: %@, path: %@", self.nameForButton, self.pathForButton);
                
                //self.alpha += 0.3;
                self.layer.borderColor = [UIColor blackColor].CGColor;
                // Get the current background color
                UIColor *currentColor = self.backgroundColor;
                
                // Extract the RGBA components from the current color
                CGFloat red, green, blue, alpha;
                [currentColor getRed:&red green:&green blue:&blue alpha:&alpha];
                
                // Create a new color with adjusted alpha value
                UIColor *newColor = [UIColor colorWithRed:red green:green blue:blue alpha:alpha* 2.0];
                
                // Assign the new color to the background color property
                self.backgroundColor = newColor;
                
            } else if ([self.customButtonType isEqual:@"pad"]) {
                // Get or create the horizontal and vertical lines associated with this button
                UIView *horizontalLine = objc_getAssociatedObject(self, "horizontalLine");
                UIView *verticalLine = objc_getAssociatedObject(self, "verticalLine");
                
                self.selected = NO;
                [self.delegate buttonTappedWithPath:self.pathForButton value:0];
                
                NSString *padXPath = [NSString stringWithFormat:@"%@_X",self.pathForButton];
                NSString *padYPath = [NSString stringWithFormat:@"%@_Y",self.pathForButton];
                
                // 计算normalised坐标
                CGFloat normalisedX = [self clampValue:touchPoint.x / self.frame.size.width min:0 max:1];
                CGFloat normalisedY = [self clampValue:1.0f - touchPoint.y / self.frame.size.height min:0 max:1];
                
                // 输出触摸点位的x/y坐标
                //NSLog(@"%@: Pad TochUp Inside: X = %f,(Normalised: X = %f)", self.nameForButton, touchPoint.x, normalisedX);
                //NSLog(@"%@: Pad TochUp Inside: Y = %f,(Normalised: Y = %f)", self.nameForButton, touchPoint.y, normalisedY);
                
                // Update the positions of the lines
                horizontalLine.frame = CGRectMake(0, touchPoint.y, self.bounds.size.width, self.lineWidth);
                verticalLine.frame = CGRectMake(touchPoint.x, 0, self.lineWidth, self.bounds.size.height);
                horizontalLine.backgroundColor = [UIColor blackColor];
                verticalLine.backgroundColor = [UIColor blackColor];
                
                [self.delegate buttonTappedWithPath:padXPath value:normalisedX];
                [self.delegate buttonTappedWithPath:padYPath value:normalisedY];
            }
            
        } else {
            if ([self.customButtonType isEqual:@"pad"]) {
                self.selected = NO;
                UIView *horizontalLine = objc_getAssociatedObject(self, "horizontalLine");
                UIView *verticalLine = objc_getAssociatedObject(self, "verticalLine");
                horizontalLine.backgroundColor = [UIColor blackColor];
                verticalLine.backgroundColor = [UIColor blackColor];
                
                [self.delegate buttonTappedWithPath:self.pathForButton value:0];
            } else if ([self.customButtonType isEqual:@"checkbox"]) {
                
            } else if ([self.customButtonType isEqual:@"hslider"]) {
                
            } else if ([self.customButtonType isEqual:@"vslider"]) {
                
            } else {
                self.layer.borderColor = [UIColor blackColor].CGColor;
                // Get the current background color
                UIColor *currentColor = self.backgroundColor;
                
                // Extract the RGBA components from the current color
                CGFloat red, green, blue, alpha;
                [currentColor getRed:&red green:&green blue:&blue alpha:&alpha];
                
                // Create a new color with adjusted alpha value
                UIColor *newColor = [UIColor colorWithRed:red green:green blue:blue alpha:alpha* 2.0];
                
                // Assign the new color to the background color property
                self.backgroundColor = newColor;
                //self.alpha += 0.3;
                [self.delegate buttonTappedWithPath:self.pathForButton value:0];
            }
            
        }
        
    }
    
    
    //[self setNeedsDisplay];
}

- (void)cancelInput {
    self.knobTouch = nil;
    if (!_legacyTouch) return;
    [_legacyTouch release];
    _legacyTouch = nil;
    if ([self.customButtonType isEqual:@"button"] || [self.customButtonType isEqual:@"pad"]) {
        [self.delegate buttonTappedWithPath:self.pathForButton value:0];
        self.selected = NO;
        ((UIView *)objc_getAssociatedObject(self, "verticalLine")).backgroundColor = [UIColor blackColor];
        ((UIView *)objc_getAssociatedObject(self, "horizontalLine")).backgroundColor = [UIColor blackColor];
    }
    if (![@[@"checkbox", @"hslider", @"vslider"] containsObject:self.customButtonType])
        self.backgroundColor = self.selectedColor;
    self.layer.borderColor = [UIColor blackColor].CGColor;
}

- (void)touchesCancelled:(NSSet<UITouch *> *)touches withEvent:(UIEvent *)event {
    if ((_legacyTouch && [touches containsObject:_legacyTouch]) ||
        (self.knobTouch && [touches containsObject:self.knobTouch])) [self cancelInput];
}

- (void)configureKnobWithValue:(CGFloat)value {
    self.usesKnob = YES;
    self.knobValue = isfinite(value) ? MIN(MAX(value, 0), 1) : 0;
    ((CALayer *)objc_getAssociatedObject(self, "gradientLayerX")).hidden = YES;
    ((CALayer *)objc_getAssociatedObject(self, "gradientLayerY")).hidden = YES;
    ((UIView *)objc_getAssociatedObject(self, "verticalLine")).hidden = YES;
    ((UIView *)objc_getAssociatedObject(self, "horizontalLine")).hidden = YES;
    if (!self.meterIndicator) {
        self.meterIndicator = [CAShapeLayer layer];
        self.meterIndicator.fillColor = [UIColor clearColor].CGColor;
        self.meterIndicator.strokeColor = self.selectedColor.CGColor;
        self.meterIndicator.lineCap = kCALineCapRound;
        [self.layer insertSublayer:self.meterIndicator below:self.titleLabel.layer];
        [self setBackgroundImage:nil forState:UIControlStateNormal];
        // Match the existing bargraph/numerical neutral background.
        self.backgroundColor = [UIColor colorWithWhite:0.25 alpha:1];
    }
    [self setNeedsLayout];
}

- (void)configureRadioLabels:(NSArray *)labels values:(NSArray *)values {
    self.enumLabels = labels;
    self.enumValues = values;
    ((UIView *)objc_getAssociatedObject(self, "verticalLine")).hidden = YES;
    ((UIView *)objc_getAssociatedObject(self, "horizontalLine")).hidden = YES;
    [self setTitle:@"" forState:UIControlStateNormal];
    UIScrollView *scroll = [[[UIScrollView alloc] initWithFrame:self.bounds] autorelease];
    scroll.delaysContentTouches = NO;
    self.radioScroll = scroll;
    self.isAccessibilityElement = NO;
    [self addSubview:scroll];
    for (NSUInteger i = 0; i < labels.count; i++) {
        UIButton *option = [UIButton buttonWithType:UIButtonTypeSystem];
        option.tag = i;
        option.isAccessibilityElement = YES;
        option.accessibilityLabel = labels[i];
        option.accessibilityIdentifier = [NSString stringWithFormat:@"%@.option.%lu", self.pathForButton, (unsigned long)i];
        [option setTitle:labels[i] forState:UIControlStateNormal];
        [option setTitleColor:[UIColor blackColor] forState:UIControlStateNormal];
        option.titleLabel.font = [UIFont fontWithName:@"HelveticaNeue-Bold" size:16];
        option.titleLabel.adjustsFontSizeToFitWidth = YES;
        option.layer.borderWidth = 1;
        option.layer.borderColor = [UIColor blackColor].CGColor;
        [option addTarget:self action:@selector(radioOptionTapped:) forControlEvents:UIControlEventTouchUpInside];
        [scroll addSubview:option];
    }
    self.accessibilityElements = [scroll.subviews filteredArrayUsingPredicate:
        [NSPredicate predicateWithBlock:^BOOL(id view, NSDictionary *bindings) {
            return [view isKindOfClass:[UIButton class]];
        }]];
    [self setNeedsLayout];
}

- (void)configureMenuLabels:(NSArray *)labels values:(NSArray *)values {
    self.enumLabels = labels;
    self.enumValues = values;
    self.usesMenu = YES;
    ((UIView *)objc_getAssociatedObject(self, "verticalLine")).hidden = YES;
    ((UIView *)objc_getAssociatedObject(self, "horizontalLine")).hidden = YES;
    [self setupButton];
    self.titleLabel.numberOfLines = 2;
    self.titleLabel.textAlignment = NSTextAlignmentCenter;
}

- (void)radioOptionTapped:(UIButton *)sender {
    [self.delegate enumButton:self optionIndex:sender.tag];
}

- (void)displayEnumValue:(CGFloat)value {
    if (self.usesMenu) {
        NSString *selection = @"Unmatched";
        for (NSUInteger i = 0; i < self.enumValues.count; i++) {
            if (isfinite(value) && (float)value == [self.enumValues[i] floatValue]) {
                selection = self.enumLabels[i];
                break;
            }
        }
        [self displayControlValue:[selection stringByAppendingString:@"  v"] entry:NO];
        return;
    }
    CGFloat alpha = CGColorGetAlpha(self.selectedColor.CGColor);
    for (UIButton *option in self.radioScroll.subviews) {
        if (![option isKindOfClass:[UIButton class]] || option.tag >= self.enumValues.count) continue;
        float candidate = [self.enumValues[option.tag] floatValue];
        BOOL selected = isfinite(value) && (float)value == candidate;
        option.backgroundColor = selected ? self.selectedColor : [UIColor colorWithWhite:0.5 alpha:alpha];
        option.accessibilityValue = selected ? @"Selected" : @"Not selected";
    }
}

- (void)displayControlValue:(NSString *)value entry:(BOOL)entry {
    if (!self.controlHeading) {
        self.controlHeading = [[[UILabel alloc] initWithFrame:CGRectZero] autorelease];
        self.controlValue = [[[UILabel alloc] initWithFrame:CGRectZero] autorelease];
        for (UILabel *label in @[self.controlHeading, self.controlValue]) {
            label.userInteractionEnabled = NO;
            label.textAlignment = NSTextAlignmentCenter;
            label.adjustsFontSizeToFitWidth = YES;
            label.minimumScaleFactor = 0.4;
            label.textColor = [UIColor blackColor];
            [self addSubview:label];
        }
        [self setTitle:@"" forState:UIControlStateNormal];
        self.titleLabel.hidden = YES;
    }
    self.controlHeading.text = self.nameForButton;
    if (![self.controlValue.text isEqualToString:value]) self.controlValue.text = value;
    if (entry && !self.entryMinus) {
        self.entryMinus = [[[UILabel alloc] initWithFrame:CGRectZero] autorelease];
        self.entryPlus = [[[UILabel alloc] initWithFrame:CGRectZero] autorelease];
        self.entryMinus.text = @"-";
        self.entryPlus.text = @"+";
        for (UILabel *label in @[self.entryMinus, self.entryPlus]) {
            label.userInteractionEnabled = NO;
            label.textAlignment = NSTextAlignmentCenter;
            label.textColor = [UIColor blackColor];
            label.layer.borderColor = [UIColor blackColor].CGColor;
            label.layer.borderWidth = 1;
            label.layer.cornerRadius = 5;
            [self addSubview:label];
        }
        self.controlValue.layer.borderColor = [UIColor blackColor].CGColor;
        self.controlValue.layer.borderWidth = 1;
        self.controlValue.layer.cornerRadius = 5;
        self.controlValue.backgroundColor = [UIColor colorWithWhite:1 alpha:0.15 * CGColorGetAlpha(self.selectedColor.CGColor)];
    }
    self.accessibilityLabel = self.nameForButton;
    self.accessibilityValue = value;
    self.accessibilityHint = entry ? @"Left decreases, center edits, right increases" :
        self.usesMenu ? @"Tap to choose" : @"Drag to adjust, double tap to edit";
    [self setNeedsLayout];
}

- (void)displayNentryValue:(CGFloat)value unit:(NSString *)unit {
    if (!isfinite(value)) return;
    NSString *text = [NSString stringWithFormat:@"%.4g%@%@", (double)value, unit.length ? @" " : @"", unit ?: @""];
    [self displayControlValue:text entry:!self.usesKnob];
}

- (void)configureMeterStyle:(NSString *)style unit:(NSString *)unit {
    BOOL meter = [self.customButtonType isEqualToString:@"hbargraph"] ||
                 [self.customButtonType isEqualToString:@"vbargraph"];
    if (!meter || (![style isEqualToString:@"led"] && ![style isEqualToString:@"numerical"])) {
        return;
    }
    self.meterStyle = style;
    self.meterUnit = unit ?: @"";
    self.userInteractionEnabled = NO;
    if ([style isEqualToString:@"numerical"]) {
        self.titleLabel.numberOfLines = 2;
        self.titleLabel.textAlignment = NSTextAlignmentCenter;
        self.titleLabel.lineBreakMode = NSLineBreakByClipping;
        self.titleLabel.adjustsFontSizeToFitWidth = YES;
    }
    ((CALayer *)objc_getAssociatedObject(self, "gradientLayerX")).hidden = YES;
    ((CALayer *)objc_getAssociatedObject(self, "gradientLayerY")).hidden = YES;
    if ([style isEqualToString:@"led"]) {
        // Bargraphs install a gray background image; clearing only the color
        // leaves that image visible behind an otherwise transparent LED.
        [self setBackgroundImage:nil forState:UIControlStateNormal];
        self.backgroundColor = [UIColor clearColor];
        self.meterIndicator = [CAShapeLayer layer];
        [self.layer insertSublayer:self.meterIndicator below:self.titleLabel.layer];
    }
}

- (void)updateMeterRawValue:(CGFloat)value minimum:(CGFloat)minimum maximum:(CGFloat)maximum {
    if (!isfinite(value) || !isfinite(minimum) || !isfinite(maximum)) return;
    CGFloat level = maximum > minimum ? MIN(MAX((value - minimum) / (maximum - minimum), 0), 1) : 0;
    if (self.meterStyle.length == 0) {
        [self updateBargraphWithValue:level];
        return;
    }
    self.meterLevel = level;
    self.accessibilityLabel = self.nameForButton;
    self.accessibilityValue = [NSString stringWithFormat:@"%.4g%@%@", (double)value,
        self.meterUnit.length ? @" " : @"", self.meterUnit];
    if (self.meterIndicator) {
        [CATransaction begin];
        [CATransaction setDisableActions:YES];
        self.meterIndicator.fillColor = [self.selectedColor colorWithAlphaComponent:
            CGColorGetAlpha(self.selectedColor.CGColor) * level].CGColor;
        [CATransaction commit];
        [self setNeedsLayout];
    }
    if ([self.meterStyle isEqualToString:@"numerical"]) {
        NSString *title = [NSString stringWithFormat:@"%@\n%.4g%@%@", self.nameForButton,
                           (double)value, self.meterUnit.length ? @" " : @"", self.meterUnit];
        if (![[self titleForState:UIControlStateNormal] isEqualToString:title]) {
            [self setTitle:title forState:UIControlStateNormal];
        }
    }
    [self setNeedsDisplay];
}

- (CGRect)titleRectForContentRect:(CGRect)contentRect {
    if ([self.meterStyle isEqualToString:@"numerical"] || self.usesKnob || [self.customButtonType isEqualToString:@"nentry"]) {
        CGFloat padding = MIN(12.0, MIN(contentRect.size.width, contentRect.size.height) * 0.1);
        return CGRectInset(contentRect, padding, padding);
    }
    return [super titleRectForContentRect:contentRect];
}

- (void)layoutSubviews {
    [super layoutSubviews];
    if (self.controlHeading) {
        CGFloat w = self.bounds.size.width, h = self.bounds.size.height;
        CGFloat pad = MIN(10, MIN(w, h) * 0.08);
        CGFloat headingY = self.usesKnob ? h * 0.01 : pad;
        CGFloat headingH = self.usesKnob ? h * 0.18 : h * 0.30;
        self.controlHeading.frame = CGRectMake(pad, headingY, MAX(0, w - 2 * pad), headingH);
        CGFloat fontLineRatio = [UIFont boldSystemFontOfSize:10].lineHeight / 10.0;
        CGFloat headingFont = self.usesKnob ? MAX(1, headingH * 0.94 / fontLineRatio)
                                          : MAX(1, MIN(16, headingH * 0.70));
        CGFloat valueY = self.usesKnob ? h * 0.85 : h * 0.40;
        CGFloat valueH = MAX(0, h - valueY - (self.usesKnob ? h * 0.01 : pad));
        CGFloat left = self.entryMinus ? w * 0.25 + pad * 0.5 : pad;
        CGFloat valueW = self.entryMinus ? w * 0.5 - pad : w - 2 * pad;
        self.controlValue.frame = CGRectMake(left, valueY, MAX(0, valueW), valueH);
        CGFloat valueFont = self.usesKnob ? MAX(1, valueH * 0.94 / fontLineRatio)
                                        : MAX(1, MIN(24, MIN(valueH * 0.65, valueW * 0.16)));
        if (self.usesKnob) {
            self.controlHeading.textColor = [UIColor blackColor];
            self.controlValue.textColor = [UIColor blackColor];
        }
        if (self.entryMinus) {
            self.entryMinus.frame = CGRectMake(pad, valueY, MAX(0, w * 0.25 - 2 * pad), valueH);
            self.entryPlus.frame = CGRectMake(w * 0.75 + pad, valueY, MAX(0, w * 0.25 - 2 * pad), valueH);
        }
        SHCFitLabel(self.controlHeading, headingFont, self.usesMenu);
        SHCFitLabel(self.controlValue, valueFont);
        SHCFitLabel(self.entryMinus, 28);
        SHCFitLabel(self.entryPlus, 28);
    }
    if (self.radioScroll) {
        BOOL horizontal = [self.customButtonType isEqualToString:@"hslider"];
        CGFloat width = horizontal ? MAX(88, self.bounds.size.width / MAX(1, self.enumLabels.count)) : self.bounds.size.width;
        CGFloat height = horizontal ? MAX(44, self.bounds.size.height) : MAX(44, self.bounds.size.height / MAX(1, self.enumLabels.count));
        self.radioScroll.frame = self.bounds;
        for (UIButton *option in self.radioScroll.subviews) {
            if (![option isKindOfClass:[UIButton class]]) continue;
            option.frame = CGRectMake(horizontal ? option.tag * width : 0,
                                      horizontal ? 0 : option.tag * height, width, height);
            // Use the cell, not the title's intrinsic frame: fitting against
            // an already-small title frame would keep shrinking the font.
            CGFloat preferred = MAX(1, MIN(width * 0.23, height * 0.40));
            SHCFitLabel(option.titleLabel, preferred, NO,
                        CGSizeMake(MAX(0, width - 16), MAX(0, height - 8)));
        }
        self.radioScroll.contentSize = CGSizeMake(horizontal ? width * self.enumLabels.count : width,
                                                  horizontal ? height : height * self.enumLabels.count);
    }
    if ([self.meterStyle isEqualToString:@"led"]) {
        CGFloat shortest = MIN(self.bounds.size.width, self.bounds.size.height);
        SHCFitLabel(self.titleLabel, shortest * 0.24, NO,
                    CGSizeMake(self.bounds.size.width * 0.8, self.bounds.size.height * 0.8));
    } else if ([self.meterStyle isEqualToString:@"numerical"]) {
        // Fit both lines together; UILabel's width shrinking alone is insufficient.
        CGRect textRegion = [self titleRectForContentRect:self.bounds];
        CGFloat available = MAX(0, textRegion.size.height);
        // Match the hierarchy of interactive labels rather than filling a tall
        // two-line meter with oversized text (e.g. the radio Sum display).
        CGFloat size = MIN(available * 0.27, textRegion.size.width * 0.18);
        for (NSString *line in [self.titleLabel.text componentsSeparatedByString:@"\n"]) {
            CGFloat width = [line sizeWithAttributes:@{NSFontAttributeName:[UIFont boldSystemFontOfSize:MAX(0.1, size)]}].width;
            if (width > textRegion.size.width * 0.96)
                size *= textRegion.size.width * 0.96 / width;
        }
        CGFloat finalSize = MAX(0.1, size);
        if (fabs(self.titleLabel.font.pointSize - finalSize) > 0.05) {
            self.titleLabel.font = [UIFont boldSystemFontOfSize:finalSize];
        }
    } else if ([self.customButtonType isEqualToString:@"hbargraph"] ||
               [self.customButtonType isEqualToString:@"vbargraph"]) {
        CGFloat w = self.bounds.size.width, h = self.bounds.size.height;
        CGFloat padding = MIN(10, MIN(w, h) * 0.08);
        CGFloat preferred = MIN(w, h) * 0.34;
        SHCFitLabel(self.titleLabel, preferred, NO,
                    CGSizeMake(MAX(0, w - 2 * padding), MAX(0, h - 2 * padding)));
    }
    if (!self.meterIndicator) return;
    if (self.usesKnob) {
        // Reserve top/bottom bands for text; maximize the arc inside the middle.
        CGFloat shortest = MIN(self.bounds.size.width * 0.94, self.bounds.size.height * 0.64);
        CGFloat thickness = MAX(1, shortest * 0.20);
        CGFloat radius = MAX(0, (shortest - thickness) * 0.5);
        CGPoint center = CGPointMake(CGRectGetMidX(self.bounds), self.bounds.size.height * 0.52);
        UIBezierPath *arc = [UIBezierPath bezierPathWithArcCenter:center radius:radius
            startAngle:M_PI * 0.75 endAngle:M_PI * (0.75 + 1.5 * self.knobValue) clockwise:YES];
        [CATransaction begin];
        [CATransaction setDisableActions:YES];
        self.meterIndicator.frame = self.bounds;
        self.meterIndicator.lineWidth = thickness;
        self.meterIndicator.path = arc.CGPath;
        [CATransaction commit];
        return;
    }
    CGFloat diameter = MIN(self.bounds.size.width, self.bounds.size.height) * 0.7;
    CGRect circle = CGRectMake((self.bounds.size.width - diameter) / 2,
                               (self.bounds.size.height - diameter) / 2, diameter, diameter);
    [CATransaction begin];
    [CATransaction setDisableActions:YES];
    self.meterIndicator.frame = self.bounds;
    self.meterIndicator.path = [UIBezierPath bezierPathWithOvalInRect:circle].CGPath;
    [CATransaction commit];
}

- (void)updateBargraphWithValue:(CGFloat)ButtonValue {
    if (self.meterStyle.length > 0) {
        return;
    }
    if (!isfinite(ButtonValue)) return;
    self.meterLevel = MIN(MAX(ButtonValue, 0), 1);
    // Ensure the button is of type 'vumeter'
    if ([self.customButtonType isEqual:@"hbargraph"]) {
        // Retrieve the gradient layer
        CAGradientLayer *gradientLayer = objc_getAssociatedObject(self, "gradientLayerX");
        
        if (gradientLayer) {
            // Normalize the value to a range between 0 and 1
            CGFloat normalizedX = MIN(MAX(ButtonValue, 0.0), 1.0);  // Clamp between 0 and 1
            
            
            CGFloat red, green, blue, alpha;
            [self.selectedColor getRed:&red green:&green blue:&blue alpha:&alpha];
            
            // Define colors for the gradient
            UIColor *startColor = [UIColor colorWithWhite:0.25 alpha:0];
            
            // Adjust end color based on the value (scale between 0 to 1)
            UIColor *endColor = [self.selectedColor colorWithAlphaComponent:normalizedX * alpha];
            
            // Preserve the original iOS level-dependent gradient.
            [CATransaction begin];
            [CATransaction setAnimationDuration:0.001];
            gradientLayer.colors = @[(__bridge id)startColor.CGColor, (__bridge id)endColor.CGColor];
            
            // Optional: Add animation for smooth transition
            gradientLayer.locations = @[@0, @(1.0 - normalizedX)];
            gradientLayer.frame = self.bounds;
            [CATransaction commit];
        }
    } else if ([self.customButtonType isEqualToString:@"vbargraph"]) {
        
        // Get the gradient layer
        CAGradientLayer *gradientLayer = objc_getAssociatedObject(self, "gradientLayerY");
        
        if (gradientLayer) {
            // Normalize the external value (ButtonValue should be between 0 and 1)
            CGFloat normalisedY = MIN(MAX(ButtonValue, 0.0), 1.0);  // Clamp between 0 and 1
            
            CGFloat red, green, blue, alpha;
            [self.selectedColor getRed:&red green:&green blue:&blue alpha:&alpha];
            
            // Define colors for the gradient
            UIColor *startColor = [UIColor colorWithWhite:0.25 alpha:0];
            
            // Adjust end color based on the value (scale between 0 to 1)
            UIColor *endColor = [self.selectedColor colorWithAlphaComponent:normalisedY * alpha];
            
            // Preserve the original iOS level-dependent gradient.
            [CATransaction begin];
            [CATransaction setAnimationDuration:0.001];
            gradientLayer.colors = @[(__bridge id)startColor.CGColor, (__bridge id)endColor.CGColor];
            
            // Optional: Add animation for smooth transition
            //gradientLayer.locations = @[@(1.0-normalisedY),@(1.0)];
            gradientLayer.locations = @[@0, @(1.0 - normalisedY)];
            gradientLayer.frame = self.bounds;
            [CATransaction commit];
        }
    }
}

- (void)updateTouchUIWithValue:(NSArray*)ButtonValues {
    if (self.usesKnob) {
        [self configureKnobWithValue:[ButtonValues.firstObject doubleValue]];
        return;
    }
    
    //
    if ([self.customButtonType isEqual:@"hslider"]) {
        
        UIView *verticalLine = objc_getAssociatedObject(self, "verticalLine");
        
        // 计算normalised坐标
        CGFloat normalisedX = mapValue([ButtonValues[0] floatValue], 0, 1, 0, self.frame.size.width);//[self clampValue:touchPoint.x / self.frame.size.width min:0 max:1];
        
        // 输出触摸点位的x/y坐标
        //NSLog(@"%@: touchScreenX Down: X = %f,(Normalised: X = %f)", self.nameForButton, touchPoint.x, normalisedX);
        
        verticalLine.frame = CGRectMake(0, 0, normalisedX, self.bounds.size.height);
        
        
    } else if ([self.customButtonType isEqual:@"vslider"]) {
        
        UIView *horizontalLine = objc_getAssociatedObject(self, "horizontalLine");
        
        CGFloat normalisedY = mapValue([ButtonValues[0] floatValue], 0, 1, 0, self.frame.size.height);
        
        horizontalLine.frame = CGRectMake(0, self.frame.size.height-normalisedY, self.frame.size.width, normalisedY);
            
    } else if ([self.customButtonType isEqual:@"checkbox"]) {
        
        if ([ButtonValues[0] floatValue] == 0) {
            self.selected = false;
        } else {
            self.selected = true;
        }
        
    } else if ([self.customButtonType isEqual:@"buttton"] ) {
        
        
    } else if ([self.customButtonType isEqual:@"pad"] ) {
        
        if ([ButtonValues[0] floatValue] == 0) {
            self.selected = false;
        } else {
            self.selected = true;
        }
        
        UIView *horizontalLine = objc_getAssociatedObject(self, "horizontalLine");
        UIView *verticalLine = objc_getAssociatedObject(self, "verticalLine");
        
        // 计算normalised坐标
        CGFloat normalisedX = mapValue([ButtonValues[1] floatValue], 0, 1, 0, self.frame.size.width);
        CGFloat normalisedY = mapValue([ButtonValues[2] floatValue], 0, 1, 0, self.frame.size.height);
        
        // 输出触摸点位的x/y坐标
        //NSLog(@"%@: Pad TochUp Inside: X = %f,(Normalised: X = %f)", self.nameForButton, touchPoint.x, normalisedX);
        //NSLog(@"%@: Pad TochUp Inside: Y = %f,(Normalised: Y = %f)", self.nameForButton, touchPoint.y, normalisedY);
        
        // Update the positions of the lines
        horizontalLine.frame = CGRectMake(0, self.frame.size.height- normalisedY, self.frame.size.width, self.lineWidth);
        verticalLine.frame = CGRectMake(normalisedX, 0, self.lineWidth, self.frame.size.height);
        
    }
}

//// New method to update vumeter UI based on external value
//- (void)updateBargraphWithValue:(CGFloat)ButtonValue {
//    
//    if ([self.customButtonType isEqual:@"hbargraph"]) {
//        
//        UIView *verticalLine = objc_getAssociatedObject(self, "verticalLine");
//
//            // 计算normalised坐标
//        CGFloat normalisedX = mapValue(ButtonValue, 0, 1, 0, self.frame.size.width);
//            
//        verticalLine.frame = CGRectMake(0, 0, normalisedX, self.bounds.size.height);
//            
//    } else if ([self.customButtonType isEqual:@"vbargraph"]) {
//        
//        UIView *horizontalLine = objc_getAssociatedObject(self, "horizontalLine");
//        
//            // 计算normalised坐标
//        CGFloat normalisedY = mapValue(ButtonValue, 0, 1, 0, self.frame.size.height);
//            
//            // Update the positions of the lines
//            horizontalLine.frame =
//        CGRectMake(0, self.frame.size.height-normalisedY, self.frame.size.width, normalisedY);
//    }
//    
//}

- (CGFloat)clampValue:(CGFloat)value min:(CGFloat)min max:(CGFloat)max {
    return fmin(fmax(value, min), max);
}

CGFloat mapValue(CGFloat value, CGFloat fromInputMin, CGFloat fromInputMax, CGFloat toOutputMin, CGFloat toOutputMax) {
    // Calculate the normalized value within the input range
    CGFloat normalizedValue = (value - fromInputMin) / (fromInputMax - fromInputMin);
    
    // Map the normalized value to the output range
    CGFloat mappedValue = toOutputMin + normalizedValue * (toOutputMax - toOutputMin);
    
    // Ensure the mapped value is within the output range
    mappedValue = MAX(toOutputMin, MIN(toOutputMax, mappedValue));
    
    return mappedValue;
}
@end
