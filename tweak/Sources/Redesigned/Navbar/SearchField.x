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

static void constrainLabelInsidePill(UILabel *label, UIView *pill) {
    if (!label || !pill) return;
    label.textColor = UIColor.whiteColor;
    label.clipsToBounds = YES;
    label.lineBreakMode = NSLineBreakByTruncatingTail;
    label.numberOfLines = 1;

    CGFloat hPad = 16.0;
    CGRect inPill = [label convertRect:label.bounds toView:pill];
    CGFloat minX = hPad;
    CGFloat maxWidth = MAX(0.0, pill.bounds.size.width - hPad * 2.0);
    BOOL outOfBounds = CGRectGetMinX(inPill) < minX || CGRectGetMaxX(inPill) > pill.bounds.size.width - hPad || inPill.size.width > maxWidth;
    if (outOfBounds && maxWidth > 0) {
        CGFloat newX = MAX(minX, MIN(inPill.origin.x, pill.bounds.size.width - hPad - MIN(inPill.size.width, maxWidth)));
        CGFloat newW = MIN(maxWidth, pill.bounds.size.width - newX - hPad);
        CGRect clampedInPill = CGRectMake(newX, inPill.origin.y, MAX(0.0, newW), inPill.size.height);
        label.frame = [pill convertRect:clampedInPill toView:label.superview ?: pill];
    }
}

static void whiten(UIView *view, UIView *pill) {
    if ([view isKindOfClass:UILabel.class]) {
        constrainLabelInsidePill((UILabel *)view, pill);
    } else if ([NSStringFromClass(view.class) containsString:@"IconView"]) {
        if ([view respondsToSelector:@selector(setForegroundColor:)]) [view setForegroundColor:UIColor.whiteColor];
        else view.tintColor = UIColor.whiteColor;
    }
}

static void styleSearchField(UIView *button) {
    CGSize size = button.bounds.size;
    if (size.width < 120 || size.height < 32 || size.height > 64) return;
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
```[cite: 7]

rebuild your tweak, force-close spotify, and check `"wr" in Search` again—if the bubble itself is narrower than the label in that specific search results view, share the view hierarchy or test it and we can expand the pill width to match the label width plus padding[cite: 7].