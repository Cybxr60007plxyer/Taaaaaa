#import "SGTheme3DOverlay.h"
#import <QuartzCore/QuartzCore.h>

static NSString *const kSGThemeOverlayLayerKey = @"com.spotifyglass.taurus.theme3d.layer";
static const NSInteger kSGThemeOverlayWindowTag = 93040;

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

@interface SGPassThroughWindow : UIWindow
@end

@implementation SGPassThroughWindow
- (BOOL)pointInside:(CGPoint)point withEvent:(UIEvent *)event {
    return NO;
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

+ (nullable UIWindowScene *)activeWindowScene {
    UIWindowScene *fallback = nil;
    for (UIScene *scene in [UIApplication sharedApplication].connectedScenes) {
        if (![scene isKindOfClass:[UIWindowScene class]]) continue;
        UIWindowScene *ws = (UIWindowScene *)scene;
        if (ws.activationState == UISceneActivationStateForegroundActive) {
            return ws;
        }
        if (!fallback) {
            fallback = ws;
        }
    }
    return fallback;
}

+ (nullable UIWindow *)overlayWindowForScene:(UIWindowScene *)scene createIfNeeded:(BOOL)create {
    if (!scene) return nil;

    for (UIWindow *win in scene.windows) {
        if (win.tag == kSGThemeOverlayWindowTag && [win isKindOfClass:[SGPassThroughWindow class]]) {
            win.frame = scene.coordinateSpace.bounds;
            return win;
        }
    }

    if (!create) return nil;

    SGPassThroughWindow *overlayWin = [[SGPassThroughWindow alloc] initWithWindowScene:scene];
    overlayWin.tag = kSGThemeOverlayWindowTag;
    overlayWin.frame = scene.coordinateSpace.bounds;
    overlayWin.backgroundColor = [UIColor clearColor];
    overlayWin.opaque = NO;
    overlayWin.userInteractionEnabled = NO;
    overlayWin.windowLevel = UIWindowLevelStatusBar + 1.0;
    overlayWin.hidden = NO;

    UIViewController *rootVC = [[UIViewController alloc] init];
    rootVC.view.backgroundColor = [UIColor clearColor];
    rootVC.view.opaque = NO;
    rootVC.view.userInteractionEnabled = NO;
    overlayWin.rootViewController = rootVC;

    return overlayWin;
}

+ (UIImage *)sharedParticleImage {
    static UIImage *cachedImage = nil;
    static dispatch_once_t onceToken;
    dispatch_once(&onceToken, ^{
        CGFloat radius = 16.0;
        CGSize size = CGSizeMake(radius * 2.0, radius * 2.0);

        UIGraphicsBeginImageContextWithOptions(size, NO, 0.0);
        CGContextRef ctx = UIGraphicsGetCurrentContext();
        CGColorSpaceRef space = CGColorSpaceCreateDeviceRGB();

        if (ctx && space) {
            NSArray *colors = @[
                (__bridge id)[UIColor colorWithWhite:1.0 alpha:1.0].CGColor,
                (__bridge id)[UIColor colorWithWhite:1.0 alpha:0.65].CGColor,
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
            @[@"Christmas", [UIColor whiteColor], [UIColor systemRedColor], [UIColor systemYellowColor], @18.0, @55.0, @40.0, @1.4, @0.34, @0.16, kCAEmitterLayerAdditive],
            @[@"Cyberpunk", [UIColor systemCyanColor], [UIColor systemPinkColor], [UIColor systemPurpleColor], @20.0, @85.0, @-55.0, @2.2, @0.30, @0.14, kCAEmitterLayerAdditive],
            @[@"Deep Space", [UIColor whiteColor], [UIColor systemBlueColor], [UIColor systemIndigoColor], @18.0, @35.0, @0.0, @0.6, @0.28, @0.14, kCAEmitterLayerAdditive],
            @[@"Midnight Rain", [UIColor systemTealColor], [UIColor systemBlueColor], [UIColor lightGrayColor], @32.0, @260.0, @420.0, @0.1, @0.24, @0.08, kCAEmitterLayerUnordered],
            @[@"Autumn Maple", [UIColor systemOrangeColor], [UIColor systemRedColor], [UIColor systemYellowColor], @16.0, @55.0, @45.0, @2.5, @0.36, @0.16, kCAEmitterLayerUnordered],
            @[@"Sakura Spring", [UIColor systemPinkColor], [UIColor colorWithRed:1.0 green:0.75 blue:0.85 alpha:1.0], [UIColor whiteColor], @16.0, @45.0, @25.0, @2.0, @0.32, @0.14, kCAEmitterLayerUnordered],
            @[@"Ocean Abyss", [UIColor systemTealColor], [UIColor systemCyanColor], [UIColor systemBlueColor], @16.0, @55.0, @-45.0, @0.8, @0.32, @0.14, kCAEmitterLayerAdditive],
            @[@"Volcanic Ember", [UIColor systemOrangeColor], [UIColor systemRedColor], [UIColor systemYellowColor], @20.0, @95.0, @-110.0, @1.8, @0.30, @0.14, kCAEmitterLayerAdditive],
            @[@"Arctic Aurora", [UIColor systemGreenColor], [UIColor systemTealColor], [UIColor systemPurpleColor], @14.0, @35.0, @-15.0, @0.5, @0.40, @0.18, kCAEmitterLayerAdditive],
            @[@"Synthwave Sunset", [UIColor systemPinkColor], [UIColor systemOrangeColor], [UIColor systemPurpleColor], @16.0, @50.0, @-20.0, @1.1, @0.34, @0.16, kCAEmitterLayerAdditive],
            @[@"Monochrome Noir", [UIColor whiteColor], [UIColor lightGrayColor], [UIColor darkGrayColor], @14.0, @40.0, @30.0, @1.0, @0.30, @0.14, kCAEmitterLayerUnordered],
            @[@"Halloween Night", [UIColor systemOrangeColor], [UIColor systemPurpleColor], [UIColor systemYellowColor], @16.0, @60.0, @-25.0, @2.8, @0.32, @0.16, kCAEmitterLayerAdditive],
            @[@"Golden Hour", [UIColor systemYellowColor], [UIColor systemOrangeColor], [UIColor whiteColor], @14.0, @35.0, @-18.0, @0.9, @0.34, @0.16, kCAEmitterLayerAdditive],
            @[@"Emerald Forest", [UIColor systemGreenColor], [UIColor systemMintColor], [UIColor systemYellowColor], @16.0, @40.0, @-22.0, @1.2, @0.30, @0.14, kCAEmitterLayerAdditive],
            @[@"Solar Flare", [UIColor systemYellowColor], [UIColor systemOrangeColor], [UIColor systemRedColor], @22.0, @115.0, @-40.0, @2.4, @0.30, @0.14, kCAEmitterLayerAdditive],
            @[@"Lavender Dream", [UIColor systemPurpleColor], [UIColor systemIndigoColor], [UIColor systemPinkColor], @14.0, @30.0, @-12.0, @0.7, @0.38, @0.16, kCAEmitterLayerAdditive],
            @[@"Crimson Velvet", [UIColor systemRedColor], [UIColor systemPinkColor], [UIColor whiteColor], @16.0, @38.0, @20.0, @1.5, @0.32, @0.14, kCAEmitterLayerAdditive],
            @[@"Glacier Ice", [UIColor systemCyanColor], [UIColor whiteColor], [UIColor systemTealColor], @18.0, @48.0, @38.0, @1.3, @0.30, @0.14, kCAEmitterLayerAdditive],
            @[@"Matrix Grid", [UIColor systemGreenColor], [UIColor systemMintColor], [UIColor whiteColor], @26.0, @190.0, @240.0, @0.0, @0.24, @0.10, kCAEmitterLayerAdditive],
            @[@"Desert Mirage", [UIColor systemYellowColor], [UIColor systemOrangeColor], [UIColor systemBrownColor], @16.0, @65.0, @15.0, @1.6, @0.30, @0.14, kCAEmitterLayerUnordered],
            @[@"Royal Amethyst", [UIColor systemPurpleColor], [UIColor systemPinkColor], [UIColor systemYellowColor], @16.0, @44.0, @-20.0, @1.7, @0.34, @0.16, kCAEmitterLayerAdditive],
            @[@"New Year Gold", [UIColor systemYellowColor], [UIColor whiteColor], [UIColor systemCyanColor], @20.0, @85.0, @-50.0, @2.6, @0.32, @0.16, kCAEmitterLayerAdditive]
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
    cell.scale = MAX(0.08, cfg.scale);
    cell.scaleRange = MAX(0.0, cfg.scaleRange);
    cell.alphaSpeed = -0.12;
    return cell;
}

+ (void)removeEmitterFromLayer:(CALayer *)parentLayer {
    if (!parentLayer) return;
    NSArray<CALayer *> *sublayers = [parentLayer.sublayers copy];
    for (CALayer *layer in sublayers) {
        if ([layer.name isEqualToString:kSGThemeOverlayLayerKey]) {
            [layer removeFromSuperlayer];
        }
    }
}

+ (void)applyEmitterNamed:(NSString *)safeName toLayer:(CALayer *)targetLayer bounds:(CGRect)bounds {
    if (!targetLayer || CGRectIsEmpty(bounds) || bounds.size.width <= 1.0 || bounds.size.height <= 1.0) {
        return;
    }

    [self removeEmitterFromLayer:targetLayer];

    SGThemeConfig *cfg = [self configForName:safeName];
    UIImage *particle = [self sharedParticleImage];
    if (!cfg || !particle || !particle.CGImage) return;

    CAEmitterLayer *emitter = [CAEmitterLayer layer];
    emitter.name = kSGThemeOverlayLayerKey;
    emitter.frame = bounds;
    emitter.emitterPosition = CGPointMake(CGRectGetMidX(bounds), bounds.size.height * 0.25);
    emitter.emitterSize = CGSizeMake(bounds.size.width, bounds.size.height * 0.5);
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
        [targetLayer addSublayer:emitter];
    }
}

+ (void)applyThemeNamed:(nullable NSString *)themeName toView:(nullable UIView *)hostView {
    [self applyThemeNamed:themeName toView:hostView enabled:YES];
}

+ (void)applyThemeNamed:(nullable NSString *)themeName toView:(nullable UIView *)hostView enabled:(BOOL)enabled {
    __weak UIView *weakHost = hostView;
    NSString *safeName = [themeName isKindOfClass:[NSString class]] ? [themeName copy] : @"Christmas";

    [self sg_runOnMain:^{
        UIWindowScene *scene = [self activeWindowScene];
        UIWindow *strongHost = ([weakHost isKindOfClass:[UIWindow class]]) ? (UIWindow *)weakHost : nil;
        if (strongHost && strongHost.windowScene) {
            scene = strongHost.windowScene;
        }

        UIWindow *overlayWin = [self overlayWindowForScene:scene createIfNeeded:enabled];
        if (!overlayWin) return;

        [self removeEmitterFromLayer:overlayWin.layer];
        if (!enabled) {
            overlayWin.hidden = YES;
            return;
        }

        overlayWin.hidden = NO;
        [self applyEmitterNamed:safeName toLayer:overlayWin.layer bounds:overlayWin.bounds];
    }];
}

+ (void)removeFromView:(nullable UIView *)hostView {
    __weak UIView *weakHost = hostView;
    [self sg_runOnMain:^{
        UIWindowScene *scene = [self activeWindowScene];
        UIWindow *strongHost = ([weakHost isKindOfClass:[UIWindow class]]) ? (UIWindow *)weakHost : nil;
        if (strongHost && strongHost.windowScene) {
            scene = strongHost.windowScene;
        }

        UIWindow *overlayWin = [self overlayWindowForScene:scene createIfNeeded:NO];
        if (overlayWin) {
            [self removeEmitterFromLayer:overlayWin.layer];
            overlayWin.hidden = YES;
        }
    }];
}

@end
