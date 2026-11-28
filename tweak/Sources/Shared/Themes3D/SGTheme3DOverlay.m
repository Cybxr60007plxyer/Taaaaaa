#import "SGTheme3DOverlay.h"
#import <QuartzCore/QuartzCore.h>

static NSString *const kSGThemeOverlayLayerKey = @"com.spotifyglass.taurus.theme3d.layer";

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
@property (nonatomic, assign) CAEmitterLayerRenderMode renderMode;
@end

@implementation SGThemeConfig
@end

@implementation SGTheme3DOverlay

+ (UIImage *)softParticleImageWithRadius:(CGFloat)radius {
    CGSize size = CGSizeMake(radius * 2.0, radius * 2.0);
    UIGraphicsBeginImageContextWithOptions(size, NO, 0.0);
    CGContextRef ctx = UIGraphicsGetCurrentContext();
    CGColorSpaceRef space = CGColorSpaceCreateDeviceRGB();
    NSArray *colors = @[
        (__bridge id)[UIColor colorWithWhite:1.0 alpha:1.0].CGColor,
        (__bridge id)[UIColor colorWithWhite:1.0 alpha:0.45].CGColor,
        (__bridge id)[UIColor colorWithWhite:1.0 alpha:0.0].CGColor
    ];
    CGFloat locations[3] = {0.0, 0.55, 1.0};
    CGGradientRef grad = CGGradientCreateWithColors(space, (__bridge CFArrayRef)colors, locations);
    CGPoint center = CGPointMake(radius, radius);
    CGContextDrawRadialGradient(ctx, grad, center, 0.0, center, radius, kCGGradientDrawsAfterEndLocation);
    UIImage *img = UIGraphicsGetImageFromCurrentImageContext();
    CGGradientRelease(grad);
    CGColorSpaceRelease(space);
    UIGraphicsEndImageContext();
    return img;
}

+ (NSArray<SGThemeConfig *> *)allConfigs {
    static NSArray<SGThemeConfig *> *configs;
    static dispatch_once_t onceToken;
    dispatch_once(&onceToken, ^{
        NSArray<NSArray *> *specs = @[
            @[@"Christmas", [UIColor whiteColor], [UIColor systemRedColor], [UIColor systemYellowColor], @18.0, @45.0, @35.0, @1.4, @0.32, @0.18, kCAEmitterLayerAdditive],
            @[@"Cyberpunk", [UIColor systemCyanColor], [UIColor systemPinkColor], [UIColor systemPurpleColor], @22.0, @85.0, @-55.0, @2.2, @0.28, @0.16, kCAEmitterLayerAdditive],
            @[@"Deep Space", [UIColor whiteColor], [UIColor systemBlueColor], [UIColor systemIndigoColor], @20.0, @30.0, @0.0, @0.6, @0.24, @0.15, kCAEmitterLayerAdditive],
            @[@"Midnight Rain", [UIColor systemTealColor], [UIColor systemBlueColor], [UIColor lightGrayColor], @42.0, @260.0, @420.0, @0.1, @0.20, @0.08, kCAEmitterLayerUnordered],
            @[@"Autumn Maple", [UIColor systemOrangeColor], [UIColor systemRedColor], [UIColor systemYellowColor], @16.0, @55.0, @45.0, @2.5, @0.36, @0.18, kCAEmitterLayerUnordered],
            @[@"Sakura Spring", [UIColor systemPinkColor], [UIColor colorWithRed:1.0 green:0.75 blue:0.85 alpha:1.0], [UIColor whiteColor], @18.0, @40.0, @25.0, @2.0, @0.30, @0.14, kCAEmitterLayerUnordered],
            @[@"Ocean Abyss", [UIColor systemTealColor], [UIColor systemCyanColor], [UIColor systemBlueColor], @16.0, @55.0, @-45.0, @0.8, @0.30, @0.16, kCAEmitterLayerAdditive],
            @[@"Volcanic Ember", [UIColor systemOrangeColor], [UIColor systemRedColor], [UIColor systemYellowColor], @26.0, @95.0, @-110.0, @1.8, @0.26, @0.14, kCAEmitterLayerAdditive],
            @[@"Arctic Aurora", [UIColor systemGreenColor], [UIColor systemTealColor], [UIColor systemPurpleColor], @14.0, @35.0, @-15.0, @0.5, @0.42, @0.20, kCAEmitterLayerAdditive],
            @[@"Synthwave Sunset", [UIColor systemPinkColor], [UIColor systemOrangeColor], [UIColor systemPurpleColor], @16.0, @50.0, @-20.0, @1.1, @0.34, @0.16, kCAEmitterLayerAdditive],
            @[@"Monochrome Noir", [UIColor whiteColor], [UIColor lightGrayColor], [UIColor darkGrayColor], @15.0, @40.0, @30.0, @1.0, @0.28, @0.14, kCAEmitterLayerUnordered],
            @[@"Halloween Night", [UIColor systemOrangeColor], [UIColor systemPurpleColor], [UIColor systemYellowColor], @18.0, @60.0, @-25.0, @2.8, @0.32, @0.16, kCAEmitterLayerAdditive],
            @[@"Golden Hour", [UIColor systemYellowColor], [UIColor systemOrangeColor], [UIColor whiteColor], @15.0, @32.0, @-18.0, @0.9, @0.34, @0.16, kCAEmitterLayerAdditive],
            @[@"Emerald Forest", [UIColor systemGreenColor], [UIColor systemMintColor], [UIColor systemYellowColor], @16.0, @38.0, @-22.0, @1.2, @0.28, @0.14, kCAEmitterLayerAdditive],
            @[@"Solar Flare", [UIColor systemYellowColor], [UIColor systemOrangeColor], [UIColor systemRedColor], @28.0, @115.0, @-40.0, @2.4, @0.30, @0.15, kCAEmitterLayerAdditive],
            @[@"Lavender Dream", [UIColor systemPurpleColor], [UIColor systemIndigoColor], [UIColor systemPinkColor], @14.0, @28.0, @-12.0, @0.7, @0.38, @0.18, kCAEmitterLayerAdditive],
            @[@"Crimson Velvet", [UIColor systemRedColor], [UIColor systemPinkColor], [UIColor whiteColor], @15.0, @36.0, @20.0, @1.5, @0.32, @0.14, kCAEmitterLayerAdditive],
            @[@"Glacier Ice", [UIColor systemCyanColor], [UIColor whiteColor], [UIColor systemTealColor], @20.0, @48.0, @38.0, @1.3, @0.30, @0.15, kCAEmitterLayerAdditive],
            @[@"Matrix Grid", [UIColor systemGreenColor], [UIColor systemMintColor], [UIColor whiteColor], @34.0, @190.0, @240.0, @0.0, @0.22, @0.10, kCAEmitterLayerAdditive],
            @[@"Desert Mirage", [UIColor systemYellowColor], [UIColor systemOrangeColor], [UIColor systemBrownColor], @18.0, @65.0, @15.0, @1.6, @0.30, @0.15, kCAEmitterLayerUnordered],
            @[@"Royal Amethyst", [UIColor systemPurpleColor], [UIColor systemPinkColor], [UIColor systemYellowColor], @16.0, @44.0, @-20.0, @1.7, @0.34, @0.16, kCAEmitterLayerAdditive],
            @[@"New Year Gold", [UIColor systemYellowColor], [UIColor whiteColor], [UIColor systemCyanColor], @24.0, @85.0, @-50.0, @2.6, @0.32, @0.16, kCAEmitterLayerAdditive]
        ];

        NSMutableArray<SGThemeConfig *> *list = [NSMutableArray arrayWithCapacity:specs.count];
        for (NSArray *s in specs) {
            SGThemeConfig *c = [SGThemeConfig new];
            c.name = s[0];
            c.tintA = s[1];
            c.tintB = s[2];
            c.tintC = s[3];
            c.birthRate = [s[4] doubleValue];
            c.velocity = [s[5] doubleValue];
            c.yAcceleration = [s[6] doubleValue];
            c.spin = [s[7] doubleValue];
            c.scale = [s[8] doubleValue];
            c.scaleRange = [s[9] doubleValue];
            c.renderMode = s[10];
            [list addObject:c];
        }
        configs = [list copy];
    });
    return configs;
}

+ (NSArray<NSString *> *)availableThemeNames {
    NSArray<SGThemeConfig *> *configs = [self allConfigs];
    NSMutableArray<NSString *> *names = [NSMutableArray arrayWithCapacity:configs.count];
    for (SGThemeConfig *c in configs) {
        [names addObject:c.name];
    }
    return [names copy];
}

+ (SGThemeConfig *)configForName:(NSString *)themeName {
    for (SGThemeConfig *c in [self allConfigs]) {
        if ([c.name caseInsensitiveCompare:themeName ?: @""] == NSOrderedSame) {
            return c;
        }
    }
    return [self allConfigs].firstObject;
}

+ (CAEmitterCell *)makeCellWithImage:(UIImage *)image color:(UIColor *)color config:(SGThemeConfig *)cfg {
    CAEmitterCell *cell = [CAEmitterCell emitterCell];
    cell.contents = (__bridge id)image.CGImage;
    cell.color = color.CGColor;
    cell.birthRate = (float)cfg.birthRate;
    cell.lifetime = 7.0;
    cell.lifetimeRange = 2.5;
    cell.velocity = cfg.velocity;
    cell.velocityRange = cfg.velocity * 0.45;
    cell.yAcceleration = cfg.yAcceleration;
    cell.emissionLongitude = M_PI_2;
    cell.emissionRange = M_PI * 0.45;
    cell.spin = cfg.spin;
    cell.spinRange = cfg.spin * 0.8;
    cell.scale = cfg.scale;
    cell.scaleRange = cfg.scaleRange;
    cell.alphaSpeed = -0.14;
    return cell;
}

+ (void)applyThemeNamed:(NSString *)themeName toView:(UIView *)hostView enabled:(BOOL)enabled {
    if (!hostView) return;
    [self removeFromView:hostView];
    if (!enabled) return;

    SGThemeConfig *cfg = [self configForName:themeName];
    CAEmitterLayer *emitter = [CAEmitterLayer layer];
    emitter.name = kSGThemeOverlayLayerKey;
    emitter.frame = hostView.bounds;
    emitter.emitterPosition = CGPointMake(CGRectGetMidX(hostView.bounds), -16.0);
    emitter.emitterSize = CGSizeMake(hostView.bounds.size.width, 8.0);
    emitter.emitterShape = kCAEmitterLayerLine;
    emitter.renderMode = cfg.renderMode;
    emitter.zPosition = 5.0;

    UIImage *particle = [self softParticleImageWithRadius:14.0];
    emitter.emitterCells = @[
        [self makeCellWithImage:particle color:cfg.tintA config:cfg],
        [self makeCellWithImage:particle color:cfg.tintB config:cfg],
        [self makeCellWithImage:particle color:cfg.tintC config:cfg]
    ];

    [hostView.layer addSublayer:emitter];
}

+ (void)removeFromView:(UIView *)hostView {
    if (!hostView) return;
    NSArray<CALayer *> *sublayers = [hostView.layer.sublayers copy];
    for (CALayer *layer in sublayers) {
        if ([layer.name isEqualToString:kSGThemeOverlayLayerKey]) {
            [layer removeFromSuperlayer];
        }
    }
}

@end
