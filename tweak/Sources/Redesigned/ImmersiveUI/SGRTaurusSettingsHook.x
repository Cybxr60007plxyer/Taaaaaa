#import <UIKit/UIKit.h>
#import <objc/runtime.h>
#import "Shared/ImmersiveUI/SGRImmersiveUIConfig.h"
#import "Redesigned/ImmersiveUI/SGRImmersiveUIPageViewController.h"

static char kImmersiveRowKey;
static char kImmersiveTargetKey;

@interface SGRImmersiveSettingsTarget : NSObject
@property (nonatomic, weak) UIViewController *hostController;
@end

@implementation SGRImmersiveSettingsTarget

- (void)toggleChanged:(UISwitch *)sender {
    [SGRImmersiveUIConfig sharedConfig].enabled = sender.isOn;
}

- (void)rowTapped {
    SGRImmersiveUIPageViewController *vc = [SGRImmersiveUIPageViewController new];
    UIViewController *host = self.hostController;
    if (!host) {
        for (UIWindowScene *scene in UIApplication.sharedApplication.connectedScenes) {
            if (![scene isKindOfClass:UIWindowScene.class]) continue;
            for (UIWindow *w in scene.windows) {
                if (w.isKeyWindow && w.rootViewController) {
                    UIViewController *top = w.rootViewController;
                    while (top.presentedViewController) top = top.presentedViewController;
                    host = top;
                    break;
                }
            }
        }
    }
    if ([host isKindOfClass:UINavigationController.class]) {
        [(UINavigationController *)host pushViewController:vc animated:YES];
    } else if (host.navigationController) {
        [host.navigationController pushViewController:vc animated:YES];
    } else {
        UINavigationController *nav = [[UINavigationController alloc] initWithRootViewController:vc];
        vc.navigationItem.leftBarButtonItem = [[UIBarButtonItem alloc] initWithBarButtonSystemItem:UIBarButtonSystemItemDone
                                                                                           target:self
                                                                                           action:@selector(dismissModal)];
        [host presentViewController:nav animated:YES completion:nil];
    }
}

- (void)dismissModal {
    [self.hostController.presentedViewController dismissViewControllerAnimated:YES completion:nil];
}

@end

static UILabel *SGRFindAppearanceLabel(UIView *root) {
    if (!root || root.hidden || root.alpha < 0.01) return nil;
    if ([root isKindOfClass:UILabel.class]) {
        UILabel *label = (UILabel *)root;
        if ([label.text isEqualToString:@"Appearance"]) return label;
    }
    for (UIView *sub in root.subviews) {
        UILabel *found = SGRFindAppearanceLabel(sub);
        if (found) return found;
    }
    return nil;
}

static BOOL SGRIsInsideCollectionOrTable(UIView *view) {
    UIView *cur = view;
    while (cur) {
        if ([cur isKindOfClass:UICollectionView.class] || [cur isKindOfClass:UITableView.class]) {
            return YES;
        }
        cur = cur.superview;
    }
    return NO;
}

static UIView *SGRMakeImmersiveRowView(SGRImmersiveSettingsTarget *target,
                                     UIColor *bgColor,
                                     CGFloat cornerRadius,
                                     UIColor *tintColor,
                                     UIFont *titleFont) {
    UIView *rowView = [UIView new];
    rowView.translatesAutoresizingMaskIntoConstraints = NO;
    rowView.backgroundColor = bgColor ?: [UIColor colorWithWhite:1.0 alpha:0.06];
    rowView.layer.cornerRadius = cornerRadius > 0 ? cornerRadius : 14.0;
    rowView.layer.cornerCurve = kCACornerCurveContinuous;
    rowView.layer.masksToBounds = YES;

    UITapGestureRecognizer *tap = [[UITapGestureRecognizer alloc] initWithTarget:target action:@selector(rowTapped)];
    [rowView addGestureRecognizer:tap];

    UIImageView *iconView = [UIImageView new];
    iconView.translatesAutoresizingMaskIntoConstraints = NO;
    iconView.image = [UIImage systemImageNamed:@"sparkles.rectangle.stack"];
    iconView.tintColor = tintColor ?: UIColor.whiteColor;
    iconView.contentMode = UIViewContentModeScaleAspectFit;

    UILabel *titleLabel = [UILabel new];
    titleLabel.translatesAutoresizingMaskIntoConstraints = NO;
    titleLabel.text = @"Immersive UI";
    titleLabel.font = titleFont ?: [UIFont systemFontOfSize:16 weight:UIFontWeightMedium];
    titleLabel.textColor = tintColor ?: UIColor.whiteColor;

    UISwitch *toggle = [UISwitch new];
    toggle.translatesAutoresizingMaskIntoConstraints = NO;
    toggle.on = [SGRImmersiveUIConfig sharedConfig].isEnabled;
    [toggle addTarget:target action:@selector(toggleChanged:) forControlEvents:UIControlEventValueChanged];

    UIImageView *chevron = [UIImageView new];
    chevron.translatesAutoresizingMaskIntoConstraints = NO;
    chevron.image = [UIImage systemImageNamed:@"chevron.right"];
    chevron.tintColor = [UIColor colorWithWhite:1.0 alpha:0.45];

    [rowView addSubview:iconView];
    [rowView addSubview:titleLabel];
    [rowView addSubview:toggle];
    [rowView addSubview:chevron];

    [NSLayoutConstraint activateConstraints:@[
        [iconView.leadingAnchor constraintEqualToAnchor:rowView.leadingAnchor constant:14],
        [iconView.centerYAnchor constraintEqualToAnchor:rowView.centerYAnchor],
        [iconView.widthAnchor constraintEqualToConstant:22],
        [iconView.heightAnchor constraintEqualToConstant:22],

        [titleLabel.leadingAnchor constraintEqualToAnchor:iconView.trailingAnchor constant:12],
        [titleLabel.centerYAnchor constraintEqualToAnchor:rowView.centerYAnchor],
        [titleLabel.trailingAnchor constraintLessThanOrEqualToAnchor:toggle.leadingAnchor constant:-10],

        [toggle.centerYAnchor constraintEqualToAnchor:rowView.centerYAnchor],
        [toggle.trailingAnchor constraintEqualToAnchor:chevron.leadingAnchor constant:-10],

        [chevron.centerYAnchor constraintEqualToAnchor:rowView.centerYAnchor],
        [chevron.trailingAnchor constraintEqualToAnchor:rowView.trailingAnchor constant:-14],
        [chevron.widthAnchor constraintEqualToConstant:12],
        [chevron.heightAnchor constraintEqualToConstant:16]
    ]];

    return rowView;
}

static void SGRInjectImmersiveRowBelowAppearance(UIViewController *vc) {
    if (!vc || !vc.isViewLoaded) return;
    UIView *root = vc.view;
    if (objc_getAssociatedObject(root, &kImmersiveRowKey)) return;

    UILabel *appearanceLabel = SGRFindAppearanceLabel(root);
    if (!appearanceLabel) return;

    objc_setAssociatedObject(root, &kImmersiveRowKey, @YES, OBJC_ASSOCIATION_RETAIN_NONATOMIC);

    SGRImmersiveSettingsTarget *target = [SGRImmersiveSettingsTarget new];
    target.hostController = vc;
    objc_setAssociatedObject(root, &kImmersiveTargetKey, target, OBJC_ASSOCIATION_RETAIN_NONATOMIC);

    // Only insert inline inside a UIStackView (never float over table/collection cells).
    if (!SGRIsInsideCollectionOrTable(appearanceLabel)) {
        UIStackView *stack = nil;
        UIView *stackItem = nil;
        UIView *rowContainer = nil;

        UIView *cur = appearanceLabel.superview;
        while (cur && cur != root) {
            if ([cur isKindOfClass:UIStackView.class]) {
                stack = (UIStackView *)cur;
                break;
            }
            if (!rowContainer && cur.bounds.size.height >= 40.0 && cur.bounds.size.height <= 90.0) {
                rowContainer = cur;
            }
            if (cur.superview && [cur.superview isKindOfClass:UIStackView.class]) {
                stackItem = cur;
            }
            cur = cur.superview;
        }

        if (stack && stackItem) {
            UIColor *bg = rowContainer.backgroundColor ?: [UIColor colorWithWhite:1.0 alpha:0.06];
            CGFloat radius = rowContainer.layer.cornerRadius > 0 ? rowContainer.layer.cornerRadius : 14.0;
            CGFloat rowHeight = MAX(48.0, rowContainer.bounds.size.height);
            UIView *rowView = SGRMakeImmersiveRowView(target, bg, radius, appearanceLabel.textColor, appearanceLabel.font);
            [rowView.heightAnchor constraintEqualToConstant:rowHeight].active = YES;

            NSUInteger idx = [stack.arrangedSubviews indexOfObject:stackItem];
            if (idx != NSNotFound && idx + 1 <= stack.arrangedSubviews.count) {
                [stack insertArrangedSubview:rowView atIndex:idx + 1];
            } else {
                [stack addArrangedSubview:rowView];
            }
            return;
        }
    }

    // Safe non-overlapping placement for collection/table settings screens
    UISwitch *barSwitch = [UISwitch new];
    barSwitch.on = [SGRImmersiveUIConfig sharedConfig].isEnabled;
    [barSwitch addTarget:target action:@selector(toggleChanged:) forControlEvents:UIControlEventValueChanged];

    UIBarButtonItem *openBtn = [[UIBarButtonItem alloc] initWithTitle:@"Immersive UI"
                                                              style:UIBarButtonItemStylePlain
                                                             target:target
                                                             action:@selector(rowTapped)];
    UIBarButtonItem *switchBtn = [[UIBarButtonItem alloc] initWithCustomView:barSwitch];
    vc.navigationItem.rightBarButtonItems = @[openBtn, switchBtn];
}

%hook UIViewController

- (void)viewDidAppear:(BOOL)animated {
    %orig;
    SGRInjectImmersiveRowBelowAppearance((UIViewController *)self);
}

%end
