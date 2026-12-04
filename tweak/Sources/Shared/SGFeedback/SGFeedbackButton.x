#import <UIKit/UIKit.h>
#import <objc/runtime.h>
#import "Core/SGCore.h"
#import "SGFeedbackPage.h"

extern BOOL SGRedesignedUI(void);
extern UIViewController *SGTopController(void);

static char kFeedbackGlassKey;
static char kFeedbackHomeBtnKey;

static void openFeedbackPage(void) {
    UIViewController *host = SGTopController();
    if (!host) return;
    SGFeedbackPage *page = [SGFeedbackPage new];
    page.modalPresentationStyle = UIModalPresentationPageSheet;
    [host presentViewController:page animated:YES completion:nil];
}

@interface SGFeedbackActionTarget : NSObject
@end

@implementation SGFeedbackActionTarget
- (void)handleFeedbackTap:(id)sender {
    openFeedbackPage();
}
@end

static SGFeedbackActionTarget *sg_feedbackTarget;

static SGFeedbackActionTarget *feedbackTarget(void) {
    if (!sg_feedbackTarget) {
        sg_feedbackTarget = [SGFeedbackActionTarget new];
    }
    return sg_feedbackTarget;
}

static void applyGlassPill(UIButton *btn) {
    UIView *existing = objc_getAssociatedObject(btn, &kFeedbackGlassKey);
    if (existing.superview == btn) return;

    UIView *pill;
    if (@available(iOS 26.0, *)) {
        pill = [[UIVisualEffectView alloc] initWithEffect:SGGlassEffect()];
    } else {
        pill = [[UIVisualEffectView alloc] initWithEffect:[UIBlurEffect effectWithStyle:UIBlurEffectStyleSystemThinMaterialDark]];
    }
    pill.frame = btn.bounds;
    pill.userInteractionEnabled = NO;
    pill.accessibilityElementsHidden = YES;
    pill.layer.cornerRadius = btn.bounds.size.height * 0.5;
    pill.layer.cornerCurve = kCACornerCurveContinuous;
    pill.clipsToBounds = YES;
    pill.autoresizingMask = UIViewAutoresizingFlexibleWidth | UIViewAutoresizingFlexibleHeight;
    [btn insertSubview:pill atIndex:0];
    objc_setAssociatedObject(btn, &kFeedbackGlassKey, pill, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
}

UIButton *SGMakeFeedbackPillButton(void) {
    UIButton *btn = [UIButton buttonWithType:UIButtonTypeSystem];
    btn.frame = CGRectMake(0, 0, 98, 30);
    applyGlassPill(btn);

    UIImageView *icon = [[UIImageView alloc] initWithImage:[UIImage systemImageNamed:@"ladybug"]];
    icon.tintColor = UIColor.whiteColor;
    icon.frame = CGRectMake(10, 7, 16, 16);
    icon.contentMode = UIViewContentModeScaleAspectFit;
    icon.userInteractionEnabled = NO;
    [btn addSubview:icon];

    UILabel *label = [UILabel new];
    label.text = @"Feedback";
    label.textColor = UIColor.whiteColor;
    label.font = [UIFont systemFontOfSize:12 weight:UIFontWeightSemibold];
    label.frame = CGRectMake(30, 0, 62, 30);
    label.userInteractionEnabled = NO;
    [btn addSubview:label];

    [btn addTarget:feedbackTarget() action:@selector(handleFeedbackTap:) forControlEvents:UIControlEventTouchUpInside];
    return btn;
}

static void attachFeedbackButtonNearTitle(UIView *container) {
    if (!container || container.bounds.size.width <= 0 || container.bounds.size.height <= 0) return;

    UILabel *homeLabel = nil;
    for (UIView *sub in container.subviews) {
        if ([sub isKindOfClass:UILabel.class]) {
            UILabel *lbl = (UILabel *)sub;
            if ([lbl.text isEqualToString:@"Home"]) {
                homeLabel = lbl;
                break;
            }
        }
    }
    if (!homeLabel) return;

    UIButton *btn = objc_getAssociatedObject(container, &kFeedbackHomeBtnKey);
    if (!btn) {
        btn = SGMakeFeedbackPillButton();
        objc_setAssociatedObject(container, &kFeedbackHomeBtnKey, btn, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    }
    if (btn.superview != container) {
        [container addSubview:btn];
    }

    CGFloat btnW = CGRectGetWidth(btn.bounds);
    CGFloat btnH = CGRectGetHeight(btn.bounds);
    CGFloat x = CGRectGetMaxX(homeLabel.frame) + 12;
    CGFloat maxX = CGRectGetMaxX(container.bounds) - 96;
    if (x + btnW > maxX) {
        x = MAX(CGRectGetMinX(container.bounds) + 16, maxX - btnW);
    }
    CGFloat y = CGRectGetMidY(homeLabel.frame) - btnH * 0.5;
    btn.frame = CGRectMake(x, y, btnW, btnH);
}

%hook UIView

- (void)layoutSubviews {
    %orig;
    if (!SGRedesignedUI()) return;
    NSString *cls = NSStringFromClass([self class]);
    if ([cls containsString:@"Home"] || [cls containsString:@"Header"] || [cls containsString:@"Navigation"]) {
        attachFeedbackButtonNearTitle(self);
    }
}

%end

%ctor {
    if (!SGRedesignedUI()) return;
    %init;
}