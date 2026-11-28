#import <UIKit/UIKit.h>
#import <objc/runtime.h>
#import "SGThemes3DPage.h"

static NSString *const kSG3DMenuEnabledKey = @"com.spotifyglass.taurus.theme3d.enabled";
static NSString *const kSG3DMenuSelectedKey = @"com.spotifyglass.taurus.theme3d.selected";

static void SGApply3DThemeOverlayNow(void) {
    dispatch_async(dispatch_get_main_queue(), ^{
        [SGThemes3DMenu attachOverlayToKeyWindow];
    });
}

@interface SGThemes3DNavHelper : NSObject
+ (UIViewController *)topViewController;
+ (void)open3DThemesPage;
@end

@implementation SGThemes3DNavHelper

+ (UIViewController *)topViewControllerFrom:(UIViewController *)vc {
    if ([vc isKindOfClass:[UINavigationController class]]) {
        return [self topViewControllerFrom:[(UINavigationController *)vc visibleViewController]];
    }
    if ([vc isKindOfClass:[UITabBarController class]]) {
        return [self topViewControllerFrom:[(UITabBarController *)vc selectedViewController]];
    }
    if (vc.presentedViewController) {
        return [self topViewControllerFrom:vc.presentedViewController];
    }
    return vc;
}

+ (UIViewController *)topViewController {
    UIWindow *targetWindow = nil;
    for (UIScene *scene in [UIApplication sharedApplication].connectedScenes) {
        if (![scene isKindOfClass:[UIWindowScene class]]) continue;
        UIWindowScene *windowScene = (UIWindowScene *)scene;
        for (UIWindow *win in windowScene.windows) {
            if (!win.isHidden && win.alpha > 0.01 && win.isKeyWindow) {
                targetWindow = win;
                break;
            }
        }
        if (targetWindow) break;
    }
    if (!targetWindow) return nil;
    return [self topViewControllerFrom:targetWindow.rootViewController];
}

+ (void)open3DThemesPage {
    UIViewController *topVC = [self topViewController];
    if (!topVC) return;
    UIViewController *page = [SGThemes3DMenu makePageViewController];
    if (topVC.navigationController) {
        [topVC.navigationController pushViewController:page animated:YES];
    } else {
        UINavigationController *nav = [[UINavigationController alloc] initWithRootViewController:page];
        nav.modalPresentationStyle = UIModalPresentationAutomatic;
        [topVC presentViewController:nav animated:YES completion:nil];
    }
}

@end

static BOOL SGViewHierarchyContainsTaurusTitle(UIView *view) {
    if (!view) return NO;
    if ([view isKindOfClass:[UILabel class]]) {
        NSString *txt = [(UILabel *)view text] ?: @"";
        if ([txt isEqualToString:@"taurus"] || [txt isEqualToString:@"Appearance"] || [txt isEqualToString:@"Audio effects"]) {
            return YES;
        }
    }
    for (UIView *sub in view.subviews) {
        if (SGViewHierarchyContainsTaurusTitle(sub)) {
            return YES;
        }
    }
    return NO;
}

@interface SG3DFloatingActionTarget : NSObject
+ (void)tapped3DThemesButton;
@end

@implementation SG3DFloatingActionTarget
+ (void)tapped3DThemesButton {
    [SGThemes3DNavHelper open3DThemesPage];
}
@end

static UIButtonConfiguration *SGMake3DButtonConfigWithTitle(NSString *titleText) {
    UIButtonConfiguration *config = [UIButtonConfiguration plainButtonConfiguration];
    config.contentInsets = NSDirectionalEdgeInsetsMake(8.0, 14.0, 8.0, 14.0);
    config.baseForegroundColor = [UIColor whiteColor];
    config.background.backgroundColor = [UIColor colorWithRed:0.10 green:0.10 blue:0.12 alpha:0.96];
    config.background.cornerRadius = 16.0;
    config.background.strokeColor = [UIColor colorWithWhite:1.0 alpha:0.18];
    config.background.strokeWidth = 1.0;

    NSDictionary *attrs = @{
        NSFontAttributeName: [UIFont boldSystemFontOfSize:13.0],
        NSForegroundColorAttributeName: [UIColor whiteColor]
    };
    config.attributedTitle = [[NSAttributedString alloc] initWithString:titleText ?: @"3D Themes" attributes:attrs];
    return config;
}

static void SGAttachFloating3DButtonIfTaurusScreen(UIViewController *vc) {
    if (!vc || !vc.isViewLoaded || !vc.view.window) return;
    if (!SGViewHierarchyContainsTaurusTitle(vc.view)) return;

    UIButton *existing = [vc.view viewWithTag:93039];
    NSUserDefaults *defaults = [NSUserDefaults standardUserDefaults];
    BOOL enabled = [defaults boolForKey:kSG3DMenuEnabledKey];
    NSString *selected = [defaults stringForKey:kSG3DMenuSelectedKey] ?: @"Christmas";
    NSString *labelText = enabled ? [NSString stringWithFormat:@"3D: %@", selected] : @"3D Themes";

    if (!existing) {
        UIButton *btn = [UIButton buttonWithType:UIButtonTypeSystem];
        btn.tag = 93039;
        btn.translatesAutoresizingMaskIntoConstraints = NO;
        btn.configuration = SGMake3DButtonConfigWithTitle(labelText);
        [btn addTarget:[SG3DFloatingActionTarget class] action:@selector(tapped3DThemesButton) forControlEvents:UIControlEventTouchUpInside];

        [vc.view addSubview:btn];
        [NSLayoutConstraint activateConstraints:@[
            [btn.trailingAnchor constraintEqualToAnchor:vc.view.safeAreaLayoutGuide.trailingAnchor constant:-16.0],
            [btn.bottomAnchor constraintEqualToAnchor:vc.view.safeAreaLayoutGuide.bottomAnchor constant:-76.0]
        ]];
        existing = btn;
    } else {
        existing.configuration = SGMake3DButtonConfigWithTitle(labelText);
    }

    [vc.view bringSubviewToFront:existing];
}

%hook UIViewController

- (void)viewDidAppear:(BOOL)animated {
    %orig;
    dispatch_async(dispatch_get_main_queue(), ^{
        SGAttachFloating3DButtonIfTaurusScreen(self);
        SGApply3DThemeOverlayNow();
    });
}

%end

%hook UIWindow

- (void)makeKeyAndVisible {
    %orig;
    SGApply3DThemeOverlayNow();
}

%end
