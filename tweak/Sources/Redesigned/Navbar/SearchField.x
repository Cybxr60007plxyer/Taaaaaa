#import "Core/SGCore.h"
#import "Diagnostics/Diagnostics.h"

@interface UIView (SGEncoreIcon)
- (void)setForegroundColor:(UIColor *)color;
@end

static char kStyledKey;
static __weak UIView *sg_searchField;

static BOOL isSearchField(UIView *button) {
    if ([button.accessibilityIdentifier isEqualToString:@"SearchHeaderFind.SearchBar"]) return YES;
    return SGIsLightColor(button.layer.backgroundColor);
}

static void fitLabelInsidePill(UILabel *label, UIView *pill) {
    if (!label || !pill) return;
    label.textColor = UIColor.whiteColor;
    label.clipsToBounds = YES;
    label.layer.masksToBounds = YES;
    label.numberOfLines = 1;
    label.lineBreakMode = NSLineBreakByTruncatingTail;
    label.adjustsFontSizeToFitWidth = YES;
    label.minimumScaleFactor = 0.72;

    CGFloat pad = 16.0;
    CGFloat maxW = MAX(0.0, pill.bounds.size.width - pad * 2.0);
    CGFloat maxH = MAX(0.0, pill.bounds.size.height);
    if (maxW <= 0 || maxH <= 0) return;

    CGSize fitting = [label sizeThatFits:CGSizeMake(maxW, maxH)];
    CGFloat w = MIN(maxW, ceil(fitting.width));
    CGFloat h = MIN(maxH, ceil(fitting.height > 0 ? fitting.height : maxH));
    CGFloat x = (pill.bounds.size.width - w) / 2.0;
    CGFloat y = (pill.bounds.size.height - h) / 2.0;

    CGRect targetInPill = CGRectMake(x, y, w, h);
    CGRect targetInSuper = [pill convertRect:targetInPill toView:label.superview ?: pill];
    if (!CGRectEqualToRect(label.frame, targetInSuper)) {
        label.frame = targetInSuper;
    }
}

static void whiten(UIView *view, UIView *pill) {
    if ([view isKindOfClass:UILabel.class]) {
        fitLabelInsidePill((UILabel *)view, pill);
    } else if ([NSStringFromClass(view.class) containsString:@"IconView"]) {
        if ([view respondsToSelector:@selector(setForegroundColor:)]) [view setForegroundColor:UIColor.whiteColor];
        else view.tintColor = UIColor.whiteColor;
    }
}

static void styleSearchField(UIView *button) {
    CGSize size = button.bounds.size;
    if (size.width < 80 || size.height < 28 || size.height > 64) return;
    BOOL styled = [objc_getAssociatedObject(button, &kStyledKey) boolValue];
    if (!styled && !isSearchField(button)) return;
    objc_setAssociatedObject(button, &kStyledKey, @YES, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    if (sg_searchField != button) sg_searchField = button;

    CGFloat radius = size.height / 2.0;
    button.layer.backgroundColor = NULL;
    button.layer.cornerRadius = radius;
    button.layer.cornerCurve = kCACornerCurveContinuous;
    button.clipsToBounds = YES;
    button.layer.masksToBounds = YES;

    UIVisualEffectView *glass = SGGlassAt(button, 0);
    if (glass.overrideUserInterfaceStyle != UIUserInterfaceStyleDark) glass.overrideUserInterfaceStyle = UIUserInterfaceStyleDark;
    glass.frame = button.bounds;
    glass.clipsToBounds = YES;
    glass.layer.masksToBounds = YES;
    SGShapeGlass(glass, radius, YES);

    SGForEachView(button, ^(UIView *v) {
        whiten(v, button);
    });
}

%hook _TtCCE16Encore_ButtonKitO16EncoreFoundation6Encore6Button8Tertiary
- (void)layoutSubviews { %orig; styleSearchField((UIView *)self); }
- (void)didMoveToWindow { %orig; styleSearchField((UIView *)self); }
- (void)didAddSubview:(UIView *)subview { %orig; if (![subview isKindOfClass:UIVisualEffectView.class]) styleSearchField((UIView *)self); }
%end

%hook UILabel
- (void)setTextColor:(UIColor *)color {
    UIView *field = sg_searchField;
    %orig((field && field.window && SGIsInside((UIView *)self, field)) ? UIColor.whiteColor : color);
}
%end

%hook SPTEncoreIconView
- (void)setForegroundColor:(UIColor *)color {
    UIView *field = sg_searchField;
    %orig((field && field.window && SGIsInside((UIView *)self, field)) ? UIColor.whiteColor : color);
}
%end

%ctor {
    if (!SGRedesignedUI()) return;
    %init;
    SGRequireClasses(@[@"_TtCCE16Encore_ButtonKitO16EncoreFoundation6Encore6Button8Tertiary", @"SPTEncoreIconView"]);
}