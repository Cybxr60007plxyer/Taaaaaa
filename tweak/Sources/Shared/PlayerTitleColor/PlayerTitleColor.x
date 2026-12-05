#import <QuartzCore/QuartzCore.h>
#import <CoreText/CoreText.h>
#import <math.h>
#import <objc/runtime.h>
#import "Core/SGCore.h"
#import "Shared/Player/PlayerState.h"
#import "Shared/LocalFiles/LocalFiles.h"
#import "PlayerTitleColor.h"

static char kSGTitleGradientKey;
static char kSGTitleMaskKey;

static BOOL sgIsPlayerTitle(UILabel *label) {
    if (!label) return NO;
    if ([label.accessibilityIdentifier isEqualToString:@"now-playing-title-label"]) return YES;

    // Spotify's redesigned player can expose the title as a TrackInfoInput
    // label without the legacy accessibility identifier.
    SPTPlayerState *state = SGPlayerState();
    SPTPlayerTrack *track = state.track;
    if (!track) return NO;

    NSString *visible = label.text ?: label.accessibilityLabel ?: @"";
    if (!visible.length) return NO;

    if ([visible isEqualToString:track.trackTitle]) return YES;

    NSDictionary *metadata = [track.metadata isKindOfClass:NSDictionary.class]
        ? track.metadata : nil;
    NSString *albumURI = [metadata[@"album_uri"] isKindOfClass:NSString.class]
        ? metadata[@"album_uri"] : nil;
    NSDictionary *edit = SGTrackEditFor(SGURIString(track.URI), albumURI);
    NSString *editedTitle = [edit[@"title"] isKindOfClass:NSString.class]
        ? edit[@"title"] : nil;
    return editedTitle.length && [visible isEqualToString:editedTitle];
}

static UIColor *sgSelectedTitleColor(void) {
    NSInteger rgb = SGInt(SGKeyPlayerTitleColor, 0xFFFFFF);
    return [UIColor colorWithRed:((rgb >> 16) & 255) / 255.0
                           green:((rgb >> 8) & 255) / 255.0
                            blue:(rgb & 255) / 255.0 alpha:1];
}

static void sgApplyPlayerTitleColor(UILabel *label) {
    if (!sgIsPlayerTitle(label)) return;
    CAGradientLayer *gradient = objc_getAssociatedObject(label, &kSGTitleGradientKey);
    CATextLayer *mask = objc_getAssociatedObject(label, &kSGTitleMaskKey);

    if (SGInt(SGKeyPlayerTitleColorMode, 0) == 1) {
        if (!gradient) {
            gradient = [CAGradientLayer layer];
            gradient.colors = @[
                (id)[UIColor colorWithRed:1 green:0.12 blue:0.35 alpha:1].CGColor,
                (id)[UIColor colorWithRed:1 green:0.68 blue:0.12 alpha:1].CGColor,
                (id)[UIColor colorWithRed:0.25 green:0.95 blue:0.48 alpha:1].CGColor,
                (id)[UIColor colorWithRed:0.18 green:0.62 blue:1 alpha:1].CGColor,
                (id)[UIColor colorWithRed:0.72 green:0.28 blue:1 alpha:1].CGColor,
                (id)[UIColor colorWithRed:1 green:0.12 blue:0.35 alpha:1].CGColor
            ];
            gradient.startPoint = CGPointMake(0, 0.5);
            gradient.endPoint = CGPointMake(1, 0.5);
            [label.layer addSublayer:gradient];
            objc_setAssociatedObject(label, &kSGTitleGradientKey, gradient, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
            mask = [CATextLayer layer];
            gradient.mask = mask;
            objc_setAssociatedObject(label, &kSGTitleMaskKey, mask, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
            CABasicAnimation *animation = [CABasicAnimation animationWithKeyPath:@"colors"];
            animation.fromValue = gradient.colors;
            animation.toValue = @[
                (id)[UIColor colorWithRed:0.18 green:0.62 blue:1 alpha:1].CGColor,
                (id)[UIColor colorWithRed:0.72 green:0.28 blue:1 alpha:1].CGColor,
                (id)[UIColor colorWithRed:1 green:0.12 blue:0.35 alpha:1].CGColor,
                (id)[UIColor colorWithRed:1 green:0.68 blue:0.12 alpha:1].CGColor,
                (id)[UIColor colorWithRed:0.25 green:0.95 blue:0.48 alpha:1].CGColor,
                (id)[UIColor colorWithRed:0.18 green:0.62 blue:1 alpha:1].CGColor
            ];
            animation.duration = 3.5;
            animation.autoreverses = YES;
            animation.repeatCount = HUGE_VALF;
            [gradient addAnimation:animation forKey:@"taurus.title.rainbow"];
        }
        gradient.frame = label.bounds;
        mask.frame = gradient.bounds;
        mask.contentsScale = UIScreen.mainScreen.scale;
        mask.string = label.text ?: @"";
        CTFontRef font = CTFontCreateWithName((__bridge CFStringRef)label.font.fontName, label.font.pointSize, NULL);
        if (font) { mask.font = font; CFRelease(font); }
        mask.fontSize = label.font.pointSize;
        mask.alignmentMode = label.textAlignment == NSTextAlignmentCenter ? kCAAlignmentCenter :
                             (label.textAlignment == NSTextAlignmentRight ? kCAAlignmentRight : kCAAlignmentLeft);
        label.textColor = UIColor.clearColor;
    } else {
        if (gradient) [gradient removeFromSuperlayer];
        objc_setAssociatedObject(label, &kSGTitleGradientKey, nil, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
        objc_setAssociatedObject(label, &kSGTitleMaskKey, nil, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
        label.textColor = sgSelectedTitleColor();
    }
}

%hook UILabel
- (void)layoutSubviews {
    %orig;
    sgApplyPlayerTitleColor(self);
}
- (void)setText:(NSString *)text {
    %orig;
    if (sgIsPlayerTitle(self)) sgApplyPlayerTitleColor(self);
}
- (void)setTextColor:(UIColor *)color {
    if (!sgIsPlayerTitle(self)) { %orig; return; }
    if (SGInt(SGKeyPlayerTitleColorMode, 0) == 1) %orig(UIColor.clearColor);
    else %orig(sgSelectedTitleColor());
}
%end

%ctor {
    %init;
    [NSNotificationCenter.defaultCenter addObserverForName:SGPlayerTitleColorDidChangeNotification
        object:nil queue:NSOperationQueue.mainQueue usingBlock:^(NSNotification *note) {
            for (UIScene *scene in UIApplication.sharedApplication.connectedScenes) {
                if (![scene isKindOfClass:UIWindowScene.class]) continue;
                UIWindowScene *windowScene = (UIWindowScene *)scene;
                for (UIWindow *window in windowScene.windows) {
                    SGForEachView(window, ^(UIView *view) {
                        if ([view isKindOfClass:UILabel.class]) sgApplyPlayerTitleColor((UILabel *)view);
                    });
                }
            }
        }];
}
