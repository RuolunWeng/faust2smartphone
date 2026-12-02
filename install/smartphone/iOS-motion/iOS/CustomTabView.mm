// CustomTabView.m

#import "CustomTabView.h"

#include "SHCControlGeometry.h"

static const CGFloat SHCTabHeight = 44;
static char SHCControlRectKey;

@interface SHCTabScrollView : UIScrollView
@end

@implementation SHCTabScrollView
- (BOOL)touchesShouldCancelInContentView:(UIView *)view {
    return [view isKindOfClass:[UIControl class]] || [super touchesShouldCancelInContentView:view];
}
@end

@implementation CustomTabView {
    id<CustomTabViewDelegate> __unsafe_unretained _delegate;
    UIScrollView *_tabScroll;
    UIView *_selectedPage;
}

- (void)setDelegate:(id<CustomTabViewDelegate>)delegate {
    _delegate = delegate;
}

- (id<CustomTabViewDelegate>)delegate {
    return _delegate;
}

// CustomButton delegate
- (void)buttonTappedWithPath:(NSString *)path value:(CGFloat)ButtonValue{
    [self.delegate buttonTappedWithPath:path value:ButtonValue];
}

- (void)nentryButton:(CustomButton *)button increment:(NSInteger)direction {
    [self.delegate nentryButton:button increment:direction];
}
- (void)knobButton:(CustomButton *)button normalizedValue:(CGFloat)value {
    [self.delegate knobButton:button normalizedValue:value];
}
- (void)enumButton:(CustomButton *)button optionIndex:(NSInteger)index {
    [self.delegate enumButton:button optionIndex:index];
}

- (NSArray<CustomButton *> *)activePageControls {
    NSMutableArray *controls = [NSMutableArray array];
    for (UIView *view in _selectedPage.subviews)
        if ([view isKindOfClass:[CustomButton class]]) [controls addObject:view];
    return controls;
}

- (void)buttonTappedCue{
    [self.delegate buttonTappedCue];
}
- (void)buttonTappedNextCue{
    [self.delegate buttonTappedNextCue];
}
- (void)buttonTappedPrevCue{
    [self.delegate buttonTappedPrevCue];
}
- (void)buttonTappedInitCue{
    [self.delegate buttonTappedInitCue];
}

- (void)buttonTappedSetRef{
    [self.delegate buttonTappedSetRef];
}

- (void)buttonTappedCounter:(NSString *)path tag:(NSInteger)ButtonTag{
    [self.delegate buttonTappedCounter:path tag:ButtonTag];
}

- (void)buttonCounterReset:(NSString *)path tag:(NSInteger)ButtonTag{
    [self.delegate buttonCounterReset:path tag:ButtonTag];
}


- (instancetype)initWithFrame:(CGRect)frame {
    self = [super initWithFrame:frame];
    if (self) {
        self.multipleTouchEnabled = YES;
        self.clipsToBounds = YES;
        _contentViews = [[NSMutableDictionary alloc] init];
        self.tabButtons = [NSMutableArray array];
        self.customBargraphs = [NSMutableArray array];
        self.customButtons = [NSMutableArray array];

        _tabScroll = [[SHCTabScrollView alloc] initWithFrame:CGRectZero];
        _tabScroll.canCancelContentTouches = YES;
        _tabScroll.directionalLockEnabled = YES;
        _tabScroll.showsVerticalScrollIndicator = NO;
        if (@available(iOS 11.0, *)) {
            _tabScroll.contentInsetAdjustmentBehavior = UIScrollViewContentInsetAdjustmentNever;
        }
        [self addSubview:_tabScroll];
    }
    return self;
}

- (void)dealloc {
    [_tabScroll release];
    [_contentViews release];
    [_tabButtons release];
    [_customButtons release];
    [_customBargraphs release];
    [super dealloc];
}

- (void)setContentViews:(NSMutableDictionary<NSString *, UIView *> *)contentViews {
    if (_contentViews == contentViews) return;
    [_selectedPage removeFromSuperview];
    _selectedPage = nil;
    for (UIButton *button in self.tabButtons) [button removeFromSuperview];
    [self.tabButtons removeAllObjects];
    [_contentViews release];
    _contentViews = [contentViews mutableCopy];
    for (NSString *title in _contentViews.allKeys) {
        [self addTabWithTitle:title contentView:_contentViews[title]];
    }
}

- (CGRect)pageFrame {
    CGFloat height = self.bounds.size.height;
    CGFloat top = MIN(SHCTabHeight, height);
    return CGRectMake(0, top, self.bounds.size.width, height - top);
}

- (void)addTabWithTitle:(NSString *)title contentView:(UIView *)contentView {
    UIButton *button = [UIButton buttonWithType:UIButtonTypeCustom];
    [button setTitle:title forState:UIControlStateNormal];
    button.titleLabel.font = [UIFont fontWithName:@"HelveticaNeue-Bold" size:20];
    [button setTitleColor:[UIColor whiteColor] forState:UIControlStateNormal];
    [button setBackgroundImage:[self imageWithColor:[UIColor colorWithRed:0.5 green:0.5 blue:0.5 alpha:0.25]] forState:UIControlStateNormal];
    [button setBackgroundImage:[self imageWithColor:[UIColor colorWithRed:0.5 green:0 blue:0 alpha:1]] forState:UIControlStateSelected];
    button.layer.cornerRadius = 8;
    button.layer.masksToBounds = YES;
    [button addTarget:self action:@selector(tabButtonTapped:) forControlEvents:UIControlEventTouchUpInside];
    [_tabScroll addSubview:button];
    [self.tabButtons addObject:button];
    [self.tabButtons sortUsingComparator:^NSComparisonResult(UIButton *left, UIButton *right) {
        NSComparisonResult order = [left.currentTitle caseInsensitiveCompare:right.currentTitle];
        return order == NSOrderedSame ? [left.currentTitle compare:right.currentTitle] : order;
    }];

    contentView.frame = [self pageFrame];
    contentView.clipsToBounds = YES;
    self.contentViews[title] = contentView;
    [self setNeedsLayout];
}

- (void)selectTab:(UIButton *)button {
    UIView *page = self.contentViews[button.currentTitle];
    if (!page || page == _selectedPage) return;
    for (CustomButton *button in [self activePageControls]) [button cancelInput];
    [_selectedPage removeFromSuperview];
    _selectedPage = page;
    [self insertSubview:page belowSubview:_tabScroll];
    for (UIButton *tab in self.tabButtons) tab.selected = tab == button;
    [self.delegate customTabSelectionDidChange];
}

- (void)selectTabNamed:(NSString *)title {
    for (UIButton *button in self.tabButtons) {
        if ([button.currentTitle isEqualToString:title]) {
            [self tabButtonTapped:button];
            return;
        }
    }
}

- (void)tabButtonTapped:(UIButton *)sender {
    [self selectTab:sender];
    CGFloat center = CGRectGetMidX(sender.frame) - _tabScroll.bounds.size.width / 2;
    CGFloat limit = MAX(0, _tabScroll.contentSize.width - _tabScroll.bounds.size.width);
    [_tabScroll setContentOffset:CGPointMake(MIN(MAX(0, center), limit), 0) animated:YES];
}

- (void)layoutSubviews {
    [super layoutSubviews];
    if (self.tabButtons.count == 0) return;
    CGRect pageFrame = [self pageFrame];
    _tabScroll.frame = CGRectMake(0, 0, pageFrame.size.width, pageFrame.origin.y);
    CGFloat equalWidth = pageFrame.size.width / self.tabButtons.count;
    CGFloat x = 0;
    for (UIButton *tab in self.tabButtons) {
        CGFloat titleWidth = [tab.currentTitle sizeWithAttributes:@{NSFontAttributeName:tab.titleLabel.font}].width;
        CGFloat width = MAX(equalWidth, MAX(80, ceil(titleWidth) + 24));
        tab.frame = CGRectMake(x, 0, width, SHCTabHeight);
        x += width;
    }
    _tabScroll.contentSize = CGSizeMake(x, SHCTabHeight);
    CGFloat limit = MAX(0, x - _tabScroll.bounds.size.width);
    if (_tabScroll.contentOffset.x > limit) _tabScroll.contentOffset = CGPointMake(limit, 0);

    for (UIView *page in self.contentViews.allValues) {
        page.frame = pageFrame;
        for (UIView *control in page.subviews) {
            NSValue *rect = objc_getAssociatedObject(control, &SHCControlRectKey);
            if (rect) control.frame = SHCControlFrame(rect.CGRectValue, page.bounds.size);
        }
    }
    if (!_selectedPage) [self selectTab:self.tabButtons.firstObject];
}

- (CustomButton *)setContentViewWithButtonType:(NSString *)buttonType
                                   X:(int)coordinationX
                                   Y:(int)coordinationY
                               Width:(int)widthPercent
                              Height:(int)heightPercent
                                name:(NSString *)name
                                path:(NSString *)path
                                 tag:(NSInteger)tag
                    selectedColorRed:(int)selectedRedInt
                               green:(int)selectedGreenInt
                                blue:(int)selectedBlueInt
                               alpha:(int)selectedAlphaInt
                           initValues:(NSArray *)initValues
                     ContentViewName:(NSString *)contentViewName {
    
    CGRect rect = SHCControlPercentRect(coordinationX, coordinationY, widthPercent, heightPercent);
    if (CGRectIsEmpty(rect)) return nil;
    UIView *page = self.contentViews[contentViewName];
    if (!page) {
        page = [[[UIView alloc] initWithFrame:[self pageFrame]] autorelease];
        [self addTabWithTitle:contentViewName contentView:page];
    }

    CGRect frame = SHCControlFrame(rect, page.bounds.size);
    UIColor *color = [UIColor colorWithRed:selectedRedInt / 255.0 green:selectedGreenInt / 255.0
                                     blue:selectedBlueInt / 255.0 alpha:selectedAlphaInt / 255.0];
    CustomButton *button = [[[CustomButton alloc] initWithButtonType:buttonType
                                                                  X:frame.origin.x Y:frame.origin.y
                                                              Width:frame.size.width Height:frame.size.height
                                                               name:name path:path tag:tag
                                                      selectedColor:color lineInits:initValues] autorelease];
    button.delegate = self;
    objc_setAssociatedObject(button, &SHCControlRectKey, [NSValue valueWithCGRect:rect], OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    [button initStatus];
    [page addSubview:button];
    [self.customButtons addObject:button];
    if ([buttonType isEqual:@"vbargraph"] || [buttonType isEqual:@"hbargraph"]) {
        [self.customBargraphs addObject:button];
    }
    [self setNeedsLayout];
    return button;
}

// 定义一个方法，用于生成指定颜色的背景图片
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


/*
 if ([buttonType isEqualToString:@"toggle"]) {
 button = [UIButton buttonWithType:UIButtonTypeCustom];
 // 设置按钮的选中状态颜色
 [button setBackgroundImage:[self imageWithColor:[UIColor colorWithRed:selectedRed green:selectedGreen blue:selectedBlue alpha:1.0]] forState:UIControlStateSelected];
 [button setBackgroundImage:[self imageWithColor:[UIColor colorWithRed:0.5 green:0.5  blue:0.5  alpha:1.0]] forState:UIControlStateNormal];
 [button addTarget:self action:@selector(toggleButtonTapped:) forControlEvents:UIControlEventTouchUpInside];
 myButton = [[CustomButton alloc] initWithButtonType:@"toggle" X:x Y:y Width:width Height:height name:name path:path tag:tag selectedColor:[UIColor colorWithRed:selectedRed green:selectedGreen blue:selectedBlue alpha:1.0] lineInit:lineInit lineWidth:lineWidth];
 myButton.delegate = self;
 } else if ([buttonType isEqualToString:@"button"]) {
 button = [UIButton buttonWithType:UIButtonTypeSystem];
 [button addTarget:self action:@selector(buttonTouchDown:event:)  forControlEvents:UIControlEventTouchDown];
 [button addTarget:self action:@selector(buttonTouchUpInside:event:)  forControlEvents:UIControlEventTouchUpInside];
 [button setBackgroundColor:[UIColor colorWithRed:selectedRed green:selectedGreen blue:selectedBlue alpha:1.0]];
 myButton = [[CustomButton alloc] initWithButtonType:@"button" X:x Y:y Width:width Height:height name:name path:path tag:tag selectedColor:[UIColor colorWithRed:selectedRed green:selectedGreen blue:selectedBlue alpha:1.0] lineInit:lineInit lineWidth:lineWidth];
 myButton.delegate = self;
 
 } else if ([buttonType isEqualToString:@"trigCue"]) {
 button = [UIButton buttonWithType:UIButtonTypeSystem];
 [button addTarget:self action:@selector(buttonTouchDownCue:event:)  forControlEvents:UIControlEventTouchDown];
 [button addTarget:self action:@selector(buttonTouchUpInsideCue:event:)  forControlEvents:UIControlEventTouchUpInside];
 [button setBackgroundColor:[UIColor colorWithRed:selectedRed green:selectedGreen blue:selectedBlue alpha:1.0]];
 
 myButton = [[CustomButton alloc] initWithButtonType:@"trigCue" X:x Y:y Width:width Height:height name:name path:path tag:tag selectedColor:[UIColor colorWithRed:selectedRed green:selectedGreen blue:selectedBlue alpha:1.0] lineInit:lineInit lineWidth:lineWidth];
 myButton.delegate = self;
 
 } else if ([buttonType isEqualToString:@"touchScreenX"]) {
 button = [UIButton buttonWithType:UIButtonTypeSystem];
 //        [button addTarget:self action:@selector(buttonTouchDownX:event:)  forControlEvents:UIControlEventTouchDown];
 //        [button addTarget:self action:@selector(buttonTouchUpInsideX:event:)  forControlEvents:UIControlEventTouchUpInside];
 //        [button addTarget:self action:@selector(buttonTouchDragInsideX:event:)  forControlEvents:UIControlEventTouchDragInside];
 UIView *verticalLine = objc_getAssociatedObject(button, "verticalLine");
 if (!verticalLine) {
 verticalLine = [[UIView alloc] initWithFrame:CGRectMake(0, 0, lineInit, height)];
 verticalLine.backgroundColor = [UIColor colorWithRed:selectedRed green:selectedGreen blue:selectedBlue alpha:1];
 [button addSubview:verticalLine];
 objc_setAssociatedObject(button, "verticalLine", verticalLine, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
 }
 UIPanGestureRecognizer *panGestureRecognizer = [[UIPanGestureRecognizer alloc] initWithTarget:self action:@selector(handlePanX:)];
 [button addGestureRecognizer:panGestureRecognizer];
 [button setBackgroundColor:[UIColor colorWithRed:0.5 green:0.5 blue:0.5 alpha:1]];
 //button.alpha = 0.3;
 
 [self.sliderButtons addObject:button];
 
 myButton = [[CustomButton alloc] initWithButtonType:@"touchScreenX" X:x Y:y Width:width Height:height name:name path:path tag:tag selectedColor:[UIColor colorWithRed:selectedRed green:selectedGreen blue:selectedBlue alpha:1.0] lineInit:lineInit lineWidth:lineWidth];
 myButton.delegate = self;
 
 } else if ([buttonType isEqualToString:@"touchScreenY"]) {
 button = [UIButton buttonWithType:UIButtonTypeSystem];
 //        [button addTarget:self action:@selector(buttonTouchDownY:event:)  forControlEvents:UIControlEventTouchDown];
 //        [button addTarget:self action:@selector(buttonTouchUpInsideY:event:)  forControlEvents:UIControlEventTouchUpInside];
 //        [button addTarget:self action:@selector(buttonTouchDragInsideY:event:)  forControlEvents:UIControlEventTouchDragInside];
 UIView *horizontalLine = objc_getAssociatedObject(button, "horizontalLine");
 if (!horizontalLine) {
 horizontalLine = [[UIView alloc] initWithFrame:CGRectMake(0, height-lineInit, width, lineInit)];
 horizontalLine.backgroundColor = [UIColor colorWithRed:selectedRed green:selectedGreen blue:selectedBlue alpha:1];
 [button addSubview:horizontalLine];
 objc_setAssociatedObject(button, "horizontalLine", horizontalLine, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
 }
 UIPanGestureRecognizer *panGestureRecognizer = [[UIPanGestureRecognizer alloc] initWithTarget:self action:@selector(handlePanY:)];
 [button addGestureRecognizer:panGestureRecognizer];
 [button setBackgroundColor:[UIColor colorWithRed:0.5 green:0.5 blue:0.5 alpha:1]];
 //button.alpha = 0.3;
 
 [self.sliderButtons addObject:button];
 
 myButton = [[CustomButton alloc] initWithButtonType:@"touchScreenY" X:x Y:y Width:width Height:height name:name path:path tag:tag selectedColor:[UIColor colorWithRed:selectedRed green:selectedGreen blue:selectedBlue alpha:1.0] lineInit:lineInit lineWidth:lineWidth];
 myButton.delegate = self;
 
 } else if ([buttonType isEqualToString:@"pad"]) {
 button = [UIButton buttonWithType:UIButtonTypeCustom];
 // Disable animation for UIButton
 // button.adjustsImageWhenHighlighted = NO;
 //button.highlighted = NO;
 [button addTarget:self action:@selector(buttonTouchDownXY:event:)  forControlEvents:UIControlEventTouchDown];
 [button addTarget:self action:@selector(buttonTouchUpInsideXY:event:)  forControlEvents:UIControlEventTouchUpInside];
 //[button addTarget:self action:@selector(buttonTouchDragInsideXY:event:)  forControlEvents:UIControlEventTouchDragInside];
 // Get or create the horizontal and vertical lines associated with this button
 UIView *horizontalLine = objc_getAssociatedObject(button, "horizontalLine");
 UIView *verticalLine = objc_getAssociatedObject(button, "verticalLine");
 if (!horizontalLine) {
 horizontalLine = [[UIView alloc] initWithFrame:CGRectMake(0, height-lineWidth*2, width, lineWidth)];
 horizontalLine.backgroundColor = [UIColor blackColor];
 [button addSubview:horizontalLine];
 objc_setAssociatedObject(button, "horizontalLine", horizontalLine, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
 }
 if (!verticalLine) {
 verticalLine = [[UIView alloc] initWithFrame:CGRectMake(lineWidth, 0, lineWidth, height)];
 verticalLine.backgroundColor = [UIColor blackColor];
 [button addSubview:verticalLine];
 objc_setAssociatedObject(button, "verticalLine", verticalLine, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
 }
 UIPanGestureRecognizer *panGestureRecognizer = [[UIPanGestureRecognizer alloc] initWithTarget:self action:@selector(handlePanXY:)];
 [button addGestureRecognizer:panGestureRecognizer];
 //        [button setBackgroundColor:[UIColor colorWithRed:selectedRed green:selectedGreen blue:selectedBlue alpha:1]];
 [button setBackgroundImage:[self imageWithColor:[UIColor colorWithRed:selectedRed green:selectedGreen blue:selectedBlue alpha:1.0*0.7]] forState:UIControlStateSelected];
 [button setBackgroundImage:[self imageWithColor:[UIColor colorWithRed:selectedRed green:selectedGreen blue:selectedBlue alpha:1.0]] forState:UIControlStateNormal];
 //button.alpha = 0.3;
 
 [self.padButtons addObject:button];
 
 myButton = [[CustomButton alloc] initWithButtonType:@"pad" X:x Y:y Width:width Height:height name:name path:path tag:tag selectedColor:[UIColor colorWithRed:selectedRed green:selectedGreen blue:selectedBlue alpha:1.0] lineInit:lineInit lineWidth:lineWidth];
 myButton.delegate = self;
 
 } else if ([buttonType isEqualToString:@"trigCounter"]) {
 button = [UIButton buttonWithType:UIButtonTypeSystem];
 [button addTarget:self action:@selector(buttonTouchDownCounter:event:)  forControlEvents:UIControlEventTouchDown];
 [button addTarget:self action:@selector(buttonTouchUpInsideCue:event:)  forControlEvents:UIControlEventTouchUpInside];
 [button setBackgroundColor:[UIColor colorWithRed:selectedRed green:selectedGreen blue:selectedBlue alpha:1.0]];
 
 myButton = [[CustomButton alloc] initWithButtonType:@"trigCounter" X:x Y:y Width:width Height:height name:name path:path tag:tag selectedColor:[UIColor colorWithRed:selectedRed green:selectedGreen blue:selectedBlue alpha:1.0] lineInit:lineInit lineWidth:lineWidth];
 myButton.delegate = self;
 }
 
 // 设置按钮的 frame
 button.frame = CGRectMake(x, y, width, height);
 if ([buttonType isEqualToString:@"trigCue"]) {
 [button setTitle:@"TrigCue" forState:UIControlStateNormal];
 } else {
 [button setTitle:name forState:UIControlStateNormal];
 }
 
 // Set adjustsFontSizeToFitWidth to true
 button.titleLabel.adjustsFontSizeToFitWidth = YES;
 
 UIFont *font = [UIFont fontWithName:@"HelveticaNeue-Bold" size:MIN(button.frame.size.width * 0.3, button.frame.size.height * 0.3)];
 
 // Set the adjusted font for the button's title label
 button.titleLabel.font = font;
 
 [button setTitleColor:[UIColor blackColor] forState:UIControlStateNormal];
 button.layer.cornerRadius = 5.0; // 圆角
 // Make sure to enable masksToBounds to apply the corner radius
 button.layer.masksToBounds = YES;
 button.tag = tag; // 设置按钮的标签
 button.multipleTouchEnabled = YES;
 
 
 // 添加按钮到选项卡视图中
 [existingContentView addSubview:button];
 
 [existingContentView addSubview:myButton];
 
 
 
 // 保存按钮名称和标签的对应关系
 [self.nameForButton setObject:name forKey:@(tag)];
 [self.pathForButton setObject:path forKey:@(tag)];
 
 
 //init
 if ([buttonType isEqualToString:@"trigCounter"]) {
 [self.delegate buttonCounterReset:path tag:tag];
 } else {
 [self.delegate buttonTappedWithPath:path value:0];
 }
 
 
 }
 
 
 
 - (void)buttonTouchUpInside:(UIButton *)sender event:(UIEvent *)event {
 // 处理普通按钮点击事件
 NSString *buttonName = [self.nameForButton objectForKey:@(sender.tag)];
 NSString *buttonPath = [self.pathForButton objectForKey:@(sender.tag)];
 
 NSLog(@"Button tapped Up with name: %@", buttonName);
 
 // 调用代理方法，将参数传递给代理对象
 [self.delegate buttonTappedWithPath:buttonPath value:0];
 //self.dspFaust->setParamValueDsp(self.currentDSP,[buttonPath UTF8String], 0);
 
 sender.alpha += 0.3;
 
 }
 
 - (void)buttonTouchDown:(UIButton *)sender event:(UIEvent *)event {
 // 处理普通按钮点击事件
 NSString *buttonName = [self.nameForButton objectForKey:@(sender.tag)];
 NSString *buttonPath = [self.pathForButton objectForKey:@(sender.tag)];
 
 NSLog(@"Button tapped Down with name: %@", buttonName);
 [self.delegate buttonTappedWithPath:buttonPath value:1];
 //self.dspFaust->setParamValueDsp(self.currentDSP,[buttonPath UTF8String], 1);
 
 sender.alpha -= 0.3;
 
 }
 
 - (void)buttonTouchDownCue:(UIButton *)sender event:(UIEvent *)event {
 // 处理普通按钮点击事件
 NSString *buttonName = [self.nameForButton objectForKey:@(sender.tag)];
 //    NSString *buttonPath = [self.pathForButton objectForKey:@(sender.tag)];
 NSLog(@"Button tapped Down for Cue with name: %@", buttonName);
 sender.alpha -= 0.3;
 
 [self.delegate buttonTappedCue];
 
 
 }
 
 - (void)buttonTouchDownCounter:(UIButton *)sender event:(UIEvent *)event {
 // 处理普通按钮点击事件
 NSString *buttonName = [self.nameForButton objectForKey:@(sender.tag)];
 NSString *buttonPath = [self.pathForButton objectForKey:@(sender.tag)];
 NSLog(@"Button tapped Down for Counter with name: %@", buttonName);
 sender.alpha -= 0.3;
 
 [self.delegate buttonTappedCounter:buttonPath tag:sender.tag];
 
 
 }
 
 
 - (void)buttonTouchUpInsideCue:(UIButton *)sender event:(UIEvent *)event {
 // 处理普通按钮点击事件
 NSString *buttonName = [self.nameForButton objectForKey:@(sender.tag)];
 NSLog(@"Button tapped Up for Cue/CustomCounter with name: %@", buttonName);
 sender.alpha += 0.3;
 
 }
 
 //- (void)buttonTouchUpInsideY:(UIButton *)sender event:(UIEvent *)event {
 //    // 处理普通按钮点击事件
 //    NSString *buttonName = [self.nameForButton objectForKey:@(sender.tag)];
 //    NSString *buttonPath = [self.pathForButton objectForKey:@(sender.tag)];
 //    
 //    // 获取按钮的触摸事件
 //    UITouch *touch = [[[event allTouches] allObjects] firstObject];
 //    // 获取触摸点位的坐标
 //    CGPoint touchPoint = [touch locationInView:sender];
 //
 //    // 计算normalised坐标
 //    CGFloat normalisedY = [self clampValue:1.0f - touchPoint.y / sender.frame.size.height min:0 max:1];
 //    // 输出触摸点位的x/y坐标
 //    NSLog(@"%@: Touch Up: Y = %f (Normalised：Y = %f)", buttonName, touchPoint.y, normalisedY);
 //    //self.dspFaust->setParamValueDsp(self.currentDSP,[buttonPath UTF8String], normalisedY);
 //    [self.delegate buttonTappedWithPath:buttonPath value:normalisedY];
 //    
 //    //sender.alpha += 0.3;
 //    sender.alpha = normalisedY;
 //    sender.alpha += 0.3;
 //
 //}
 //
 //
 //- (void)buttonTouchUpInsideX:(UIButton *)sender event:(UIEvent *)event {
 //    // 处理普通按钮点击事件
 //    NSString *buttonName = [self.nameForButton objectForKey:@(sender.tag)];
 //    NSString *buttonPath = [self.pathForButton objectForKey:@(sender.tag)];
 //    
 //    // 获取按钮的触摸事件
 //    UITouch *touch = [[[event allTouches] allObjects] firstObject];
 //    // 获取触摸点位的坐标
 //    CGPoint touchPoint = [touch locationInView:sender];
 //
 //    // 计算normalised坐标
 //    CGFloat normalisedX = [self clampValue:touchPoint.x / sender.frame.size.width min:0 max:1];
 //
 //    // 输出触摸点位的x/y坐标
 //    NSLog(@"%@: Touch Up: X = %f,(Normalised: X = %f)", buttonName, touchPoint.x, normalisedX);
 //    //self.dspFaust->setParamValueDsp(self.currentDSP,[buttonPath UTF8String], normalisedX);
 //    [self.delegate buttonTappedWithPath:buttonPath value:normalisedX];
 //
 //    //sender.alpha += 0.3;
 //    sender.alpha = normalisedX;
 //    sender.alpha += 0.3;
 //    
 //}
 //
 //- (void)buttonTouchDownY:(UIButton *)sender event:(UIEvent *)event {
 //    // 处理普通按钮点击事件
 //    NSString *buttonName = [self.nameForButton objectForKey:@(sender.tag)];
 //    NSString *buttonPath = [self.pathForButton objectForKey:@(sender.tag)];
 //    
 //    // 获取按钮的触摸事件
 //    UITouch *touch = [[[event allTouches] allObjects] firstObject];
 //    // 获取触摸点位的坐标
 //    CGPoint touchPoint = [touch locationInView:sender];
 //
 //    // 计算normalised坐标
 //    CGFloat normalisedY = [self clampValue:1.0f - touchPoint.y / sender.frame.size.height min:0 max:1];
 //    // 输出触摸点位的x/y坐标
 //    NSLog(@"%@: Touch Down: Y = %f (Normalised：Y = %f)", buttonName, touchPoint.y, normalisedY);
 //    //self.dspFaust->setParamValueDsp(self.currentDSP,[buttonPath UTF8String], normalisedY);
 //    [self.delegate buttonTappedWithPath:buttonPath value:normalisedY];
 //
 //    //sender.alpha -= 0.3;
 //    sender.alpha = normalisedY;
 //    sender.alpha += 0.3;
 //}
 //
 //
 //- (void)buttonTouchDownX:(UIButton *)sender event:(UIEvent *)event {
 //    // 处理普通按钮点击事件
 //    NSString *buttonName = [self.nameForButton objectForKey:@(sender.tag)];
 //    NSString *buttonPath = [self.pathForButton objectForKey:@(sender.tag)];
 //    
 //    // 获取按钮的触摸事件
 //    UITouch *touch = [[[event allTouches] allObjects] firstObject];
 //    // 获取触摸点位的坐标
 //    CGPoint touchPoint = [touch locationInView:sender];
 //
 //    // 计算normalised坐标
 //    CGFloat normalisedX = [self clampValue:touchPoint.x / sender.frame.size.width min:0 max:1];
 //
 //    // 输出触摸点位的x/y坐标
 //    NSLog(@"%@: Touch Down: X = %f,(Normalised: X = %f)", buttonName, touchPoint.x, normalisedX);
 //    //self.dspFaust->setParamValueDsp(self.currentDSP,[buttonPath UTF8String], normalisedX);
 //    [self.delegate buttonTappedWithPath:buttonPath value:normalisedX];
 //
 //    //sender.alpha -= 0.3;
 //    sender.alpha = normalisedX;
 //    sender.alpha += 0.3;
 //}
 //
 //- (void)buttonTouchDragInsideY:(UIButton *)sender event:(UIEvent *)event {
 //    // 处理普通按钮点击事件
 //    NSString *buttonName = [self.nameForButton objectForKey:@(sender.tag)];
 //    NSString *buttonPath = [self.pathForButton objectForKey:@(sender.tag)];
 //    
 //    // 获取按钮的触摸事件
 //    UITouch *touch = [[[event allTouches] allObjects] firstObject];
 //    // 获取触摸点位的坐标
 //    CGPoint touchPoint = [touch locationInView:sender];
 //
 //    // 计算normalised坐标
 //    CGFloat normalisedY = [self clampValue:1.0f - touchPoint.y / sender.frame.size.height min:0 max:1];
 //    // 输出触摸点位的x/y坐标
 //    NSLog(@"%@: Touch Drag Inside: Y = %f (Normalised：Y = %f)", buttonName, touchPoint.y, normalisedY);
 //    //self.dspFaust->setParamValueDsp(self.currentDSP,[buttonPath UTF8String], normalisedY);
 //    [self.delegate buttonTappedWithPath:buttonPath value:normalisedY];
 //
 //    sender.alpha = normalisedY;
 //    sender.alpha += 0.3;
 //}
 //
 //
 //- (void)buttonTouchDragInsideX:(UIButton *)sender event:(UIEvent *)event {
 //    // 处理普通按钮点击事件
 //    NSString *buttonName = [self.nameForButton objectForKey:@(sender.tag)];
 //    NSString *buttonPath = [self.pathForButton objectForKey:@(sender.tag)];
 //    
 //    // 获取按钮的触摸事件
 //    UITouch *touch = [[[event allTouches] allObjects] firstObject];
 //    // 获取触摸点位的坐标
 //    CGPoint touchPoint = [touch locationInView:sender];
 //
 //    // 计算normalised坐标
 //    CGFloat normalisedX = [self clampValue:touchPoint.x / sender.frame.size.width min:0 max:1];
 //
 //    // 输出触摸点位的x/y坐标
 //    NSLog(@"%@: Touch Drag Inside: X = %f,(Normalised: X = %f)", buttonName, touchPoint.x, normalisedX);
 //    
 //    //self.dspFaust->setParamValueDsp(self.currentDSP,[buttonPath UTF8String], normalisedX);
 //    [self.delegate buttonTappedWithPath:buttonPath value:normalisedX];
 //    
 //    sender.alpha = normalisedX;
 //    sender.alpha += 0.3;
 //
 //}
 
 - (void)buttonTouchDownXY:(UIButton *)sender event:(UIEvent *)event {
 // 处理普通按钮点击事件
 NSString *buttonName = [self.nameForButton objectForKey:@(sender.tag)];
 NSString *padButtonPath = [self.pathForButton objectForKey:@(sender.tag)];
 
 
 [self.delegate buttonTappedWithPath:padButtonPath value:1];
 
 //    NSString *padXPath = [NSString stringWithFormat:@"%@_X",padButtonPath];
 //    NSString *padYPath = [NSString stringWithFormat:@"%@_Y",padButtonPath];
 
 // 获取按钮的触摸事件
 //UITouch *touch = [[[event allTouches] allObjects] firstObject];
 // 获取触摸点位的坐标
 //CGPoint touchPoint = [touch locationInView:sender];
 
 //    // Get all touches associated with the event
 //    NSSet *touches = [event allTouches];
 //    
 //    // Iterate through each touch
 //    for (UITouch *touch in touches) {
 //        // Get the touch point
 //        CGPoint touchPoint = [touch locationInView:sender];
 //        
 //        // Perform actions based on the touch point
 //        // Example:
 //        //NSLog(@"%@: Touch Point: %@", buttonName, NSStringFromCGPoint(touchPoint));
 //        // 计算normalised坐标
 //        CGFloat normalisedX = [self clampValue:touchPoint.x / sender.frame.size.width min:0 max:1];
 //        CGFloat normalisedY = [self clampValue:1.0f - touchPoint.y / sender.frame.size.height min:0 max:1];
 //
 //        // 输出触摸点位的x/y坐标
 //        NSLog(@"%@: Touch Down: X = %f,(Normalised: X = %f)", buttonName, touchPoint.x, normalisedX);
 //        NSLog(@"%@: Touch Down: Y = %f,(Normalised: Y = %f)", buttonName, touchPoint.y, normalisedY);
 //        
 //        //self.dspFaust->setParamValueDsp(self.currentDSP,[buttonPath UTF8String], normalisedX);
 //        [self.delegate buttonTappedWithPath:padButtonPath value:1];
 //        [self.delegate buttonTappedWithPath:padXPath value:normalisedX];
 //        [self.delegate buttonTappedWithPath:padYPath value:normalisedY];
 //
 //        
 //        //sender.alpha -= 0.3;
 //        sender.alpha = normalisedX*normalisedY;
 //        sender.alpha += 0.3;
 //    }
 
 
 }
 
 //- (void)buttonTouchDragInsideXY:(UIButton *)sender event:(UIEvent *)event {
 //    // 处理普通按钮点击事件
 //    NSString *buttonName = [self.nameForButton objectForKey:@(sender.tag)];
 //    NSString *padButtonPath = [self.pathForButton objectForKey:@(sender.tag)];
 //    
 //    NSString *padXPath = [NSString stringWithFormat:@"%@_X",padButtonPath];
 //    NSString *padYPath = [NSString stringWithFormat:@"%@_Y",padButtonPath];
 //    
 //    // 获取按钮的触摸事件
 ////    UITouch *touch = [[[event allTouches] allObjects] firstObject];
 ////    // 获取触摸点位的坐标
 ////    CGPoint touchPoint = [touch locationInView:sender];
 //    
 //    // Get all touches associated with the event
 //    NSSet *touches = [event allTouches];
 //    
 //    // Iterate through each touch
 //    for (UITouch *touch in touches) {
 //        // Get the touch point
 //        CGPoint touchPoint = [touch locationInView:sender];
 //        
 //        // Perform actions based on the touch point
 //        // Example:
 //        // NSLog(@"%@: Touch Point: %@", buttonName, NSStringFromCGPoint(touchPoint));
 //        // 计算normalised坐标
 //        CGFloat normalisedX = [self clampValue:touchPoint.x / sender.frame.size.width min:0 max:1];
 //        CGFloat normalisedY = [self clampValue:1.0f - touchPoint.y / sender.frame.size.height min:0 max:1];
 //
 //        // 输出触摸点位的x/y坐标
 //        NSLog(@"%@: Touch Drag Inside: X = %f,(Normalised: X = %f)", buttonName, touchPoint.x, normalisedX);
 //        NSLog(@"%@: Touch Drag Inside: Y = %f,(Normalised: Y = %f)", buttonName, touchPoint.y, normalisedY);
 //        
 //        //self.dspFaust->setParamValueDsp(self.currentDSP,[buttonPath UTF8String], normalisedX);
 //        
 //        [self.delegate buttonTappedWithPath:padXPath value:normalisedX];
 //        [self.delegate buttonTappedWithPath:padYPath value:normalisedY];
 //
 //        //sender.alpha -= 0.3;
 //        sender.alpha = normalisedX*normalisedY;
 //        sender.alpha += 0.3;
 //    }
 //    
 //    
 //}
 
 - (void)buttonTouchUpInsideXY:(UIButton *)sender event:(UIEvent *)event {
 // 处理普通按钮点击事件
 NSString *buttonName = [self.nameForButton objectForKey:@(sender.tag)];
 NSString *padButtonPath = [self.pathForButton objectForKey:@(sender.tag)];
 
 sender.selected = NO;
 [self.delegate buttonTappedWithPath:padButtonPath value:0];
 //
 //    NSString *padXPath = [NSString stringWithFormat:@"%@_X",padButtonPath];
 //    NSString *padYPath = [NSString stringWithFormat:@"%@_Y",padButtonPath];
 //    
 ////    // 获取按钮的触摸事件
 ////    UITouch *touch = [[[event allTouches] allObjects] firstObject];
 ////    // 获取触摸点位的坐标
 ////    CGPoint touchPoint = [touch locationInView:sender];
 //    
 //    // Get all touches associated with the event
 //    NSSet *touches = [event allTouches];
 //    
 //    // Iterate through each touch
 //    for (UITouch *touch in touches) {
 //        // Get the touch point
 //        CGPoint touchPoint = [touch locationInView:sender];
 //        
 //        // Perform actions based on the touch point
 //        // Example:
 //        // NSLog(@"%@: Touch Point: %@", buttonName, NSStringFromCGPoint(touchPoint));
 //
 //        // 计算normalised坐标
 //        CGFloat normalisedX = [self clampValue:touchPoint.x / sender.frame.size.width min:0 max:1];
 //        CGFloat normalisedY = [self clampValue:1.0f - touchPoint.y / sender.frame.size.height min:0 max:1];
 //
 //        // 输出触摸点位的x/y坐标
 //        NSLog(@"%@: Touch Up Inside: X = %f,(Normalised: X = %f)", buttonName, touchPoint.x, normalisedX);
 //        NSLog(@"%@: Touch Up Inside: Y = %f,(Normalised: Y = %f)", buttonName, touchPoint.y, normalisedY);
 //        
 //        //self.dspFaust->setParamValueDsp(self.currentDSP,[buttonPath UTF8String], normalisedX);
 //        [self.delegate buttonTappedWithPath:padButtonPath value:0];
 //        [self.delegate buttonTappedWithPath:padXPath value:normalisedX];
 //        [self.delegate buttonTappedWithPath:padYPath value:normalisedY];
 //
 //        //sender.alpha -= 0.3;
 //        sender.alpha = normalisedX*normalisedY;
 //        sender.alpha += 0.3;
 //    }
 //    
 //    
 }
 
 // Handle pan gesture for each button
 - (void)handlePanX:(UIPanGestureRecognizer *)gestureRecognizer {
 
 UIButton *button = (UIButton *)gestureRecognizer.view;
 CGPoint touchPoint = [gestureRecognizer locationInView:button];
 // 处理普通按钮点击事件
 NSString *buttonName = [self.nameForButton objectForKey:@(button.tag)];
 NSString *sliderButtonPath = [self.pathForButton objectForKey:@(button.tag)];
 
 UIView *verticalLine = objc_getAssociatedObject(button, "verticalLine");
 
 if (gestureRecognizer.state == UIGestureRecognizerStateChanged) {
 
 // 计算normalised坐标
 CGFloat normalisedX = [self clampValue:touchPoint.x / button.frame.size.width min:0 max:1];
 
 // 输出触摸点位的x/y坐标
 //NSLog(@"%@: Touch Drag Inside: X = %f,(Normalised: X = %f)", buttonName, touchPoint.x, normalisedX);
 
 verticalLine.frame = CGRectMake(0, 0, touchPoint.x, button.bounds.size.height);
 //        self.verticalLines[button].frame = CGRectMake(touchPoint.x, 0, 4, button.bounds.size.height);
 
 [self.delegate buttonTappedWithPath:sliderButtonPath value:normalisedX];
 
 //sender.alpha -= 0.3;
 //        button.alpha = normalisedX;
 //        button.alpha += 0.3;
 
 }
 
 }
 
 // Handle pan gesture for each button
 - (void)handlePanY:(UIPanGestureRecognizer *)gestureRecognizer {
 
 UIButton *button = (UIButton *)gestureRecognizer.view;
 CGPoint touchPoint = [gestureRecognizer locationInView:button];
 // 处理普通按钮点击事件
 NSString *buttonName = [self.nameForButton objectForKey:@(button.tag)];
 NSString *sliderButtonPath = [self.pathForButton objectForKey:@(button.tag)];
 
 UIView *horizontalLine = objc_getAssociatedObject(button, "horizontalLine");
 
 // Determine if touch point is still inside button's bounds
 if (CGRectContainsPoint(button.bounds, touchPoint)) {
 
 if (gestureRecognizer.state == UIGestureRecognizerStateChanged) {
 
 // 计算normalised坐标
 CGFloat normalisedY = [self clampValue:1.0f - touchPoint.y / button.frame.size.height min:0 max:1];
 
 // 输出触摸点位的x/y坐标
 //NSLog(@"%@: Touch Drag Inside: Y = %f,(Normalised: Y = %f)", buttonName, touchPoint.y, normalisedY);
 
 
 // Update the positions of the lines
 horizontalLine.frame = CGRectMake(0,
 touchPoint.y, button.bounds.size.width, button.bounds.size.height-touchPoint.y);
 
 [self.delegate buttonTappedWithPath:sliderButtonPath value:normalisedY];
 
 //sender.alpha -= 0.3;
 //        button.alpha = normalisedY;
 //        button.alpha += 0.3;
 
 }
 }
 
 }
 
 // Handle pan gesture for each button
 - (void)handlePanXY:(UIPanGestureRecognizer *)gestureRecognizer {
 
 UIButton *button = (UIButton *)gestureRecognizer.view;
 CGPoint touchPoint = [gestureRecognizer locationInView:button];
 // 处理普通按钮点击事件
 NSString *buttonName = [self.nameForButton objectForKey:@(button.tag)];
 NSString *padButtonPath = [self.pathForButton objectForKey:@(button.tag)];
 
 
 // Get or create the horizontal and vertical lines associated with this button
 UIView *horizontalLine = objc_getAssociatedObject(button, "horizontalLine");
 UIView *verticalLine = objc_getAssociatedObject(button, "verticalLine");
 
 // Determine if touch point is still inside button's bounds
 if (CGRectContainsPoint(button.bounds, touchPoint)) {
 
 if (gestureRecognizer.state == UIGestureRecognizerStateChanged) {
 
 button.selected = YES;
 [self.delegate buttonTappedWithPath:padButtonPath value:1];
 
 NSString *padXPath = [NSString stringWithFormat:@"%@_X",padButtonPath];
 NSString *padYPath = [NSString stringWithFormat:@"%@_Y",padButtonPath];
 
 // 计算normalised坐标
 CGFloat normalisedX = [self clampValue:touchPoint.x / button.frame.size.width min:0 max:1];
 CGFloat normalisedY = [self clampValue:1.0f - touchPoint.y / button.frame.size.height min:0 max:1];
 
 // 输出触摸点位的x/y坐标
 //NSLog(@"%@: Touch Drag Inside: X = %f,(Normalised: X = %f)", buttonName, touchPoint.x, normalisedX);
 //NSLog(@"%@: Touch Drag Inside: Y = %f,(Normalised: Y = %f)", buttonName, touchPoint.y, normalisedY);
 
 
 // Update the positions of the lines
 horizontalLine.frame = CGRectMake(0, touchPoint.y, button.bounds.size.width, lineWidth);
 verticalLine.frame = CGRectMake(touchPoint.x, 0, lineWidth, button.bounds.size.height);
 
 [self.delegate buttonTappedWithPath:padXPath value:normalisedX];
 [self.delegate buttonTappedWithPath:padYPath value:normalisedY];
 
 //sender.alpha -= 0.3;
 //        button.alpha = normalisedX*normalisedY;
 //        button.alpha += 0.3;
 
 } else if (gestureRecognizer.state == UIGestureRecognizerStateEnded) {
 
 button.selected = NO;
 // Trigger action for Touch Up Inside event
 [self.delegate buttonTappedWithPath:padButtonPath value:0];
 
 } else if (gestureRecognizer.state == UIGestureRecognizerStateBegan) {
 
 //button.selected = YES;
 // Trigger action for Touch Down Inside event
 // [self.delegate buttonTappedWithPath:padButtonPath value:1];
 
 }
 
 } else {
 button.selected = NO;
 // Trigger action for Touch Up Inside event
 [self.delegate buttonTappedWithPath:padButtonPath value:0];
 }
 
 }
 
 
 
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
 
 
 - (void)toggleButtonTapped:(UIButton *)sender {
 sender.selected = !sender.selected;
 // 获取按钮名称
 NSString *buttonName = [self.nameForButton objectForKey:@(sender.tag)];
 NSString *buttonPath = [self.pathForButton objectForKey:@(sender.tag)];
 
 if (sender.isSelected) {
 NSLog(@"Toggled button isSelected with name: %@", buttonName);
 //self.dspFaust->setParamValueDsp(self.currentDSP,[buttonPath UTF8String], 1);
 [self.delegate buttonTappedWithPath:buttonPath value:1];
 } else {
 NSLog(@"Toggled button isNotSelected with name: %@", buttonName);
 //self.dspFaust->setParamValueDsp(self.currentDSP,[buttonPath UTF8String], 0);
 [self.delegate buttonTappedWithPath:buttonPath value:0];
 }
 
 }
 
 
 */


@end

