#import "TaurusIntro.h"
#import "TaurusOnboarding.h"
#import <QuartzCore/QuartzCore.h>

@interface TaurusIntro ()

@property (nonatomic, strong) CAGradientLayer *backgroundGradient;
@property (nonatomic, strong) CAGradientLayer *ambientGlow;
@property (nonatomic, strong) CALayer *emblemContainer;
@property (nonatomic, strong) CAGradientLayer *lightSweep;
@property (nonatomic, strong) UILabel *wordmark;
@property (nonatomic, strong) UILabel *romanNumeral;
@property (nonatomic, strong) UIView *brandLine;

@end

@implementation TaurusIntro

+ (void)showInWindow:(UIWindow *)window {
    if (!window) return;

    dispatch_async(dispatch_get_main_queue(), ^{
        if (window.hidden || CGRectIsEmpty(window.bounds)) return;

        for (UIView *view in window.subviews) {
            if ([view isKindOfClass:[TaurusIntro class]]) return;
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
        [self setupEmblem];
        [self setupBranding];
    }

    return self;
}

#pragma mark - Background

- (void)setupBackground {
    self.backgroundGradient = [CAGradientLayer layer];
    self.backgroundGradient.colors = @[
        (__bridge id)[UIColor colorWithRed:0.008 green:0.009 blue:0.015 alpha:1].CGColor,
        (__bridge id)[UIColor colorWithRed:0.018 green:0.018 blue:0.028 alpha:1].CGColor,
        (__bridge id)[UIColor colorWithRed:0.002 green:0.003 blue:0.007 alpha:1].CGColor
    ];
    self.backgroundGradient.locations = @[@0, @0.52, @1];
    self.backgroundGradient.startPoint = CGPointMake(0.5, 0);
    self.backgroundGradient.endPoint = CGPointMake(0.5, 1);
    [self.layer addSublayer:self.backgroundGradient];

    self.ambientGlow = [CAGradientLayer layer];
    self.ambientGlow.type = kCAGradientLayerRadial;
    self.ambientGlow.colors = @[
        (__bridge id)[UIColor colorWithRed:0.27 green:0.30 blue:0.48 alpha:0.19].CGColor,
        (__bridge id)[UIColor colorWithRed:0.13 green:0.18 blue:0.32 alpha:0.09].CGColor,
        (__bridge id)[UIColor clearColor].CGColor
    ];
    self.ambientGlow.locations = @[@0, @0.48, @1];
    [self.layer addSublayer:self.ambientGlow];
}

#pragma mark - Emblem geometry

- (UIBezierPath *)leftHornPath {
    UIBezierPath *path = [UIBezierPath bezierPath];

    [path moveToPoint:CGPointMake(197, 205)];
    [path addCurveToPoint:CGPointMake(55, 188)
            controlPoint1:CGPointMake(145, 176)
            controlPoint2:CGPointMake(78, 177)];

    [path addCurveToPoint:CGPointMake(48, 91)
            controlPoint1:CGPointMake(18, 158)
            controlPoint2:CGPointMake(26, 119)];

    [path addCurveToPoint:CGPointMake(121, 24)
            controlPoint1:CGPointMake(68, 47)
            controlPoint2:CGPointMake(106, 15)];

    [path addCurveToPoint:CGPointMake(107, 91)
            controlPoint1:CGPointMake(132, 42)
            controlPoint2:CGPointMake(105, 65)];

    [path addCurveToPoint:CGPointMake(151, 146)
            controlPoint1:CGPointMake(103, 122)
            controlPoint2:CGPointMake(123, 137)];

    [path addCurveToPoint:CGPointMake(237, 190)
            controlPoint1:CGPointMake(185, 158)
            controlPoint2:CGPointMake(216, 176)];

    [path addCurveToPoint:CGPointMake(197, 205)
            controlPoint1:CGPointMake(252, 202)
            controlPoint2:CGPointMake(220, 211)];

    [path closePath];
    return path;
}

- (UIBezierPath *)centerFrontPath {
    UIBezierPath *path = [UIBezierPath bezierPath];

    [path moveToPoint:CGPointMake(196, 180)];
    [path addCurveToPoint:CGPointMake(296, 222)
            controlPoint1:CGPointMake(230, 179)
            controlPoint2:CGPointMake(278, 198)];

    [path addCurveToPoint:CGPointMake(307, 282)
            controlPoint1:CGPointMake(331, 244)
            controlPoint2:CGPointMake(323, 267)];

    [path addCurveToPoint:CGPointMake(248, 357)
            controlPoint1:CGPointMake(301, 329)
            controlPoint2:CGPointMake(270, 354)];

    [path addCurveToPoint:CGPointMake(200, 376)
            controlPoint1:CGPointMake(225, 367)
            controlPoint2:CGPointMake(211, 376)];

    [path addCurveToPoint:CGPointMake(151, 350)
            controlPoint1:CGPointMake(184, 376)
            controlPoint2:CGPointMake(163, 365)];

    [path addCurveToPoint:CGPointMake(112, 286)
            controlPoint1:CGPointMake(128, 330)
            controlPoint2:CGPointMake(106, 310)];

    [path addCurveToPoint:CGPointMake(155, 218)
            controlPoint1:CGPointMake(115, 260)
            controlPoint2:CGPointMake(133, 232)];

    [path addCurveToPoint:CGPointMake(196, 180)
            controlPoint1:CGPointMake(169, 202)
            controlPoint2:CGPointMake(180, 185)];

    [path closePath];
    return path;
}

- (UIBezierPath *)crossingPath {
    UIBezierPath *path = [UIBezierPath bezierPath];

    [path moveToPoint:CGPointMake(194, 177)];
    [path addCurveToPoint:CGPointMake(347, 187)
            controlPoint1:CGPointMake(250, 151)
            controlPoint2:CGPointMake(315, 162)];

    [path addCurveToPoint:CGPointMake(354, 246)
            controlPoint1:CGPointMake(382, 211)
            controlPoint2:CGPointMake(373, 231)];

    [path addCurveToPoint:CGPointMake(281, 284)
            controlPoint1:CGPointMake(330, 265)
            controlPoint2:CGPointMake(302, 282)];

    [path addCurveToPoint:CGPointMake(202, 238)
            controlPoint1:CGPointMake(254, 284)
            controlPoint2:CGPointMake(227, 262)];

    [path addCurveToPoint:CGPointMake(125, 284)
            controlPoint1:CGPointMake(178, 260)
            controlPoint2:CGPointMake(151, 281)];

    [path addCurveToPoint:CGPointMake(52, 246)
            controlPoint1:CGPointMake(102, 281)
            controlPoint2:CGPointMake(74, 264)];

    [path addCurveToPoint:CGPointMake(58, 187)
            controlPoint1:CGPointMake(29, 231)
            controlPoint2:CGPointMake(19, 209)];

    [path addCurveToPoint:CGPointMake(194, 177)
            controlPoint1:CGPointMake(103, 161)
            controlPoint2:CGPointMake(155, 151)];

    [path closePath];
    return path;
}

- (UIBezierPath *)lowerLeftPath {
    UIBezierPath *path = [UIBezierPath bezierPath];

    [path moveToPoint:CGPointMake(190, 220)];
    [path addCurveToPoint:CGPointMake(147, 348)
            controlPoint1:CGPointMake(171, 254)
            controlPoint2:CGPointMake(132, 310)];

    [path addCurveToPoint:CGPointMake(200, 376)
            controlPoint1:CGPointMake(158, 373)
            controlPoint2:CGPointMake(181, 382)];
    [path addCurveToPoint:CGPointMake(230, 336)
            controlPoint1:CGPointMake(219, 370)
            controlPoint2:CGPointMake(230, 354)];

    [path addCurveToPoint:CGPointMake(190, 220)
            controlPoint1:CGPointMake(237, 291)
            controlPoint2:CGPointMake(217, 249)];

    [path closePath];
    return path;
}

- (UIBezierPath *)lowerRightPath {
    UIBezierPath *path = [UIBezierPath bezierPath];

    [path moveToPoint:CGPointMake(210, 220)];
    [path addCurveToPoint:CGPointMake(253, 348)
            controlPoint1:CGPointMake(229, 254)
            controlPoint2:CGPointMake(267, 310)];

    [path addCurveToPoint:CGPointMake(200, 376)
            controlPoint1:CGPointMake(242, 373)
            controlPoint2:CGPointMake(220, 382)];

    [path addCurveToPoint:CGPointMake(170, 336)
            controlPoint1:CGPointMake(181, 370)
            controlPoint2:CGPointMake(170, 354)];

    [path addCurveToPoint:CGPointMake(210, 220)
            controlPoint1:CGPointMake(164, 291)
            controlPoint2:CGPointMake(184, 249)];

    [path closePath];
    return path;
}

#pragma mark - Glass layers

- (void)addGlassShape:(UIBezierPath *)path
            container:(CALayer *)container
                tint:(UIColor *)tint
           highlight:(UIColor *)highlight
               shade:(UIColor *)shade
            lineWidth:(CGFloat)lineWidth {

    CAGradientLayer *surface = [CAGradientLayer layer];
    surface.frame = CGRectMake(0, 0, 400, 400);
    surface.startPoint = CGPointMake(0.08, 0.05);
    surface.endPoint = CGPointMake(0.92, 0.95);
    surface.colors = @[
        (__bridge id)highlight.CGColor,
        (__bridge id)tint.CGColor,
        (__bridge id)shade.CGColor,
        (__bridge id)[UIColor colorWithWhite:0.8 alpha:0.28].CGColor
    ];
    surface.locations = @[@0, @0.28, @0.72, @1];

    CAShapeLayer *mask = [CAShapeLayer layer];
    mask.frame = CGRectMake(0, 0, 400, 400);
    mask.path = path.CGPath;
    mask.fillColor = UIColor.whiteColor.CGColor;
    surface.mask = mask;

    [container addSublayer:surface];

    CAShapeLayer *edge = [CAShapeLayer layer];
    edge.frame = CGRectMake(0, 0, 400, 400);
    edge.path = path.CGPath;
    edge.fillColor = UIColor.clearColor.CGColor;
    edge.strokeColor = [UIColor colorWithWhite:1 alpha:0.78].CGColor;
    edge.lineWidth = lineWidth;
    edge.lineJoin = kCALineJoinRound;
    edge.lineCap = kCALineCapRound;
    edge.shadowColor = [UIColor colorWithWhite:1 alpha:1].CGColor;
    edge.shadowOpacity = 0.42;
    edge.shadowRadius = 5;
    edge.shadowOffset = CGSizeZero;

    [container addSublayer:edge];

    CAShapeLayer *innerEdge = [CAShapeLayer layer];
    innerEdge.frame = CGRectMake(0, 0, 400, 400);
    innerEdge.path = path.CGPath;
    innerEdge.fillColor = UIColor.clearColor.CGColor;
    innerEdge.strokeColor =
        [UIColor colorWithRed:0.65 green:0.76 blue:1 alpha:0.25].CGColor;
    innerEdge.lineWidth = lineWidth * 3.2;

    [container addSublayer:innerEdge];
}

- (void)setupEmblem {
    self.emblemContainer = [CALayer layer];
    self.emblemContainer.bounds = CGRectMake(0, 0, 400, 400);
    self.emblemContainer.opacity = 0;

    [self.layer addSublayer:self.emblemContainer];

    UIColor *glassTint =
        [UIColor colorWithRed:0.62 green:0.66 blue:0.76 alpha:0.42];
    UIColor *glassHighlight =
        [UIColor colorWithWhite:1 alpha:0.83];
    UIColor *glassShade =
        [UIColor colorWithRed:0.035 green:0.04 blue:0.065 alpha:0.92];

    UIBezierPath *leftHorn = [self leftHornPath];

    UIBezierPath *rightHorn = [leftHorn copy];
    CGAffineTransform mirror =
        CGAffineTransformMakeTranslation(400, 0);
    mirror = CGAffineTransformScale(mirror, -1, 1);
    [rightHorn applyTransform:mirror];

    [self addGlassShape:leftHorn
              container:self.emblemContainer
                   tint:glassTint
              highlight:glassHighlight
                  shade:glassShade
              lineWidth:2.4];

    [self addGlassShape:rightHorn
              container:self.emblemContainer
                   tint:glassTint
              highlight:glassHighlight
                  shade:glassShade
              lineWidth:2.4];

    [self addGlassShape:[self centerFrontPath]
              container:self.emblemContainer
                   tint:[UIColor colorWithWhite:0.48 alpha:0.55]
              highlight:[UIColor colorWithWhite:1 alpha:0.92]
                  shade:[UIColor colorWithWhite:0.025 alpha:0.92]
              lineWidth:2.6];

    [self addGlassShape:[self crossingPath]
              container:self.emblemContainer
                   tint:[UIColor colorWithWhite:0.60 alpha:0.48]
              highlight:[UIColor colorWithWhite:1 alpha:0.95]
                  shade:[UIColor colorWithWhite:0.035 alpha:0.9]
              lineWidth:2.4];

    [self addGlassShape:[self lowerLeftPath]
              container:self.emblemContainer
                   tint:[UIColor colorWithWhite:0.55 alpha:0.48]
              highlight:[UIColor colorWithWhite:1 alpha:0.86]
                  shade:[UIColor colorWithWhite:0.025 alpha:0.94]
              lineWidth:2.4];

    [self addGlassShape:[self lowerRightPath]
              container:self.emblemContainer
                   tint:[UIColor colorWithWhite:0.62 alpha:0.48]
              highlight:[UIColor colorWithWhite:1 alpha:0.9]
                  shade:[UIColor colorWithWhite:0.025 alpha:0.94]
              lineWidth:2.4];

    UIBezierPath *combined = [UIBezierPath bezierPath];
    [combined appendPath:leftHorn];
    [combined appendPath:rightHorn];
    [combined appendPath:[self centerFrontPath]];
    [combined appendPath:[self crossingPath]];
    [combined appendPath:[self lowerLeftPath]];
    [combined appendPath:[self lowerRightPath]];

    CAShapeLayer *shineMask = [CAShapeLayer layer];
    shineMask.frame = CGRectMake(0, 0, 400, 400);
    shineMask.path = combined.CGPath;
    shineMask.fillColor = UIColor.whiteColor.CGColor;

    self.lightSweep = [CAGradientLayer layer];
    self.lightSweep.frame = CGRectMake(-400, 0, 800, 400);
    self.lightSweep.startPoint = CGPointMake(0, 0.5);
    self.lightSweep.endPoint = CGPointMake(1, 0.5);
    self.lightSweep.colors = @[
        (__bridge id)[UIColor colorWithWhite:1 alpha:0].CGColor,
        (__bridge id)[UIColor colorWithWhite:1 alpha:0.38].CGColor,
        (__bridge id)[UIColor colorWithRed:0.68 green:0.79 blue:1 alpha:0.28].CGColor,
        (__bridge id)[UIColor colorWithWhite:1 alpha:0].CGColor
    ];
    self.lightSweep.locations = @[@0, @0.42, @0.55, @1];
    self.lightSweep.mask = shineMask;

    [self.emblemContainer addSublayer:self.lightSweep];
}

#pragma mark - Branding

- (void)setupBranding {
    self.wordmark = [[UILabel alloc] init];
    self.wordmark.textAlignment = NSTextAlignmentCenter;
    self.wordmark.textColor = [UIColor colorWithWhite:0.94 alpha:1];
    self.wordmark.font =
        [UIFont systemFontOfSize:25 weight:UIFontWeightLight];
    self.wordmark.attributedText = [[NSAttributedString alloc]
        initWithString:@"TAURUS"
        attributes:@{
            NSKernAttributeName: @7.0,
            NSForegroundColorAttributeName:
                [UIColor colorWithWhite:0.94 alpha:1],
            NSFontAttributeName:
                [UIFont systemFontOfSize:25 weight:UIFontWeightLight]
        }];
    self.wordmark.alpha = 0;
    self.wordmark.layer.shadowColor = UIColor.whiteColor.CGColor;
    self.wordmark.layer.shadowOpacity = 0.22;
    self.wordmark.layer.shadowRadius = 9;
    self.wordmark.layer.shadowOffset = CGSizeZero;
    [self addSubview:self.wordmark];

    self.romanNumeral = [[UILabel alloc] init];
    self.romanNumeral.text = @"II";
    self.romanNumeral.textAlignment = NSTextAlignmentCenter;
    self.romanNumeral.textColor =
        [UIColor colorWithRed:0.72 green:0.79 blue:0.94 alpha:1];
    self.romanNumeral.font =
        [UIFont systemFontOfSize:13 weight:UIFontWeightMedium];
    self.romanNumeral.alpha = 0;
    [self addSubview:self.romanNumeral];

    self.brandLine = [[UIView alloc] init];
    self.brandLine.backgroundColor =
        [UIColor colorWithRed:0.52 green:0.62 blue:0.82 alpha:0.65];
    self.brandLine.alpha = 0;
    [self addSubview:self.brandLine];
}

#pragma mark - Layout

- (void)layoutSubviews {
    [super layoutSubviews];

    self.backgroundGradient.frame = self.bounds;

    CGFloat width = self.bounds.size.width;
    CGFloat height = self.bounds.size.height;

    self.ambientGlow.frame = CGRectMake(
        width * 0.05,
        height * 0.13,
        width * 0.9,
        height * 0.72
    );

    CGFloat emblemSize = MIN(width * 0.91, 390);
    emblemSize = MIN(emblemSize, height * 0.45);

    CGFloat centerY = height * 0.405;

    self.emblemContainer.position =
        CGPointMake(width * 0.5, centerY);

    self.emblemContainer.transform =
        CATransform3DMakeScale(emblemSize / 400.0,
                               emblemSize / 400.0,
                               1);

    CGFloat brandY = centerY + emblemSize * 0.53;

    self.wordmark.frame = CGRectMake(
        12, brandY, width - 24, 39
    );

    self.brandLine.frame = CGRectMake(
        width * 0.39,
        CGRectGetMaxY(self.wordmark.frame) + 7,
        width * 0.22,
        1
    );

    self.romanNumeral.frame = CGRectMake(
        20,
        CGRectGetMaxY(self.brandLine.frame) + 7,
        width - 40,
        20
    );
}

#pragma mark - Animation

- (void)startAnimation {
    self.emblemContainer.opacity = 0;

    self.emblemContainer.transform =
        CATransform3DMakeScale(0.86, 0.86, 1);

    [UIView animateWithDuration:0.45
                          delay:0
                        options:UIViewAnimationOptionCurveEaseOut
                     animations:^{
        self.alpha = 1;
    } completion:nil];

    CABasicAnimation *reveal =
        [CABasicAnimation animationWithKeyPath:@"opacity"];
    reveal.fromValue = @0;
    reveal.toValue = @1;
    reveal.duration = 1.05;
    reveal.timingFunction =
        [CAMediaTimingFunction functionWithName:
            kCAMediaTimingFunctionEaseOut];

    [self.emblemContainer addAnimation:reveal
                                 forKey:@"emblemReveal"];
    self.emblemContainer.opacity = 1;

    CABasicAnimation *scale =
        [CABasicAnimation animationWithKeyPath:@"transform.scale"];
    scale.fromValue = @0.86;
    scale.toValue = @1;
    scale.duration = 1.2;
    scale.timingFunction =
        [CAMediaTimingFunction functionWithName:
            kCAMediaTimingFunctionEaseOut];

    [self.emblemContainer addAnimation:scale
                                 forKey:@"emblemScale"];

    CABasicAnimation *sweep =
        [CABasicAnimation animationWithKeyPath:@"position.x"];
    sweep.fromValue = @(-400);
    sweep.toValue = @(800);
    sweep.duration = 1.8;
    sweep.beginTime = CACurrentMediaTime() + 0.5;
    sweep.fillMode = kCAFillModeForwards;
    sweep.removedOnCompletion = NO;

    [self.lightSweep addAnimation:sweep
                           forKey:@"glassReflection"];

    [UIView animateWithDuration:0.8
                          delay:1.0
                        options:UIViewAnimationOptionCurveEaseOut
                     animations:^{
        self.wordmark.alpha = 1;
        self.brandLine.alpha = 1;
        self.romanNumeral.alpha = 1;
    } completion:nil];

    [UIView animateWithDuration:0.7
                          delay:3.0
                        options:UIViewAnimationOptionCurveEaseInOut
                     animations:^{
        self.alpha = 0;
    } completion:^(BOOL finished) {

        UIWindow *spotifyWindow = self.window;

        [self removeFromSuperview];

        if (finished && spotifyWindow) {
            [TaurusOnboarding showIfNeededInWindow:spotifyWindow];
        }
    }];
}

@end