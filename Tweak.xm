#import <UIKit/UIKit.h>
#import <QuartzCore/QuartzCore.h>

static NSArray<UIColor *> *CodaPalette(NSUInteger index) {
    static NSArray<NSArray<UIColor *> *> *palettes;
    static dispatch_once_t onceToken;
    dispatch_once(&onceToken, ^{
        palettes = @[
            @[
                [UIColor colorWithRed:0.92 green:0.29 blue:0.35 alpha:1.0],
                [UIColor colorWithRed:0.98 green:0.59 blue:0.34 alpha:1.0],
                [UIColor colorWithRed:0.37 green:0.35 blue:0.79 alpha:1.0],
                [UIColor colorWithRed:0.27 green:0.67 blue:0.75 alpha:1.0]
            ],
            @[
                [UIColor colorWithRed:0.28 green:0.39 blue:0.84 alpha:1.0],
                [UIColor colorWithRed:0.20 green:0.67 blue:0.79 alpha:1.0],
                [UIColor colorWithRed:0.73 green:0.34 blue:0.69 alpha:1.0],
                [UIColor colorWithRed:0.96 green:0.53 blue:0.39 alpha:1.0]
            ],
            @[
                [UIColor colorWithRed:0.91 green:0.30 blue:0.36 alpha:1.0],
                [UIColor colorWithRed:0.62 green:0.34 blue:0.78 alpha:1.0],
                [UIColor colorWithRed:0.96 green:0.61 blue:0.30 alpha:1.0],
                [UIColor colorWithRed:0.27 green:0.43 blue:0.81 alpha:1.0]
            ]
        ];
    });
    return palettes[index % palettes.count];
}

@interface CodaFluidCanvas : UIView
@property (nonatomic, strong) CAGradientLayer *backdrop;
@property (nonatomic, copy) NSArray<CALayer *> *clouds;
@property (nonatomic) NSUInteger paletteIndex;
@end

@implementation CodaFluidCanvas

- (instancetype)initWithFrame:(CGRect)frame {
    self = [super initWithFrame:frame];
    if (!self) return nil;

    self.backgroundColor = UIColor.clearColor;
    self.userInteractionEnabled = NO;
    self.accessibilityElementsHidden = YES;
    self.opaque = NO;

    _backdrop = [CAGradientLayer layer];
    _backdrop.startPoint = CGPointMake(0.08, 0.02);
    _backdrop.endPoint = CGPointMake(0.92, 0.98);
    _backdrop.opacity = self.traitCollection.userInterfaceStyle == UIUserInterfaceStyleDark ? 0.23 : 0.12;
    [self.layer addSublayer:_backdrop];

    NSMutableArray<CALayer *> *clouds = [NSMutableArray arrayWithCapacity:4];
    for (NSUInteger index = 0; index < 4; index++) {
        CALayer *cloud = [CALayer layer];
        cloud.opacity = index == 2 ? 0.045 : 0.065;
        cloud.shadowOffset = CGSizeZero;
        [self.layer addSublayer:cloud];
        [clouds addObject:cloud];
    }
    _clouds = clouds;
    _paletteIndex = 0;
    [self updatePalette];
    return self;
}

- (void)didMoveToWindow {
    [super didMoveToWindow];
    [self updateMotion];
}

- (void)traitCollectionDidChange:(UITraitCollection *)previousTraitCollection {
    [super traitCollectionDidChange:previousTraitCollection];
    if (previousTraitCollection.userInterfaceStyle != self.traitCollection.userInterfaceStyle) {
        self.backdrop.opacity = self.traitCollection.userInterfaceStyle == UIUserInterfaceStyleDark ? 0.23 : 0.12;
    }
}

- (void)layoutSubviews {
    [super layoutSubviews];
    self.backdrop.frame = self.bounds;

    CGFloat width = CGRectGetWidth(self.bounds);
    CGFloat height = CGRectGetHeight(self.bounds);
    if (width <= 0 || height <= 0) return;

    NSArray<NSValue *> *fractions = @[
        [NSValue valueWithCGRect:CGRectMake(-0.15, 0.10, 0.88, 0.30)],
        [NSValue valueWithCGRect:CGRectMake(0.20, 0.31, 0.92, 0.32)],
        [NSValue valueWithCGRect:CGRectMake(0.52, 0.15, 0.57, 0.22)],
        [NSValue valueWithCGRect:CGRectMake(0.14, 0.56, 1.04, 0.24)]
    ];

    [self.clouds enumerateObjectsUsingBlock:^(CALayer *cloud, NSUInteger index, BOOL *stop) {
        CGRect fraction = fractions[index].CGRectValue;
        CGRect frame = CGRectMake(fraction.origin.x * width,
                                  fraction.origin.y * height,
                                  fraction.size.width * width,
                                  fraction.size.height * height);
        cloud.bounds = CGRectMake(0, 0, CGRectGetWidth(frame), CGRectGetHeight(frame));
        cloud.position = CGPointMake(CGRectGetMidX(frame), CGRectGetMidY(frame));
        cloud.cornerRadius = MAX(CGRectGetWidth(frame), CGRectGetHeight(frame)) * 0.5;
        cloud.shadowRadius = MIN(width, height) * (index == 2 ? 0.065 : 0.085);
        cloud.shadowPath = [UIBezierPath bezierPathWithOvalInRect:cloud.bounds].CGPath;
    }];
    [self updateMotion];
}

- (void)setPaletteIndex:(NSUInteger)paletteIndex {
    if (_paletteIndex == paletteIndex) return;
    _paletteIndex = paletteIndex;
    [self updatePalette];
}

- (void)updatePalette {
    NSArray<UIColor *> *palette = CodaPalette(self.paletteIndex);
    NSMutableArray *colors = [NSMutableArray arrayWithCapacity:palette.count];
    [palette enumerateObjectsUsingBlock:^(UIColor *color, NSUInteger index, BOOL *stop) {
        [colors addObject:(id)color.CGColor];
    }];
    self.backdrop.colors = colors;

    [self.clouds enumerateObjectsUsingBlock:^(CALayer *cloud, NSUInteger index, BOOL *stop) {
        UIColor *color = palette[(index * 2 + self.paletteIndex) % palette.count];
        cloud.backgroundColor = color.CGColor;
        cloud.shadowColor = color.CGColor;
        cloud.shadowOpacity = 0.52;
    }];
}

- (void)updateMotion {
    BOOL reduceMotion = UIAccessibilityIsReduceMotionEnabled();
    [self.clouds enumerateObjectsUsingBlock:^(CALayer *cloud, NSUInteger index, BOOL *stop) {
        if (reduceMotion || self.window == nil) {
            [cloud removeAnimationForKey:@"coda.flow.x"];
            [cloud removeAnimationForKey:@"coda.flow.y"];
            return;
        }
        if (![cloud animationForKey:@"coda.flow.x"]) {
            CGFloat width = CGRectGetWidth(self.bounds);
            CABasicAnimation *drift = [CABasicAnimation animationWithKeyPath:@"position.x"];
            drift.fromValue = @(cloud.position.x);
            drift.toValue = @(cloud.position.x + (index % 2 == 0 ? 1 : -1) * width * 0.12);
            drift.duration = 8.0 + index * 0.9;
            drift.autoreverses = YES;
            drift.repeatCount = HUGE_VALF;
            drift.timingFunction = [CAMediaTimingFunction functionWithName:kCAMediaTimingFunctionEaseInEaseOut];
            [cloud addAnimation:drift forKey:@"coda.flow.x"];
        }
        if (![cloud animationForKey:@"coda.flow.y"]) {
            CGFloat height = CGRectGetHeight(self.bounds);
            CABasicAnimation *drift = [CABasicAnimation animationWithKeyPath:@"position.y"];
            drift.fromValue = @(cloud.position.y);
            drift.toValue = @(cloud.position.y + (index % 2 == 0 ? -1 : 1) * height * 0.07);
            drift.duration = 7.0 + index * 1.1;
            drift.autoreverses = YES;
            drift.repeatCount = HUGE_VALF;
            drift.timingFunction = [CAMediaTimingFunction functionWithName:kCAMediaTimingFunctionEaseInEaseOut];
            [cloud addAnimation:drift forKey:@"coda.flow.y"];
        }
    }];
}

@end

@interface CodaNavigationButton : UIButton
@property (nonatomic, strong) UIImageView *symbolView;
@property (nonatomic, strong) UILabel *caption;
@end

@implementation CodaNavigationButton
@end

@interface CodaNavigationBar : UIView
@property (nonatomic, weak) UITabBarController *tabs;
@property (nonatomic, strong) UIVisualEffectView *glass;
@property (nonatomic, strong) UIView *selectionPill;
@property (nonatomic, copy) NSArray<CodaNavigationButton *> *buttons;
@property (nonatomic) NSUInteger selectedItem;
@property (nonatomic) NSInteger lastNativeIndex;
- (void)selectItem:(NSUInteger)index;
- (void)syncFromNativeIndex:(NSUInteger)index;
@end

@implementation CodaNavigationBar

- (instancetype)initWithFrame:(CGRect)frame {
    self = [super initWithFrame:frame];
    if (!self) return nil;

    self.backgroundColor = UIColor.clearColor;
    self.accessibilityIdentifier = @"CodaFluidPages.navigation";

    UIBlurEffect *blur = [UIBlurEffect effectWithStyle:UIBlurEffectStyleSystemUltraThinMaterial];
    BOOL reduceTransparency = UIAccessibilityIsReduceTransparencyEnabled();
    _glass = [[UIVisualEffectView alloc] initWithEffect:reduceTransparency ? nil : blur];
    _glass.contentView.backgroundColor = reduceTransparency
        ? [UIColor.systemBackgroundColor colorWithAlphaComponent:0.94]
        : UIColor.clearColor;
    _glass.clipsToBounds = YES;
    _glass.layer.cornerRadius = 32;
    _glass.layer.cornerCurve = kCACornerCurveContinuous;
    _glass.layer.borderWidth = 0.7;
    _glass.layer.borderColor = [UIColor.whiteColor colorWithAlphaComponent:0.32].CGColor;
    [self addSubview:_glass];

    _selectionPill = [[UIView alloc] initWithFrame:CGRectZero];
    _selectionPill.backgroundColor = [UIColor.whiteColor colorWithAlphaComponent:0.20];
    _selectionPill.layer.cornerRadius = 27;
    _selectionPill.layer.cornerCurve = kCACornerCurveContinuous;
    _selectionPill.layer.borderWidth = 0.6;
    _selectionPill.layer.borderColor = [UIColor.whiteColor colorWithAlphaComponent:0.26].CGColor;
    [_glass.contentView addSubview:_selectionPill];

    BOOL chinese = [NSLocale.preferredLanguages.firstObject hasPrefix:@"zh"];
    NSArray<NSString *> *titles = chinese
        ? @[@"推荐", @"探索", @"搜索", @"音乐库", @"我的"]
        : @[@"Home", @"Explore", @"Search", @"Library", @"Me"];
    NSArray<NSString *> *symbols = @[@"house.fill", @"safari.fill", @"magnifyingglass",
                                     @"books.vertical.fill", @"person.crop.circle.fill"];
    NSMutableArray<CodaNavigationButton *> *buttons = [NSMutableArray arrayWithCapacity:titles.count];
    for (NSUInteger index = 0; index < titles.count; index++) {
        CodaNavigationButton *button = [CodaNavigationButton buttonWithType:UIButtonTypeCustom];
        button.tag = index;
        button.accessibilityLabel = titles[index];
        button.symbolView = [[UIImageView alloc] initWithImage:
                             [UIImage systemImageNamed:symbols[index]
                                 withConfiguration:[UIImageSymbolConfiguration
                                     configurationWithPointSize:21 weight:UIImageSymbolWeightSemibold]]];
        button.symbolView.contentMode = UIViewContentModeScaleAspectFit;
        button.caption = [[UILabel alloc] initWithFrame:CGRectZero];
        button.caption.text = titles[index];
        button.caption.font = [UIFont systemFontOfSize:10 weight:UIFontWeightSemibold];
        button.caption.textAlignment = NSTextAlignmentCenter;
        UIStackView *stack = [[UIStackView alloc] initWithArrangedSubviews:
                              @[button.symbolView, button.caption]];
        stack.axis = UILayoutConstraintAxisVertical;
        stack.alignment = UIStackViewAlignmentCenter;
        stack.spacing = 2;
        stack.userInteractionEnabled = NO;
        [button addSubview:stack];
        stack.translatesAutoresizingMaskIntoConstraints = NO;
        [NSLayoutConstraint activateConstraints:@[
            [stack.centerXAnchor constraintEqualToAnchor:button.centerXAnchor],
            [stack.centerYAnchor constraintEqualToAnchor:button.centerYAnchor],
            [stack.widthAnchor constraintLessThanOrEqualToAnchor:button.widthAnchor],
            [stack.heightAnchor constraintLessThanOrEqualToAnchor:button.heightAnchor]
        ]];
        [button addTarget:self action:@selector(buttonPressed:) forControlEvents:UIControlEventTouchUpInside];
        [_glass.contentView addSubview:button];
        [buttons addObject:button];
    }
    _buttons = buttons;
    _selectedItem = 0;
    _lastNativeIndex = -1;
    [self updateButtonAppearance];
    return self;
}

- (void)layoutSubviews {
    [super layoutSubviews];
    self.glass.frame = self.bounds;

    CGFloat itemWidth = CGRectGetWidth(self.bounds) / MAX(self.buttons.count, 1);
    [self.buttons enumerateObjectsUsingBlock:^(CodaNavigationButton *button, NSUInteger index, BOOL *stop) {
        button.frame = CGRectMake(index * itemWidth, 0, itemWidth, CGRectGetHeight(self.bounds));
    }];

    CGRect pillFrame = CGRectMake(self.selectedItem * itemWidth + 4, 4,
                                  MAX(0, itemWidth - 8), MAX(0, CGRectGetHeight(self.bounds) - 8));
    if (CGRectIsEmpty(self.selectionPill.frame)) {
        self.selectionPill.frame = pillFrame;
    } else if (!CGRectEqualToRect(self.selectionPill.frame, pillFrame)) {
        NSTimeInterval duration = UIAccessibilityIsReduceMotionEnabled() ? 0.15 : 0.35;
        [UIView animateWithDuration:duration delay:0
             usingSpringWithDamping:0.82 initialSpringVelocity:0
                            options:UIViewAnimationOptionBeginFromCurrentState
                         animations:^{ self.selectionPill.frame = pillFrame; }
                         completion:nil];
    }
}

- (void)buttonPressed:(CodaNavigationButton *)button {
    [self selectItem:button.tag];
}

- (void)selectItem:(NSUInteger)index {
    if (index >= self.buttons.count) return;
    self.selectedItem = index;
    [self updateButtonAppearance];
    [self setNeedsLayout];

    NSUInteger nativeIndex = index == 0 ? 0 : (index <= 2 ? 1 : 2);
    if (self.tabs && self.tabs.selectedIndex != nativeIndex) {
        self.tabs.selectedIndex = nativeIndex;
    }
    [self syncFromNativeIndex:nativeIndex];
    self.selectedItem = index;
    [self updateButtonAppearance];
    [self setNeedsLayout];
}

- (void)syncFromNativeIndex:(NSUInteger)index {
    if (self.lastNativeIndex == (NSInteger)index) return;
    self.lastNativeIndex = (NSInteger)index;
    NSUInteger selected = index == 0 ? 0 : (index == 1 ? 1 : 3);
    self.selectedItem = selected;
    [self updateButtonAppearance];
    [self setNeedsLayout];
}

- (void)updateButtonAppearance {
    [self.buttons enumerateObjectsUsingBlock:^(CodaNavigationButton *button, NSUInteger index, BOOL *stop) {
        BOOL selected = index == self.selectedItem;
        UIColor *color = selected ? UIColor.systemRedColor : [UIColor.labelColor colorWithAlphaComponent:0.78];
        button.symbolView.tintColor = color;
        button.caption.textColor = color;
        button.accessibilityTraits = selected ? UIAccessibilityTraitSelected : UIAccessibilityTraitButton;
    }];
}

@end

static CodaFluidCanvas *CodaFindCanvas(UIView *view) {
    if (!view) return nil;
    if ([view isKindOfClass:CodaFluidCanvas.class]) return (CodaFluidCanvas *)view;
    for (UIView *child in view.subviews) {
        CodaFluidCanvas *canvas = CodaFindCanvas(child);
        if (canvas) return canvas;
    }
    return nil;
}

static CodaNavigationBar *CodaFindNavigationBar(UIView *view) {
    if (!view) return nil;
    if ([view isKindOfClass:CodaNavigationBar.class]) return (CodaNavigationBar *)view;
    for (UIView *child in view.subviews) {
        CodaNavigationBar *bar = CodaFindNavigationBar(child);
        if (bar) return bar;
    }
    return nil;
}

static UITabBarController *CodaFindTabBarController(UIViewController *controller) {
    if (!controller) return nil;
    if ([controller isKindOfClass:UITabBarController.class]) return (UITabBarController *)controller;
    for (UIViewController *child in controller.childViewControllers) {
        UITabBarController *tabs = CodaFindTabBarController(child);
        if (tabs) return tabs;
    }
    return nil;
}

static void CodaApplyPagePalette(UIViewController *controller, NSUInteger index) {
    UIViewController *root = controller.view.window.rootViewController;
    CodaFluidCanvas *canvas = CodaFindCanvas(root.view);
    if (canvas) canvas.paletteIndex = index;
}

static void CodaInstallNavigationBar(UIViewController *root) {
    if (!root || CGRectGetWidth(root.view.bounds) < 280) return;
    UITabBarController *tabs = CodaFindTabBarController(root);
    if (!tabs || CGRectGetWidth(root.view.bounds) >= 760) return;

    CodaNavigationBar *bar = CodaFindNavigationBar(root.view);
    if (!bar) {
        bar = [[CodaNavigationBar alloc] initWithFrame:CGRectZero];
        [root.view addSubview:bar];
    }
    bar.tabs = tabs;

    CGFloat bottomInset = root.view.safeAreaInsets.bottom;
    CGFloat width = MIN(CGRectGetWidth(root.view.bounds) - 24, 520);
    CGFloat height = 64;
    bar.frame = CGRectMake((CGRectGetWidth(root.view.bounds) - width) * 0.5,
                           CGRectGetHeight(root.view.bounds) - bottomInset - height - 6,
                           width, height);
    [root.view bringSubviewToFront:bar];
}

static void CodaInstallOnWindow(UIWindow *window) {
    UIViewController *root = window.rootViewController;
    if (!root) return;

    UIView *view = root.view;
    CodaFluidCanvas *canvas = CodaFindCanvas(view);
    if (!canvas) {
        canvas = [[CodaFluidCanvas alloc] initWithFrame:view.bounds];
        [view addSubview:canvas];
        NSLog(@"[CodaFluidPages] attached fluid canvas to %@", NSStringFromClass(root.class));
    }

    // SwiftUI can paint an opaque page background, so keep the noninteractive artwork above it.
    canvas.frame = view.bounds;
    [view bringSubviewToFront:canvas];
    view.backgroundColor = UIColor.clearColor;
    CodaInstallNavigationBar(root);
}

%group CodaFluidPages

%hook UIWindow

- (void)setRootViewController:(UIViewController *)rootViewController {
    %orig;
    dispatch_async(dispatch_get_main_queue(), ^{
        CodaInstallOnWindow(self);
    });
}

- (void)makeKeyAndVisible {
    %orig;
    dispatch_async(dispatch_get_main_queue(), ^{
        CodaInstallOnWindow(self);
    });
}

%end

%hook UIViewController

- (void)viewDidLayoutSubviews {
    %orig;

    UIWindow *window = self.view.window;
    if (!window || window.rootViewController != self) return;
    CodaInstallOnWindow(window);
}

%end

%hook UITabBarController

- (void)viewDidLayoutSubviews {
    %orig;
    NSUInteger index = MIN(self.selectedIndex, 2);
    UIViewController *selected = self.selectedViewController;
    if (selected) CodaApplyPagePalette(selected, index);
    CodaInstallNavigationBar(self.view.window.rootViewController);
    CodaNavigationBar *bar = CodaFindNavigationBar(self.view.window.rootViewController.view);
    [bar syncFromNativeIndex:index];
}

- (void)setSelectedIndex:(NSUInteger)selectedIndex {
    %orig;
    NSUInteger index = MIN(selectedIndex, 2);
    UIViewController *selected = self.selectedViewController;
    if (selected) CodaApplyPagePalette(selected, index);
    CodaNavigationBar *bar = CodaFindNavigationBar(self.view.window.rootViewController.view);
    [bar syncFromNativeIndex:index];
}

%end

%end

%ctor {
    @autoreleasepool {
        NSString *bundleID = NSBundle.mainBundle.bundleIdentifier;
        if ([bundleID isEqualToString:@"wow.caicai.coda"]
            || [bundleID isEqualToString:@"wow.caicai.coda.dev"]
            || [bundleID isEqualToString:@"wow.caicai.coda.dev2"]) {
            NSLog(@"[CodaFluidPages] injected into %@", bundleID);
            %init(CodaFluidPages);
        }
    }
}
