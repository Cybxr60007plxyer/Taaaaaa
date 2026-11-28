#import "SGTheme3DOverlay.h"
#import <QuartzCore/QuartzCore.h>

static NSString *const kSGThemeOverlayLayerKey = @"com.spotifyglass.taurus.theme3d.layer";
static const NSInteger kSGThemeOverlayHostViewTag = 93041;

@interface SGThemeConfig : NSObject
@property (nonatomic, copy) NSString *name;
@property (nonatomic, strong) UIColor *tintA;
@property (nonatomic, strong) UIColor *tintB;
@property (nonatomic, strong) UIColor *tintC;
@property (nonatomic, assign) CGFloat birthRate;
@property (nonatomic, assign) CGFloat velocity;
@property (nonatomic, assign) CGFloat yAcceleration;
@property (nonatomic, assign) CGFloat spin;
@property (nonatomic, assign) CGFloat scale;
@property (nonatomic, assign) CGFloat scaleRange;
@property (nonatomic, copy) CAEmitterLayerRenderMode renderMode;
@end

@implementation SGThemeConfig
@end

@interface SGPassThroughOverlayView : UIView
@property (nonatomic, strong) CAEmitterLayer *emitterLayer;
@end

@implementation SGPassThroughOverlayView

- (instancetype)initWithFrame:(CGRect)frame {
    self = [super initWithFrame:frame];
    if (self) {
        self.tag = kSGThemeOverlayHostViewTag;
        self.backgroundColor = [UIColor clearColor];
        self.opaque = NO;
        self.userInteractionEnabled = NO;
        self.autoresizingMask = UIViewAutoresizingFlexibleWidth | UIViewAutoresizingFlexibleHeight;
    }
    return self;
}

- (BOOL)pointInside:(CGPoint)point withEvent:(UIEvent *)event {
    return NO;
}

- (void)layoutSubviews {
    [super layoutSubviews];
    if (self.emitterLayer && !CGRectIsEmpty(self.bounds)) {
        self.emitterLayer.frame = self.bounds;
        self.emitterLayer.emitterPosition = CGPointMake(CGRectGetMidX(self.bounds), self.bounds.size.height * 0.2);
        self.emitterLayer.emitterSize = CGSizeMake(self.bounds.size.width, self.bounds.size.height * 0.45);
    }
}

@end

@implementation SGTheme3DOverlay

+ (void)sg_runOnMain:(dispatch_block_t)block {
    if (!block) return;
    if ([NSThread isMainThread]) {
        block();
    } else {
        dispatch_async(dispatch_get_main_queue(), block);
    }
}

+ (nullable UIWindow *)activeHostWindowFromView:(nullable UIView *)hostView {
    if ([hostView isKindOfClass:[UIWindow class]]) {
        UIWindow *win = (UIWindow *)hostView;
        if (!win.isHidden && win.alpha > 0.01) {
            return win;
        }
    } else if (hostView.window && !hostView.window.isHidden && hostView.window.alpha > 0.01) {
        return hostView.window;
    }

    UIWindow *fallback = nil;
    for (UIScene *scene in [UIApplication sharedApplication].connectedScenes) {
        if (![scene isKindOfClass:[UIWindowScene class]]) continue;
        UIWindowScene *windowScene = (UIWindowScene *)scene;
        BOOL isActive = (windowScene.activationState == UISceneActivationStateForegroundActive);

        for (UIWindow *win in windowScene.windows) {
            if (![win isKindOfClass:[UIWindow class]] || win.isHidden || win.alpha <= 0.01) continue;
            if (win.tag == kSGThemeOverlayHostViewTag) continue;
            if (isActive && win.isKeyWindow) {
                return win;
            }
            if (!fallback) {
                fallback = win;
            }
        }
    }

    if (fallback) return fallback;

    UIWindow *keyWin = [UIApplication sharedApplication].keyWindow;
    if (keyWin && !keyWin.isHidden && keyWin.alpha > 0.01) {
        return keyWin;
    }

    return [UIApplication sharedApplication].windows.firstObject;
}

+ (UIImage *)sharedParticleImage {
    static UIImage *cachedImage = nil;
    static dispatch_once_t onceToken;
    dispatch_once(&onceToken, ^{
        CGFloat radius = 18.0;
        CGSize size = CGSizeMake(radius * 2.0, radius * 2.0);

        UIGraphicsBeginImageContextWithOptions(size, NO, 0.0);
        CGContextRef ctx = UIGraphicsGetCurrentContext();
        CGColorSpaceRef space = CGColorSpaceCreateDeviceRGB();

        if (ctx && space) {
            NSArray *colors = @[
                (__bridge id)[UIColor colorWithWhite:1.0 alpha:1.0].CGColor,
                (__bridge id)[UIColor colorWithWhite:1.0 alpha:0.70].CGColor,
                (__bridge id)[UIColor colorWithWhite:1.0 alpha:0.0].CGColor
            ];
            CGFloat locations[3] = {0.0, 0.50, 1.0};
            CGGradientRef grad = CGGradientCreateWithColors(space, (__bridge CFArrayRef)colors, locations);
            if (grad) {
                CGPoint center = CGPointMake(radius, radius);
                CGContextDrawRadialGradient(ctx, grad, center, 0.0, center, radius, kCGGradientDrawsAfterEndLocation);
                CGGradientRelease(grad);
            }
            cachedImage = UIGraphicsGetImageFromCurrentImageContext();
        }

        if (space) {
            CGColorSpaceRelease(space);
        }
        UIGraphicsEndImageContext();
    });
    return cachedImage;
}

+ (NSArray<SGThemeConfig *> *)allConfigs {
    static NSArray<SGThemeConfig *> *configs;
    static dispatch_once_t onceToken;
    dispatch_once(&onceToken, ^{
        NSArray<NSArray *> *specs = @[
            @[@"Christmas", [UIColor whiteColor], [UIColor systemRedColor], [UIColor systemYellowColor], @22.0, @55.0, @40.0, @1.4, @0.38, @0.16, kCAEmitterLayerAdditive],
            @[@"Cyberpunk", [UIColor systemCyanColor], [UIColor systemPinkColor], [UIColor systemPurpleColor], @24.0, @85.0, @-55.0, @2.2, @0.34, @0.14, kCAEmitterLayerAdditive],
            @[@"Deep Space", [UIColor whiteColor], [UIColor systemBlueColor], [UIColor systemIndigoColor], @22.0, @35.0, @0.0, @0.6, @0.32, @0.14, kCAEmitterLayerAdditive],
            @[@"Midnight Rain", [UIColor systemTealColor], [UIColor systemBlueColor], [UIColor lightGrayColor], @36.0, @260.0, @420.0, @0.1, @0.28, @0.08, kCAEmitterLayerUnordered],
            @[@"Autumn Maple", [UIColor systemOrangeColor], [UIColor systemRedColor], [UIColor systemYellowColor], @20.0, @55.0, @45.0, @2.5, @0.40, @0.16, kCAEmitterLayerUnordered],
            @[@"Sakura Spring", [UIColor systemPinkColor], [UIColor colorWithRed:1.0 green:0.75 blue:0.85 alpha:1.0], [UIColor whiteColor], @20.0, @45.0, @25.0, @2.0, @0.36, @0.14, kCAEmitterLayerUnordered],
            @[@"Ocean Abyss", [UIColor systemTealColor], [UIColor systemCyanColor], [UIColor systemBlueColor], @20.0, @55.0, @-45.0, @0.8, @0.36, @0.14, kCAEmitterLayerAdditive],
            @[@"Volcanic Ember", [UIColor systemOrangeColor], [UIColor systemRedColor], [UIColor systemYellowColor], @24.0, @95.0, @-110.0, @1.8, @0.34, @0.14, kCAEmitterLayerAdditive],
            @[@"Arctic Aurora", [UIColor systemGreenColor], [UIColor systemTealColor], [UIColor systemPurpleColor], @18.0, @35.0, @-15.0, @0.5, @0.44, @0.18, kCAEmitterLayerAdditive],
            @[@"Synthwave Sunset", [UIColor systemPinkColor], [UIColor systemOrangeColor], [UIColor systemPurpleColor], @20.0, @50.0, @-20.0, @1.1, @0.38, @0.16, kCAEmitterLayerAdditive],
            @[@"Monochrome Noir", [UIColor whiteColor], [UIColor lightGrayColor], [UIColor darkGrayColor], @18.0, @40.0, @30.0, @1.0, @0.34, @0.14, kCAEmitterLayerUnordered],
            @[@"Halloween Night", [UIColor systemOrangeColor], [UIColor systemPurpleColor], [UIColor systemYellowColor], @20.0, @60.0, @-25.0, @2.8, @0.36, @0.16, kCAEmitterLayerAdditive],
            @[@"Golden Hour", [UIColor systemYellowColor], [UIColor systemOrangeColor], [UIColor whiteColor], @18.0, @35.0, @-18.0, @0.9, @0.38, @0.16, kCAEmitterLayerAdditive],
            @[@"Emerald Forest", [UIColor systemGreenColor], [UIColor systemMintColor], [UIColor systemYellowColor], @20.0, @40.0, @-22.0, @1.2, @0.34, @0.14, kCAEmitterLayerAdditive],
            @[@"Solar Flare", [UIColor systemYellowColor], [UIColor systemOrangeColor], [UIColor systemRedColor], @26.0, @115.0, @-40.0, @2.4, @0.34, @0.14, kCAEmitterLayerAdditive],
            @[@"Lavender Dream", [UIColor systemPurpleColor], [UIColor systemIndigoColor], [UIColor systemPinkColor], @18.0, @30.0, @-12.0, @0.7, @0.42, @0.16, kCAEmitterLayerAdditive],
            @[@"Crimson Velvet", [UIColor systemRedColor], [UIColor systemPinkColor], [UIColor whiteColor], @20.0, @38.0, @20.0, @1.5, @0.36, @0.14, kCAEmitterLayerAdditive],
            @[@"Glacier Ice", [UIColor systemCyanColor], [UIColor whiteColor], [UIColor systemTealColor], @22.0, @48.0, @38.0, @1.3, @0.34, @0.14, kCAEmitterLayerAdditive],
            @[@"Matrix Grid", [UIColor systemGreenColor], [UIColor systemMintColor], [UIColor whiteColor], @30.0, @190.0, @240.0, @0.0, @0.28, @0.10, kCAEmitterLayerAdditive],
            @[@"Desert Mirage", [UIColor systemYellowColor], [UIColor systemOrangeColor], [UIColor systemBrownColor], @20.0, @65.0, @15.0, @1.6, @0.34, @0.14, kCAEmitterLayerUnordered],
            @[@"Royal Amethyst", [UIColor systemPurpleColor], [UIColor systemPinkColor], [UIColor systemYellowColor], @20.0, @44.0, @-20.0, @1.7, @0.38, @0.16, kCAEmitterLayerAdditive],
            @[@"New Year Gold", [UIColor systemYellowColor], [UIColor whiteColor], [UIColor systemCyanColor], @24.0, @85.0, @-50.0, @2.6, @0.36, @0.16, kCAEmitterLayerAdditive]
        ];

        NSMutableArray<SGThemeConfig *> *list = [NSMutableArray arrayWithCapacity:specs.count];
        for (NSArray *s in specs) {
            if (s.count < 11) continue;
            SGThemeConfig *c = [SGThemeConfig new];
            c.name = [s[0] isKindOfClass:[NSString class]] ? s[0] : @"Default";
            c.tintA = [s[1] isKindOfClass:[UIColor class]] ? s[1] : [UIColor whiteColor];
            c.tintB = [s[2] isKindOfClass:[UIColor class]] ? s[2] : [UIColor whiteColor];
            c.tintC = [s[3] isKindOfClass:[UIColor class]] ? s[3] : [UIColor whiteColor];
            c.birthRate = [s[4] doubleValue];
            c.velocity = [s[5] doubleValue];
            c.yAcceleration = [s[6] doubleValue];
            c.spin = [s[7] doubleValue];
            c.scale = [s[8] doubleValue];
            c.scaleRange = [s[9] doubleValue];
            c.renderMode = [s[10] isKindOfClass:[NSString class]] ? s[10] : kCAEmitterLayerUnordered;
            [list addObject:c];
        }
        configs = [list copy];
    });
    return configs;
}

+ (NSArray<NSString *> *)availableThemes {
    return [self availableThemeNames];
}

+ (NSArray<NSString *> *)availableThemeNames {
    NSArray<SGThemeConfig *> *configs = [self allConfigs];
    NSMutableArray<NSString *> *names = [NSMutableArray arrayWithCapacity:configs.count];
    for (SGThemeConfig *c in configs) {
        if (c.name.length > 0) {
            [names addObject:c.name];
        }
    }
    return [names copy];
}

+ (SGThemeConfig *)configForName:(NSString *)themeName {
    NSArray<SGThemeConfig *> *configs = [self allConfigs];
    if (configs.count == 0) return nil;

    NSString *query = [themeName isKindOfClass:[NSString class]] ? themeName : @"";
    for (SGThemeConfig *c in configs) {
        if ([c.name caseInsensitiveCompare:query] == NSOrderedSame) {
            return c;
        }
    }
    return configs.firstObject;
}

+ (CAEmitterCell *)makeCellWithImage:(UIImage *)image color:(UIColor *)color config:(SGThemeConfig *)cfg {
    if (!image || !image.CGImage || !cfg) return nil;

    CAEmitterCell *cell = [CAEmitterCell emitterCell];
    cell.contents = (__bridge id)image.CGImage;
    cell.color = (color ? color : [UIColor whiteColor]).CGColor;
    cell.birthRate = (float)MAX(0.0, cfg.birthRate);
    cell.lifetime = 6.5;
    cell.lifetimeRange = 2.0;
    cell.velocity = cfg.velocity;
    cell.velocityRange = cfg.velocity * 0.4;
    cell.yAcceleration = cfg.yAcceleration;
    cell.emissionLongitude = M_PI_2;
    cell.emissionRange = M_PI * 0.45;
    cell.spin = cfg.spin;
    cell.spinRange = cfg.spin * 0.75;
    cell.scale = MAX(0.10, cfg.scale);
    cell.scaleRange = MAX(0.0, cfg.scaleRange);
    cell.alphaSpeed = -0.10;
    return cell;
}

+ (void)removeOverlayFromWindow:(UIWindow *)window {
    if (!window) return;
    NSArray<UIView *> *subviews = [window.subviews copy];
    for (UIView *sub in subviews) {
        if (sub.tag == kSGThemeOverlayHostViewTag) {
            [sub removeFromSuperview];
        }
    }
    NSArray<CALayer *> *sublayers = [window.layer.sublayers copy];
    for (CALayer *layer in sublayers) {
        if ([layer.name isEqualToString:kSGThemeOverlayLayerKey]) {
            [layer removeFromSuperlayer];
        }
    }
}

+ (void)applyThemeNamed:(nullable NSString *)themeName toView:(nullable UIView *)hostView {
    [self applyThemeNamed:themeName toView:hostView enabled:YES];
}

+ (void)applyThemeNamed:(nullable NSString *)themeName toView:(nullable UIView *)hostView enabled:(BOOL)enabled {
    __weak UIView *weakHost = hostView;
    NSString *safeName = [themeName isKindOfClass:[NSString class]] ? [themeName copy] : @"Christmas";

    [self sg_runOnMain:^{
        UIWindow *targetWindow = [self activeHostWindowFromView:weakHost];
        if (!targetWindow) return;

        [self removeOverlayFromWindow:targetWindow];
        if (!enabled) return;

        CGRect bounds = targetWindow.bounds;
        if (CGRectIsEmpty(bounds) || bounds.size.width <= 1.0 || bounds.size.height <= 1.0) {
            bounds = [UIScreen mainScreen].bounds;
        }
        if (CGRectIsEmpty(bounds) || bounds.size.width <= 1.0 || bounds.size.height <= 1.0) {
            return;
        }

        SGThemeConfig *cfg = [self configForName:safeName];
        UIImage *particle = [self sharedParticleImage];
        if (!cfg || !particle || !particle.CGImage) return;

        SGPassThroughOverlayView *overlayView = [[SGPassThroughOverlayView alloc] initWithFrame:bounds];

        CAEmitterLayer *emitter = [CAEmitterLayer layer];
        emitter.name = kSGThemeOverlayLayerKey;
        emitter.frame = bounds;
        emitter.emitterPosition = CGPointMake(CGRectGetMidX(bounds), bounds.size.height * 0.2);
        emitter.emitterSize = CGSizeMake(bounds.size.width, bounds.size.height * 0.45);
        emitter.emitterShape = kCAEmitterLayerRectangle;
        emitter.renderMode = cfg.renderMode ?: kCAEmitterLayerUnordered;
        emitter.zPosition = 999.0;

        NSMutableArray<CAEmitterCell *> *cells = [NSMutableArray arrayWithCapacity:3];
        for (UIColor *tint in @[cfg.tintA, cfg.tintB, cfg.tintC]) {
            CAEmitterCell *cell = [self makeCellWithImage:particle color:tint config:cfg];
            if (cell) {
                [cells addObject:cell];
            }
        }

        if (cells.count > 0) {
            emitter.emitterCells = [cells copy];
            overlayView.emitterLayer = emitter;
            [overlayView.layer addSublayer:emitter];
            [targetWindow addSubview:overlayView];
            [targetWindow bringSubviewToFront:overlayView];
        }
    }];
}

+ (void)removeFromView:(nullable UIView *)hostView {
    __weak UIView *weakHost = hostView;
    [self sg_runOnMain:^{
        UIWindow *targetWindow = [self activeHostWindowFromView:weakHost];
        if (targetWindow) {
            [self removeOverlayFromWindow:targetWindow];
        }
        if ([weakHost isKindOfClass:[UIView class]]) {
            NSArray<CALayer *> *sublayers = [weakHost.layer.sublayers copy];
            for (CALayer *layer in sublayers) {
                if ([layer.name isEqualToString:kSGThemeOverlayLayerKey]) {
                    [layer removeFromSuperlayer];
                }
            }
        }
    }];
}

@end
