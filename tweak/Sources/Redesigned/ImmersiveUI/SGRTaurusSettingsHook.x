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

static void SGRLogHierarchyAroundView(UIView *view) {
    NSMutableArray<NSString *> *chain = [NSMutableArray array];
    UIView *cur = view;
    int depth = 0;
    while (cur && depth < 8) {
        [chain addObject:[NSString stringWithFormat:@"%@(%@)", NSStringFromClass(cur.class), NSStringFromCGRect(cur.frame)]];
        cur = cur.superview;
        depth++;
    }
    NSLog(@"[SGRImmersiveSettings] Appearance chain: %@", [chain componentsJoinedByString:@" -> "]);
}

static void SGRInjectImmersiveRowBelowAppearance(UIViewController *vc) {
    if (!vc || !vc.isViewLoaded) return;
    UIView *root = vc.view;
    if (objc_getAssociatedObject(root, &kImmersiveRowKey)) return;

    UILabel *appearanceLabel = SGRFindAppearanceLabel(root);
    if (!appearanceLabel) return;

    NSLog(@"[SGRImmersiveSettings] Found Appearance in VC: %@", NSStringFromClass(vc.class));
    SGRLogHierarchyAroundView(appearanceLabel);

    objc_setAssociatedObject(root, &kImmersiveRowKey, @YES, OBJC_ASSOCIATION_RETAIN_NONATOMIC);

    SGRImmersiveSettingsTarget *target = [SGRImmersiveSettingsTarget new];
    target.hostController = vc;
    objc_setAssociatedObject(root, &kImmersiveTargetKey, target, OBJC_ASSOCIATION_RETAIN_NONATOMIC);

    // Walk up from appearanceLabel to find stack, table/collection cell, or container view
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

    UIColor *bg = rowContainer.backgroundColor ?: [UIColor colorWithWhite:1.0 alpha:0.06];
    CGFloat radius = rowContainer.layer.cornerRadius > 0 ? rowContainer.layer.cornerRadius : 14.0;
    CGFloat rowHeight = MAX(48.0, rowContainer.bounds.size.height);

    UIView *rowView = SGRMakeImmersiveRowView(target, bg, radius, appearanceLabel.textColor, appearanceLabel.font);

    if (stack && stackItem) {
        NSUInteger idx = [stack.arrangedSubviews indexOfObject:stackItem];
        [rowView.heightAnchor constraintEqualToConstant:rowHeight].active = YES;
        if (idx != NSNotFound && idx + 1 <= stack.arrangedSubviews.count) {
            [stack insertArrangedSubview:rowView atIndex:idx + 1];
        } else {
            [stack addArrangedSubview:rowView];
        }
        NSLog(@"[SGRImmersiveSettings] Inserted into UIStackView at index %lu", (unsigned long)(idx + 1));
        return;
    }

    if (rowContainer && rowContainer.superview &&
        ![rowContainer.superview isKindOfClass:UITableView.class] &&
        ![rowContainer.superview isKindOfClass:UICollectionView.class]) {
        UIView *parent = rowContainer.superview;
        [parent addSubview:rowView];
        [NSLayoutConstraint activateConstraints:@[
            [rowView.topAnchor constraintEqualToAnchor:rowContainer.bottomAnchor constant:6.0],
            [rowView.leadingAnchor constraintEqualToAnchor:rowContainer.leadingAnchor],
            [rowView.trailingAnchor constraintEqualToAnchor:rowContainer.trailingAnchor],
            [rowView.heightAnchor constraintEqualToConstant:rowHeight]
        ]];
        NSLog(@"[SGRImmersiveSettings] Constrained below rowContainer %@", NSStringFromClass(rowContainer.class));
        return;
    }

    // Fallback for UITableView / UICollectionView / SwiftUI-backed settings screens:
    // add a top bar item so the Immersive UI toggle & page are still accessible.
    UISwitch *barSwitch = [UISwitch new];
    barSwitch.on = [SGRImmersiveUIConfig sharedConfig].isEnabled;
    [barSwitch addTarget:target action:@selector(toggleChanged:) forControlEvents:UIControlEventValueChanged];

    UIBarButtonItem *openBtn = [[UIBarButtonItem alloc] initWithTitle:@"Immersive"
                                                              style:UIBarButtonItemStylePlain
                                                             target:target
                                                             action:@selector(rowTapped)];
    UIBarButtonItem *switchBtn = [[UIBarButtonItem alloc] initWithCustomView:barSwitch];
    vc.navigationItem.rightBarButtonItems = @[openBtn, switchBtn];
    NSLog(@"[SGRImmersiveSettings] Added fallback rightBarButtonItems on %@", NSStringFromClass(vc.class));
}

%hook UIViewController

- (void)viewDidAppear:(BOOL)animated {
    %orig;
    SGRInjectImmersiveRowBelowAppearance((UIViewController *)self);
}

%end
