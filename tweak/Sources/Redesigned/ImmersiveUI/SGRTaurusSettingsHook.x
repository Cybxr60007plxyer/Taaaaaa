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

static UIView *SGRFindRowContainerAboveLabel(UILabel *label, UIView *stopAt) {
    UIView *cur = label.superview;
    while (cur && cur != stopAt) {
        CGFloat h = cur.bounds.size.height;
        if (h >= 40.0 && h <= 84.0) return cur;
        cur = cur.superview;
    }
    return label.superview;
}

static void SGRInjectImmersiveRowBelowAppearance(UIViewController *vc) {
    if (!vc || !vc.isViewLoaded) return;
    UIView *root = vc.view;
    if (objc_getAssociatedObject(root, &kImmersiveRowKey)) return;

    UILabel *appearanceLabel = SGRFindAppearanceLabel(root);
    if (!appearanceLabel) return;

    UIView *appearanceRow = SGRFindRowContainerAboveLabel(appearanceLabel, root);
    UIView *parent = appearanceRow.superview;
    if (!appearanceRow || !parent) return;

    objc_setAssociatedObject(root, &kImmersiveRowKey, @YES, OBJC_ASSOCIATION_RETAIN_NONATOMIC);

    SGRImmersiveSettingsTarget *target = [SGRImmersiveSettingsTarget new];
    target.hostController = vc;
    objc_setAssociatedObject(root, &kImmersiveTargetKey, target, OBJC_ASSOCIATION_RETAIN_NONATOMIC);

    UIView *rowView = [UIView new];
    rowView.translatesAutoresizingMaskIntoConstraints = NO;
    rowView.backgroundColor = appearanceRow.backgroundColor ?: [UIColor colorWithWhite:1.0 alpha:0.06];
    rowView.layer.cornerRadius = appearanceRow.layer.cornerRadius > 0 ? appearanceRow.layer.cornerRadius : 14.0;
    rowView.layer.cornerCurve = kCACornerCurveContinuous;
    rowView.layer.masksToBounds = YES;

    UITapGestureRecognizer *tap = [[UITapGestureRecognizer alloc] initWithTarget:target action:@selector(rowTapped)];
    [rowView addGestureRecognizer:tap];

    UIImageView *iconView = [UIImageView new];
    iconView.translatesAutoresizingMaskIntoConstraints = NO;
    iconView.image = [UIImage systemImageNamed:@"sparkles.rectangle.stack"];
    iconView.tintColor = appearanceLabel.textColor ?: UIColor.whiteColor;
    iconView.contentMode = UIViewContentModeScaleAspectFit;

    UILabel *titleLabel = [UILabel new];
    titleLabel.translatesAutoresizingMaskIntoConstraints = NO;
    titleLabel.text = @"Immersive UI";
    titleLabel.font = appearanceLabel.font ?: [UIFont systemFontOfSize:16 weight:UIFontWeightMedium];
    titleLabel.textColor = appearanceLabel.textColor ?: UIColor.whiteColor;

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

    if ([parent isKindOfClass:UIStackView.class]) {
        UIStackView *stack = (UIStackView *)parent;
        NSUInteger idx = [stack.arrangedSubviews indexOfObject:appearanceRow];
        [rowView.heightAnchor constraintEqualToConstant:MAX(48.0, appearanceRow.bounds.size.height)].active = YES;
        if (idx != NSNotFound && idx + 1 <= stack.arrangedSubviews.count) {
            [stack insertArrangedSubview:rowView atIndex:idx + 1];
        } else {
            [stack addArrangedSubview:rowView];
        }
    } else {
        rowView.frame = CGRectMake(appearanceRow.frame.origin.x,
                                   CGRectGetMaxY(appearanceRow.frame) + 6.0,
                                   appearanceRow.frame.size.width,
                                   MAX(48.0, appearanceRow.frame.size.height));
        [parent insertSubview:rowView aboveSubview:appearanceRow];
    }
}

%hook UIViewController

- (void)viewDidAppear:(BOOL)animated {
    %orig;
    SGRInjectImmersiveRowBelowAppearance((UIViewController *)self);
}

%end
