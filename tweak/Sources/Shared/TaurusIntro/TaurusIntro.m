
#import "TaurusIntro.h"
#import <QuartzCore/QuartzCore.h>

@interface TaurusIntro ()

@property (nonatomic, strong) CAGradientLayer *backgroundLayer;
@property (nonatomic, strong) CAGradientLayer *logoGradient;
@property (nonatomic, strong) CAShapeLayer *logoMask;
@property (nonatomic, strong) CAShapeLayer *logoGlow;

@property (nonatomic, strong) CAGradientLayer *topRibbon;
@property (nonatomic, strong) CAGradientLayer *bottomRibbon;

@property (nonatomic, strong) CAShapeLayer *topRibbonMask;
@property (nonatomic, strong) CAShapeLayer *bottomRibbonMask;

@property (nonatomic, strong) UILabel *titleLabel;
@property (nonatomic, strong) UILabel *versionLabel;

@end

@implementation TaurusIntro

+ (void)showIfNeeded {
    dispatch_async(dispatch_get_main_queue(), ^{
        UIApplication *app = UIApplication.sharedApplication;
        UIWindow *window = nil;

        for (UIScene *scene in app.connectedScenes) {
            if (![scene isKindOfClass:UIWindowScene.class]) {
                continue;
            }

            UIWindowScene *windowScene = (UIWindowScene *)scene;

            for (UIWindow *candidate in windowScene.windows) {
                if (candidate.isKeyWindow) {
                    window = candidate;
                    break;
                }
            }

            if (window) break;
        }

        if (!window) return;

        TaurusIntro *intro =
            [[TaurusIntro alloc] initWithFrame:window.bounds];

        intro.autoresizingMask =
            UIViewAutoresizingFlexibleWidth |
            UIViewAutoresizingFlexibleHeight;

        [window addSubview:intro];
        [intro startAnimation];
    });
}

- (instancetype)initWithFrame:(CGRect)frame {
    self = [super initWithFrame:frame];

    if (self) {
        self.backgroundColor = UIColor.blackColor;

        [self setupBackground];
        [self setupRibbons];
        [self setupEmblem];
        [self setupTypography];
    }

    return self;
}

- (void)setupBackground {
    self.backgroundLayer = [CAGradientLayer layer];

    self.backgroundLayer.colors = @[
        (__bridge id)[UIColor colorWithRed:0.008 green:0.008 blue:0.015 alpha:1].CGColor,
        (__bridge id)[UIColor colorWithRed:0.025 green:0.012 blue:0.045 alpha:1].CGColor,
        (__bridge id)UIColor.blackColor.CGColor
    ];

    self.backgroundLayer.startPoint = CGPointMake(0.5, 0);
    self.backgroundLayer.endPoint = CGPointMake(0.5, 1);

    [self.layer addSublayer:self.backgroundLayer];
}

- (void)setupRibbons {
    NSArray *colors = @[
        (__bridge id)[UIColor colorWithRed:0.35 green:0.05 blue:1 alpha:1].CGColor,
        (__bridge id)[UIColor colorWithRed:0.05 green:0.65 blue:1 alpha:1].CGColor,
        (__bridge id)[UIColor colorWithRed:0.9 green:0.1 blue:0.75 alpha:1].CGColor,
        (__bridge id)[UIColor colorWithRed:1 green:0.55 blue:0.15 alpha:1].CGColor
    ];

    self.topRibbon = [CAGradientLayer layer];
    self.topRibbon.colors = colors;
    self.topRibbon.startPoint = CGPointMake(0, 0);
    self.topRibbon.endPoint = CGPointMake(1, 1);
    self.topRibbon.opacity = 0.8;

    self.topRibbonMask = [CAShapeLayer layer];
    self.topRibbonMask.fillColor = UIColor.clearColor.CGColor;
    self.topRibbonMask.strokeColor = UIColor.whiteColor.CGColor;
    self.topRibbonMask.lineWidth = 2;
    self.topRibbonMask.lineCap = kCALineCapRound;

    self.topRibbon.mask = self.topRibbonMask;
    [self.layer addSublayer:self.topRibbon];

    self.bottomRibbon = [CAGradientLayer layer];
    self.bottomRibbon.colors = colors;
    self.bottomRibbon.startPoint = CGPointMake(1, 0);
    self.bottomRibbon.endPoint = CGPointMake(0, 1);
    self.bottomRibbon.opacity = 0.85;

    self.bottomRibbonMask = [CAShapeLayer layer];
    self.bottomRibbonMask.fillColor = UIColor.clearColor.CGColor;
    self.bottomRibbonMask.strokeColor = UIColor.whiteColor.CGColor;
    self.bottomRibbonMask.lineWidth = 2.5;
    self.bottomRibbonMask.lineCap = kCALineCapRound;

    self.bottomRibbon.mask = self.bottomRibbonMask;
    [self.layer addSublayer:self.bottomRibbon];
}

- (UIBezierPath *)createTaurusEmblemInRect:(CGRect)rect {
    UIBezierPath *path = [UIBezierPath bezierPath];

    CGFloat w = rect.size.width;
    CGFloat h = rect.size.height;
    CGFloat x = rect.origin.x;
    CGFloat y = rect.origin.y;

    // Left horn
    [path moveToPoint:CGPointMake(x + w * 0.49, y + h * 0.48)];

    [path addCurveToPoint:CGPointMake(x + w * 0.30, y + h * 0.32)
            controlPoint1:CGPointMake(x + w * 0.40, y + h * 0.40)
            controlPoint2:CGPointMake(x + w * 0.33, y + h * 0.39)];

    [path addCurveToPoint:CGPointMake(x + w * 0.36, y + h * 0.12)
            controlPoint1:CGPointMake(x + w * 0.23, y + h * 0.23)
            controlPoint2:CGPointMake(x + w * 0.28, y + h * 0.13)];

    [path addCurveToPoint:CGPointMake(x + w * 0.25, y + h * 0.34)
            controlPoint1:CGPointMake(x + w * 0.28, y + h * 0.11)
            controlPoint2:CGPointMake(x + w * 0.20, y + h * 0.22)];

    [path addCurveToPoint:CGPointMake(x + w * 0.49, y + h * 0.53)
            controlPoint1:CGPointMake(x + w * 0.28, y + h * 0.45)
            controlPoint2:CGPointMake(x + w * 0.42, y + h * 0.43)];

    // Right horn
    [path moveToPoint:CGPointMake(x + w * 0.51, y + h * 0.48)];

    [path addCurveToPoint:CGPointMake(x + w * 0.70, y + h * 0.32)
            controlPoint1:CGPointMake(x + w * 0.60, y + h * 0.40)
            controlPoint2:CGPointMake(x + w * 0.67, y + h * 0.39)];

    [path addCurveToPoint:CGPointMake(x + w * 0.64, y + h * 0.12)
            controlPoint1:CGPointMake(x + w * 0.77, y + h * 0.23)
            controlPoint2:CGPointMake(x + w * 0.72, y + h * 0.13)];

    [path addCurveToPoint:CGPointMake(x + w * 0.75, y + h * 0.34)
            controlPoint1:CGPointMake(x + w * 0.72, y + h * 0.11)
            controlPoint2:CGPointMake(x + w * 0.80, y + h * 0.22)];

    [path addCurveToPoint:CGPointMake(x + w * 0.51, y + h * 0.53)
            controlPoint1:CGPointMake(x + w * 0.72, y + h * 0.45)
            controlPoint2:CGPointMake(x + w * 0.58, y + h * 0.43)];

    // Lower crossed emblem
    [path moveToPoint:CGPointMake(x + w * 0.48, y + h * 0.48)];

    [path addCurveToPoint:CGPointMake(x + w * 0.50, y + h * 0.88)
            controlPoint1:CGPointMake(x + w * 0.34, y + h * 0.56)
            controlPoint2:CGPointMake(x + w * 0.41, y + h * 0.78)];

    [path addCurveToPoint:CGPointMake(x + w * 0.52, y + h * 0.48)
            controlPoint1:CGPointMake(x + w * 0.59, y + h * 0.78)
            controlPoint2:CGPointMake(x + w * 0.66, y + h * 0.56)];

    path.lineCapStyle = kCGLineCapRound;
    path.lineJoinStyle = kCGLineJoinRound;

    return path;
}

- (void)setupEmblem {
    self.logoGlow = [CAShapeLayer layer];
    self.logoGlow.fillColor = UIColor.clearColor.CGColor;
    self.logoGlow.strokeColor = UIColor.whiteColor.CGColor;
    self.logoGlow.lineWidth = 6;
    self.logoGlow.lineCap = kCALineCapRound;
    self.logoGlow.lineJoin = kCALineJoinRound;

    self.logoGlow.shadowColor =
        [UIColor colorWithRed:0.4 green:0.25 blue:1 alpha:1].CGColor;

    self.logoGlow.shadowRadius = 22;
    self.logoGlow.shadowOpacity = 0.9;
    self.logoGlow.shadowOffset = CGSizeZero;

    [self.layer addSublayer:self.logoGlow];

    self.logoGradient = [CAGradientLayer layer];

    self.logoGradient.colors = @[
        (__bridge id)UIColor.whiteColor.CGColor,
        (__bridge id)[UIColor colorWithRed:0.65 green:0.72 blue:0.9 alpha:1].CGColor,
        (__bridge id)[UIColor colorWithRed:0.85 green:0.75 blue:1 alpha:1].CGColor,
        (__bridge id)[UIColor colorWithRed:0.5 green:0.9 blue:1 alpha:1].CGColor,
        (__bridge id)UIColor.whiteColor.CGColor
    ];

    self.logoGradient.startPoint = CGPointMake(0, 0);
    self.logoGradient.endPoint = CGPointMake(1, 1);

    self.logoMask = [CAShapeLayer layer];
    self.logoMask.fillColor = UIColor.clearColor.CGColor;
    self.logoMask.strokeColor = UIColor.whiteColor.CGColor;
    self.logoMask.lineWidth = 6;
    self.logoMask.lineCap = kCALineCapRound;
    self.logoMask.lineJoin = kCALineJoinRound;

    self.logoGradient.mask = self.logoMask;
    [self.layer addSublayer:self.logoGradient];
}

- (void)setupTypography {
    self.titleLabel = [[UILabel alloc] init];
    self.titleLabel.text = @"Taurus";
    self.titleLabel.textColor = UIColor.whiteColor;
    self.titleLabel.textAlignment = NSTextAlignmentLeft;
    self.titleLabel.font =
        [UIFont systemFontOfSize:49 weight:UIFontWeightSemibold];
    self.titleLabel.alpha = 0;

    self.titleLabel.layer.shadowColor = UIColor.whiteColor.CGColor;
    self.titleLabel.layer.shadowOpacity = 0.35;
    self.titleLabel.layer.shadowRadius = 15;

    [self addSubview:self.titleLabel];

    self.versionLabel = [[UILabel alloc] init];
    self.versionLabel.text = @"2";
    self.versionLabel.textAlignment = NSTextAlignmentLeft;
    self.versionLabel.font =
        [UIFont systemFontOfSize:51 weight:UIFontWeightBold];

    self.versionLabel.textColor =
        [UIColor colorWithRed:0.65 green:0.35 blue:1 alpha:1];

    self.versionLabel.alpha = 0;

    self.versionLabel.layer.shadowColor =
        [UIColor colorWithRed:0.4 green:0.1 blue:1 alpha:1].CGColor;

    self.versionLabel.layer.shadowOpacity = 0.9;
    self.versionLabel.layer.shadowRadius = 18;

    [self addSubview:self.versionLabel];
}

- (void)layoutSubviews {
    [super layoutSubviews];

    self.backgroundLayer.frame = self.bounds;

    CGFloat width = CGRectGetWidth(self.bounds);
    CGFloat height = CGRectGetHeight(self.bounds);

    self.topRibbon.frame = self.bounds;
    self.bottomRibbon.frame = self.bounds;

    UIBezierPath *topPath = [UIBezierPath bezierPath];

    [topPath moveToPoint:CGPointMake(-30, height * 0.23)];

    [topPath addCurveToPoint:CGPointMake(width * 0.32, -25)
               controlPoint1:CGPointMake(width * 0.12, height * 0.12)
               controlPoint2:CGPointMake(width * 0.20, height * 0.02)];

    self.topRibbonMask.frame = self.bounds;
    self.topRibbonMask.path = topPath.CGPath;

    UIBezierPath *bottomPath = [UIBezierPath bezierPath];

    [bottomPath moveToPoint:CGPointMake(width * 0.35, height + 30)];

    [bottomPath addCurveToPoint:CGPointMake(width + 30, height * 0.57)
                  controlPoint1:CGPointMake(width * 0.72, height * 0.88)
                  controlPoint2:CGPointMake(width * 0.85, height * 0.67)];

    self.bottomRibbonMask.frame = self.bounds;
    self.bottomRibbonMask.path = bottomPath.CGPath;

    CGFloat emblemWidth = MIN(width * 0.42, 180);
    CGFloat emblemHeight = emblemWidth * 0.82;

    CGRect emblemRect = CGRectMake(
        width * 0.12,
        height * 0.5 - emblemHeight * 0.65,
        emblemWidth,
        emblemHeight
    );

    UIBezierPath *emblem =
        [self createTaurusEmblemInRect:emblemRect];

    self.logoGlow.frame = self.bounds;
    self.logoGlow.path = emblem.CGPath;

    self.logoGradient.frame = self.bounds;
    self.logoMask.frame = self.bounds;
    self.logoMask.path = emblem.CGPath;

    CGFloat titleX = CGRectGetMaxX(emblemRect) + 14;
    CGFloat titleY = CGRectGetMidY(emblemRect) - 29;

    self.titleLabel.frame = CGRectMake(
        titleX, titleY, width - titleX - 35, 65
    );

    self.versionLabel.frame = CGRectMake(
        width - 76, titleY - 1, 55, 65
    );
}

- (void)startAnimation {
    self.logoGradient.opacity = 0;
    self.logoGlow.opacity = 0;

    self.titleLabel.transform =
        CGAffineTransformMakeTranslation(18, 0);

    self.versionLabel.transform =
        CGAffineTransformMakeTranslation(18, 0);

    [UIView animateWithDuration:0.9
                          delay:0.2
         usingSpringWithDamping:0.8
          initialSpringVelocity:0.4
                        options:UIViewAnimationOptionCurveEaseOut
                     animations:^{
        self.logoGradient.opacity = 1;
        self.logoGlow.opacity = 0.8;

        self.titleLabel.alpha = 1;
        self.versionLabel.alpha = 1;

        self.titleLabel.transform = CGAffineTransformIdentity;
        self.versionLabel.transform = CGAffineTransformIdentity;
    } completion:nil];

    CABasicAnimation *pulse =
        [CABasicAnimation animationWithKeyPath:@"shadowOpacity"];

    pulse.fromValue = @0.35;
    pulse.toValue = @1.0;
    pulse.duration = 1.4;
    pulse.autoreverses = YES;
    pulse.repeatCount = HUGE_VALF;

    [self.logoGlow addAnimation:pulse forKey:@"taurusGlow"];

    CABasicAnimation *ribbonPulse =
        [CABasicAnimation animationWithKeyPath:@"opacity"];

    ribbonPulse.fromValue = @0.3;
    ribbonPulse.toValue = @0.95;
    ribbonPulse.duration = 1.8;
    ribbonPulse.autoreverses = YES;
    ribbonPulse.repeatCount = HUGE_VALF;

    [self.topRibbon addAnimation:ribbonPulse forKey:@"topLight"];
    [self.bottomRibbon addAnimation:ribbonPulse forKey:@"bottomLight"];

    dispatch_after(
        dispatch_time(DISPATCH_TIME_NOW, (int64_t)(2.8 * NSEC_PER_SEC)),
        dispatch_get_main_queue(), ^{
            [UIView animateWithDuration:0.55 animations:^{
                self.alpha = 0;
            } completion:^(BOOL finished) {
                [self removeFromSuperview];
            }];
        }
    );
}

@end
