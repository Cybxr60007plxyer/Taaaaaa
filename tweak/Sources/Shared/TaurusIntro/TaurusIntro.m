
#import "TaurusIntro.h"
#import <QuartzCore/QuartzCore.h>

@interface TaurusIntro ()

@property (nonatomic, strong) CAGradientLayer *backgroundGradient;
@property (nonatomic, strong) CAGradientLayer *logoGradient;
@property (nonatomic, strong) CAShapeLayer *logoMask;
@property (nonatomic, strong) CALayer *logoGlow;

@property (nonatomic, strong) CAGradientLayer *topRibbon;
@property (nonatomic, strong) CAGradientLayer *bottomRibbon;
@property (nonatomic, strong) CAShapeLayer *topRibbonMask;
@property (nonatomic, strong) CAShapeLayer *bottomRibbonMask;

@property (nonatomic, strong) UILabel *titleLabel;
@property (nonatomic, strong) UILabel *versionLabel;

@end

@implementation TaurusIntro

+ (void)showInWindow:(UIWindow *)window {
    if (!window) return;

    dispatch_async(dispatch_get_main_queue(), ^{
        if (window.hidden || window.bounds.size.width <= 0 ||
            window.bounds.size.height <= 0) {
            return;
        }

        for (UIView *subview in window.subviews) {
            if ([subview isKindOfClass:[TaurusIntro class]]) {
                return;
            }
        }

        TaurusIntro *intro = [[TaurusIntro alloc] initWithFrame:window.bounds];
        intro.autoresizingMask =
            UIViewAutoresizingFlexibleWidth |
            UIViewAutoresizingFlexibleHeight;
        intro.alpha = 0;
        intro.userInteractionEnabled = NO;

        [window addSubview:intro];
        [intro startAnimation];
    });
}

- (instancetype)initWithFrame:(CGRect)frame {
    self = [super initWithFrame:frame];

    if (self) {
        self.backgroundColor = UIColor.blackColor;
        self.clipsToBounds = YES;

        [self setupBackground];
        [self setupRibbons];
        [self setupEmblem];
        [self setupTypography];
    }

    return self;
}

- (void)setupBackground {
    self.backgroundGradient = [CAGradientLayer layer];
    self.backgroundGradient.colors = @[
        (__bridge id)[UIColor colorWithRed:0.005 green:0.005 blue:0.012 alpha:1].CGColor,
        (__bridge id)[UIColor colorWithRed:0.025 green:0.008 blue:0.045 alpha:1].CGColor,
        (__bridge id)UIColor.blackColor.CGColor
    ];

    self.backgroundGradient.locations = @[@0, @0.55, @1];
    self.backgroundGradient.startPoint = CGPointMake(0.5, 0);
    self.backgroundGradient.endPoint = CGPointMake(0.5, 1);

    [self.layer addSublayer:self.backgroundGradient];
}

- (void)setupRibbons {
    NSArray *colors = @[
        (__bridge id)[UIColor colorWithRed:1 green:0.03 blue:0.18 alpha:1].CGColor,
        (__bridge id)[UIColor colorWithRed:1 green:0.35 blue:0.02 alpha:1].CGColor,
        (__bridge id)[UIColor colorWithRed:1 green:0.9 blue:0.02 alpha:1].CGColor,
        (__bridge id)[UIColor colorWithRed:0.02 green:1 blue:0.35 alpha:1].CGColor,
        (__bridge id)[UIColor colorWithRed:0.02 green:0.5 blue:1 alpha:1].CGColor,
        (__bridge id)[UIColor colorWithRed:0.5 green:0.08 blue:1 alpha:1].CGColor,
        (__bridge id)[UIColor colorWithRed:1 green:0.02 blue:0.5 alpha:1].CGColor
    ];

    self.topRibbon = [CAGradientLayer layer];
    self.topRibbon.colors = colors;
    self.topRibbon.startPoint = CGPointMake(0, 0.5);
    self.topRibbon.endPoint = CGPointMake(1, 0.5);
    self.topRibbon.opacity = 0.9;

    self.topRibbonMask = [CAShapeLayer layer];
    self.topRibbon.mask = self.topRibbonMask;
    [self.layer addSublayer:self.topRibbon];

    self.bottomRibbon = [CAGradientLayer layer];
    self.bottomRibbon.colors = colors;
    self.bottomRibbon.startPoint = CGPointMake(1, 0.5);
    self.bottomRibbon.endPoint = CGPointMake(0, 0.5);
    self.bottomRibbon.opacity = 0.9;

    self.bottomRibbonMask = [CAShapeLayer layer];
    self.bottomRibbon.mask = self.bottomRibbonMask;
    [self.layer addSublayer:self.bottomRibbon];
}

- (UIBezierPath *)createTaurusEmblemInRect:(CGRect)rect {
    CGFloat w = rect.size.width;
    CGFloat h = rect.size.height;

    UIBezierPath *path = [UIBezierPath bezierPath];

    [path moveToPoint:CGPointMake(w * 0.5, h * 0.78)];

    [path addCurveToPoint:CGPointMake(w * 0.18, h * 0.22)
            controlPoint1:CGPointMake(w * 0.28, h * 0.72)
            controlPoint2:CGPointMake(w * 0.12, h * 0.45)];

    [path addCurveToPoint:CGPointMake(w * 0.47, h * 0.12)
            controlPoint1:CGPointMake(w * 0.18, h * 0.02)
            controlPoint2:CGPointMake(w * 0.38, h * 0.04)];

    [path addLineToPoint:CGPointMake(w * 0.5, h * 0.43)];
    [path addLineToPoint:CGPointMake(w * 0.53, h * 0.12)];

    [path addCurveToPoint:CGPointMake(w * 0.82, h * 0.22)
            controlPoint1:CGPointMake(w * 0.62, h * 0.04)
            controlPoint2:CGPointMake(w * 0.82, h * 0.02)];

    [path addCurveToPoint:CGPointMake(w * 0.5, h * 0.78)
            controlPoint1:CGPointMake(w * 0.88, h * 0.45)
            controlPoint2:CGPointMake(w * 0.72, h * 0.72)];

    [path closePath];

    return path;
}

- (void)setupEmblem {
    self.logoMask = [CAShapeLayer layer];
    self.logoMask.fillColor = UIColor.whiteColor.CGColor;
    self.logoMask.strokeColor = UIColor.whiteColor.CGColor;

    self.logoGradient = [CAGradientLayer layer];
    self.logoGradient.colors = @[
        (__bridge id)UIColor.whiteColor.CGColor,
        (__bridge id)[UIColor colorWithWhite:0.58 alpha:1].CGColor,
        (__bridge id)[UIColor colorWithWhite:0.96 alpha:1].CGColor
    ];
    self.logoGradient.startPoint = CGPointMake(0, 0);
    self.logoGradient.endPoint = CGPointMake(1, 1);
    self.logoGradient.mask = self.logoMask;
    self.logoGradient.opacity = 0;

    self.logoGlow = [CALayer layer];
    self.logoGlow.backgroundColor = UIColor.clearColor.CGColor;
    self.logoGlow.shadowColor =
        [UIColor colorWithRed:0.35 green:0.12 blue:1 alpha:1].CGColor;
    self.logoGlow.shadowRadius = 24;
    self.logoGlow.shadowOpacity = 0;
    self.logoGlow.shadowOffset = CGSizeZero;

    [self.layer addSublayer:self.logoGlow];
    [self.layer addSublayer:self.logoGradient];
}

- (void)setupTypography {
    self.titleLabel = [[UILabel alloc] init];
    self.titleLabel.text = @"TAURUS";
    self.titleLabel.textColor = UIColor.whiteColor;
    self.titleLabel.font = [UIFont systemFontOfSize:25 weight:UIFontWeightHeavy];
    self.titleLabel.textAlignment = NSTextAlignmentCenter;
    self.titleLabel.alpha = 0;
    self.titleLabel.adjustsFontSizeToFitWidth = YES;
    [self addSubview:self.titleLabel];

    self.versionLabel = [[UILabel alloc] init];
    self.versionLabel.text = @"2";
    self.versionLabel.textColor = [UIColor colorWithWhite:0.8 alpha:1];
    self.versionLabel.font = [UIFont systemFontOfSize:15 weight:UIFontWeightMedium];
    self.versionLabel.textAlignment = NSTextAlignmentCenter;
    self.versionLabel.alpha = 0;
    [self addSubview:self.versionLabel];
}

- (void)layoutSubviews {
    [super layoutSubviews];

    self.backgroundGradient.frame = self.bounds;
    self.topRibbon.frame = self.bounds;
    self.bottomRibbon.frame = self.bounds;

    CGFloat width = MIN(self.bounds.size.width * 0.58, 220);
    width = MAX(width, 160);

    CGFloat height = width;
    CGFloat logoY = self.bounds.size.height * 0.30;

    CGRect logoFrame = CGRectMake(
        (self.bounds.size.width - width) / 2,
        logoY,
        width,
        height
    );

    self.logoGradient.frame = logoFrame;
    self.logoGlow.frame = logoFrame;

    UIBezierPath *logoPath =
        [self createTaurusEmblemInRect:CGRectMake(0, 0, width, height)];

    self.logoMask.frame = CGRectMake(0, 0, width, height);
    self.logoMask.path = logoPath.CGPath;
    self.logoGlow.shadowPath = logoPath.CGPath;

    CGFloat screenWidth = self.bounds.size.width;
    CGFloat screenHeight = self.bounds.size.height;

    UIBezierPath *topPath = [UIBezierPath bezierPath];
    [topPath moveToPoint:CGPointMake(0, 0)];
    [topPath addCurveToPoint:CGPointMake(screenWidth, 0)
               controlPoint1:CGPointMake(screenWidth * 0.25, 35)
               controlPoint2:CGPointMake(screenWidth * 0.7, -25)];
    [topPath addLineToPoint:CGPointMake(screenWidth, 8)];
    [topPath addCurveToPoint:CGPointMake(0, 8)
               controlPoint1:CGPointMake(screenWidth * 0.7, -17)
               controlPoint2:CGPointMake(screenWidth * 0.25, 43)];
    [topPath closePath];

    self.topRibbonMask.frame = self.bounds;
    self.topRibbonMask.path = topPath.CGPath;

    UIBezierPath *bottomPath = [UIBezierPath bezierPath];
    [bottomPath moveToPoint:CGPointMake(0, screenHeight - 8)];
    [bottomPath addCurveToPoint:CGPointMake(screenWidth, screenHeight - 8)
                  controlPoint1:CGPointMake(screenWidth * 0.25, screenHeight - 45)
                  controlPoint2:CGPointMake(screenWidth * 0.7, screenHeight + 15)];
    [bottomPath addLineToPoint:CGPointMake(screenWidth, screenHeight)];
    [bottomPath addCurveToPoint:CGPointMake(0, screenHeight)
                  controlPoint1:CGPointMake(screenWidth * 0.7, screenHeight + 7)
                  controlPoint2:CGPointMake(screenWidth * 0.25, screenHeight - 53)];
    [bottomPath closePath];

    self.bottomRibbonMask.frame = self.bounds;
    self.bottomRibbonMask.path = bottomPath.CGPath;

    self.titleLabel.frame = CGRectMake(
        20,
        CGRectGetMaxY(logoFrame) + 22,
        screenWidth - 40,
        35
    );

    self.versionLabel.frame = CGRectMake(
        20,
        CGRectGetMaxY(self.titleLabel.frame),
        screenWidth - 40,
        24
    );
}

- (void)startAnimation {
    [UIView animateWithDuration:0.35 animations:^{
        self.alpha = 1;
    }];

    CABasicAnimation *logoReveal =
        [CABasicAnimation animationWithKeyPath:@"opacity"];
    logoReveal.fromValue = @0;
    logoReveal.toValue = @1;
    logoReveal.duration = 0.85;
    logoReveal.fillMode = kCAFillModeForwards;
    logoReveal.removedOnCompletion = NO;

    [self.logoGradient addAnimation:logoReveal forKey:@"logoReveal"];

    CABasicAnimation *glowPulse =
        [CABasicAnimation animationWithKeyPath:@"shadowOpacity"];
    glowPulse.fromValue = @0.15;
    glowPulse.toValue = @0.95;
    glowPulse.duration = 0.65;
    glowPulse.autoreverses = YES;
    glowPulse.repeatCount = 3;

    [self.logoGlow addAnimation:glowPulse forKey:@"glowPulse"];

    CABasicAnimation *ribbonPulse =
        [CABasicAnimation animationWithKeyPath:@"opacity"];
    ribbonPulse.fromValue = @0.35;
    ribbonPulse.toValue = @1;
    ribbonPulse.duration = 0.45;
    ribbonPulse.autoreverses = YES;
    ribbonPulse.repeatCount = 4;

    [self.topRibbon addAnimation:ribbonPulse forKey:@"topRibbonPulse"];
    [self.bottomRibbon addAnimation:ribbonPulse forKey:@"bottomRibbonPulse"];

    [UIView animateWithDuration:0.7
                          delay:0.65
                        options:UIViewAnimationOptionCurveEaseOut
                     animations:^{
        self.titleLabel.alpha = 1;
        self.versionLabel.alpha = 1;
    } completion:nil];

    [UIView animateWithDuration:0.65
                          delay:2.4
                        options:UIViewAnimationOptionCurveEaseInOut
                     animations:^{
        self.alpha = 0;
    } completion:^(BOOL finished) {
        [self removeFromSuperview];
    }];
}

@end
