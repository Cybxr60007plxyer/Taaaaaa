#import "TaurusIntro.h"
#import <QuartzCore/QuartzCore.h>

@interface TaurusIntro ()

@property (nonatomic, strong) UIImageView *logoView;
@property (nonatomic, strong) UILabel *titleLabel;
@property (nonatomic, strong) CAGradientLayer *rainbowLayer;
@property (nonatomic, strong) CAShapeLayer *ringMask;

@end

@implementation TaurusIntro

+ (void)showIfNeeded {
    dispatch_async(dispatch_get_main_queue(), ^{
        UIApplication *app = UIApplication.sharedApplication;
        UIWindow *window = nil;

        for (UIWindow *candidate in app.windows) {
            if (candidate.isKeyWindow) {
                window = candidate;
                break;
            }
        }

        if (!window) return;

        TaurusIntro *intro = [[TaurusIntro alloc] initWithFrame:window.bounds];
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
        self.alpha = 1.0;

        [self setupLogo];
        [self setupTitle];
        [self setupRainbow];
    }

    return self;
}

- (void)setupLogo {
    UIImage *logo = [UIImage imageNamed:@"Taurus2Icon"];

    if (!logo) {
        NSString *path = [[NSBundle mainBundle]
            pathForResource:@"Taurus2Icon"
            ofType:@"png"];

        if (path) {
            logo = [UIImage imageWithContentsOfFile:path];
        }
    }

    self.logoView = [[UIImageView alloc] initWithImage:logo];
    self.logoView.contentMode = UIViewContentModeScaleAspectFit;
    self.logoView.clipsToBounds = YES;
    self.logoView.layer.cornerRadius = 25;
    self.logoView.alpha = 0;
    self.logoView.transform = CGAffineTransformMakeScale(0.65, 0.65);

    [self addSubview:self.logoView];
}

- (void)setupTitle {
    self.titleLabel = [[UILabel alloc] init];
    self.titleLabel.text = @"TAURUS 2";
    self.titleLabel.textColor = UIColor.whiteColor;
    self.titleLabel.font = [UIFont systemFontOfSize:23
                                              weight:UIFontWeightBold];
    self.titleLabel.textAlignment = NSTextAlignmentCenter;
    self.titleLabel.alpha = 0;
    self.titleLabel.layer.shadowColor = UIColor.whiteColor.CGColor;
    self.titleLabel.layer.shadowOpacity = 0.35;
    self.titleLabel.layer.shadowRadius = 12;

    [self addSubview:self.titleLabel];
}

- (void)setupRainbow {
    self.rainbowLayer = [CAGradientLayer layer];

    self.rainbowLayer.colors = @[
        (__bridge id)[UIColor colorWithRed:1.0 green:0.1 blue:0.4 alpha:1].CGColor,
        (__bridge id)[UIColor colorWithRed:0.6 green:0.1 blue:1.0 alpha:1].CGColor,
        (__bridge id)[UIColor colorWithRed:0.1 green:0.4 blue:1.0 alpha:1].CGColor,
        (__bridge id)[UIColor colorWithRed:0.1 green:1.0 blue:0.8 alpha:1].CGColor,
        (__bridge id)[UIColor colorWithRed:1.0 green:0.8 blue:0.1 alpha:1].CGColor,
        (__bridge id)[UIColor colorWithRed:1.0 green:0.1 blue:0.4 alpha:1].CGColor
    ];

    self.rainbowLayer.startPoint = CGPointMake(0, 0);
    self.rainbowLayer.endPoint = CGPointMake(1, 1);
    self.rainbowLayer.opacity = 0.95;

    self.ringMask = [CAShapeLayer layer];
    self.ringMask.fillColor = UIColor.clearColor.CGColor;
    self.ringMask.strokeColor = UIColor.whiteColor.CGColor;
    self.ringMask.lineWidth = 4;

    self.rainbowLayer.mask = self.ringMask;
    [self.layer addSublayer:self.rainbowLayer];

    CABasicAnimation *colors =
        [CABasicAnimation animationWithKeyPath:@"colors"];

    colors.fromValue = self.rainbowLayer.colors;
    colors.toValue = @[
        (__bridge id)[UIColor colorWithRed:0.1 green:1 blue:0.8 alpha:1].CGColor,
        (__bridge id)[UIColor colorWithRed:1 green:0.1 blue:0.4 alpha:1].CGColor,
        (__bridge id)[UIColor colorWithRed:1 green:0.8 blue:0.1 alpha:1].CGColor,
        (__bridge id)[UIColor colorWithRed:0.1 green:0.4 blue:1 alpha:1].CGColor,
        (__bridge id)[UIColor colorWithRed:0.6 green:0.1 blue:1 alpha:1].CGColor,
        (__bridge id)[UIColor colorWithRed:0.1 green:1 blue:0.8 alpha:1].CGColor
    ];

    colors.duration = 1.1;
    colors.repeatCount = HUGE_VALF;
    colors.autoreverses = YES;

    [self.rainbowLayer addAnimation:colors forKey:@"rainbowColors"];
}

- (void)layoutSubviews {
    [super layoutSubviews];

    CGFloat centerX = CGRectGetMidX(self.bounds);
    CGFloat centerY = CGRectGetMidY(self.bounds);

    CGFloat ringSize = 154;
    CGFloat logoSize = 112;

    self.rainbowLayer.frame = CGRectMake(
        centerX - ringSize / 2,
        centerY - ringSize / 2 - 12,
        ringSize,
        ringSize
    );

    self.ringMask.frame = self.rainbowLayer.bounds;
    self.ringMask.path = [UIBezierPath
        bezierPathWithOvalInRect:CGRectInset(
            self.ringMask.bounds, 4, 4
        )].CGPath;

    self.logoView.frame = CGRectMake(
        centerX - logoSize / 2,
        centerY - logoSize / 2 - 12,
        logoSize,
        logoSize
    );

    self.titleLabel.frame = CGRectMake(
        20,
        centerY + 83,
        self.bounds.size.width - 40,
        36
    );
}

- (void)startAnimation {
    [UIView animateWithDuration:0.75
                          delay:0.12
         usingSpringWithDamping:0.78
          initialSpringVelocity:0.4
                        options:UIViewAnimationOptionCurveEaseOut
                     animations:^{
        self.logoView.alpha = 1;
        self.logoView.transform = CGAffineTransformIdentity;
        self.titleLabel.alpha = 1;
    } completion:nil];

    dispatch_after(
        dispatch_time(DISPATCH_TIME_NOW, (int64_t)(2.35 * NSEC_PER_SEC)),
        dispatch_get_main_queue(), ^{
            [UIView animateWithDuration:0.45 animations:^{
                self.alpha = 0;
            } completion:^(BOOL finished) {
                [self removeFromSuperview];
            }];
        }
    );
}

@end