#import <UIKit/UIKit.h>
#import <objc/runtime.h>
#import "SGThemes3DPage.h"

static NSString *const kSG3DMenuEnabledKey = @"com.spotifyglass.taurus.theme3d.enabled";
static NSString *const kSG3DMenuSelectedKey = @"com.spotifyglass.taurus.theme3d.selected";
static const void *kSG3DOriginalDelegateKey = &kSG3DOriginalDelegateKey;
static const void *kSG3DOriginalDataSourceKey = &kSG3DOriginalDataSourceKey;
static const void *kSG3DInjectedRowKey = &kSG3DInjectedRowKey;

static void SGApply3DThemeOverlayNow(void) {
    dispatch_async(dispatch_get_main_queue(), ^{
        [SGThemes3DMenu attachOverlayToKeyWindow];
    });
}

@interface SGThemes3DNavHelper : NSObject
+ (UIViewController *)topViewController;
+ (void)open3DThemesPage;
@end

@interface SG3DTableProxy : NSProxy <UITableViewDataSource, UITableViewDelegate>
@property (nonatomic, weak) id originalDataSource;
@property (nonatomic, weak) id originalDelegate;
@property (nonatomic, assign) NSInteger targetSection;
@property (nonatomic, assign) NSInteger injectedRowIndex;
@end

@implementation SG3DTableProxy

- (NSMethodSignature *)methodSignatureForSelector:(SEL)sel {
    id target = [self.originalDelegate respondsToSelector:sel] ? self.originalDelegate : self.originalDataSource;
    return [target methodSignatureForSelector:sel] ?: [NSObject instanceMethodSignatureForSelector:sel];
}

- (void)forwardInvocation:(NSInvocation *)invocation {
    SEL sel = invocation.selector;
    id target = [self.originalDelegate respondsToSelector:sel] ? self.originalDelegate : self.originalDataSource;
    if ([target respondsToSelector:sel]) {
        [invocation invokeWithTarget:target];
    }
}

- (BOOL)respondsToSelector:(SEL)aSelector {
    if (aSelector == @selector(tableView:numberOfRowsInSection:) ||
        aSelector == @selector(tableView:cellForRowAtIndexPath:) ||
        aSelector == @selector(tableView:didSelectRowAtIndexPath:)) {
        return YES;
    }
    return [self.originalDelegate respondsToSelector:aSelector] || [self.originalDataSource respondsToSelector:aSelector];
}

- (NSInteger)tableView:(UITableView *)tableView numberOfRowsInSection:(NSInteger)section {
    NSInteger base = [self.originalDataSource tableView:tableView numberOfRowsInSection:section];
    if (section == self.targetSection && self.injectedRowIndex >= 0) {
        return base + 1;
    }
    return base;
}

- (UITableViewCell *)tableView:(UITableView *)tableView cellForRowAtIndexPath:(NSIndexPath *)indexPath {
    if (indexPath.section == self.targetSection && indexPath.row == self.injectedRowIndex) {
        UITableViewCell *cell = [tableView dequeueReusableCellWithIdentifier:@"SG3DThemesMenuCell"];
        if (!cell) {
            cell = [[UITableViewCell alloc] initWithStyle:UITableViewCellStyleValue1 reuseIdentifier:@"SG3DThemesMenuCell"];
            cell.backgroundColor = [UIColor colorWithWhite:0.11 alpha:1.0];
            cell.textLabel.textColor = [UIColor whiteColor];
            cell.detailTextLabel.textColor = [UIColor lightGrayColor];
            cell.accessoryType = UITableViewCellAccessoryDisclosureIndicator;
        }
        NSUserDefaults *defaults = [NSUserDefaults standardUserDefaults];
        BOOL enabled = [defaults boolForKey:kSG3DMenuEnabledKey];
        NSString *selected = [defaults stringForKey:kSG3DMenuSelectedKey] ?: @"Christmas";
        cell.textLabel.text = @"3D Themes";
        cell.detailTextLabel.text = enabled ? selected : @"Off";
        return cell;
    }

    NSIndexPath *mapped = indexPath;
    if (indexPath.section == self.targetSection && self.injectedRowIndex >= 0 && indexPath.row > self.injectedRowIndex) {
        mapped = [NSIndexPath indexPathForRow:indexPath.row - 1 inSection:indexPath.section];
    }
    return [self.originalDataSource tableView:tableView cellForRowAtIndexPath:mapped];
}

- (void)tableView:(UITableView *)tableView didSelectRowAtIndexPath:(NSIndexPath *)indexPath {
    if (indexPath.section == self.targetSection && indexPath.row == self.injectedRowIndex) {
        [tableView deselectRowAtIndexPath:indexPath animated:YES];
        [SGThemes3DNavHelper open3DThemesPage];
        return;
    }

    NSIndexPath *mapped = indexPath;
    if (indexPath.section == self.targetSection && self.injectedRowIndex >= 0 && indexPath.row > self.injectedRowIndex) {
        mapped = [NSIndexPath indexPathForRow:indexPath.row - 1 inSection:indexPath.section];
    }
    if ([self.originalDelegate respondsToSelector:@selector(tableView:didSelectRowAtIndexPath:)]) {
        [self.originalDelegate tableView:tableView didSelectRowAtIndexPath:mapped];
    }
}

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

static BOOL SGTableLooksLikeTaurusMenu(UITableView *tableView) {
    id<UITableViewDataSource> ds = tableView.dataSource;
    if (![ds respondsToSelector:@selector(numberOfSectionsInTableView:)] &&
        ![ds respondsToSelector:@selector(tableView:numberOfRowsInSection:)]) {
        return NO;
    }
    NSInteger sections = [ds respondsToSelector:@selector(numberOfSectionsInTableView:)]
        ? [ds numberOfSectionsInTableView:tableView] : 1;
    for (NSInteger s = 0; s < sections; s++) {
        NSInteger rows = [ds tableView:tableView numberOfRowsInSection:s];
        for (NSInteger r = 0; r < rows; r++) {
            NSIndexPath *ip = [NSIndexPath indexPathForRow:r inSection:s];
            UITableViewCell *cell = [ds tableView:tableView cellForRowAtIndexPath:ip];
            NSString *title = cell.textLabel.text ?: @"";
            if ([title isEqualToString:@"Appearance"] ||
                [title isEqualToString:@"Audio effects"] ||
                [title isEqualToString:@"AirPods gestures"]) {
                return YES;
            }
        }
    }
    return NO;
}

static void SGMaybeInstallTaurusMenuRow(UITableView *tableView) {
    if (!tableView || objc_getAssociatedObject(tableView, kSG3DInjectedRowKey)) return;
    id<UITableViewDataSource> ds = tableView.dataSource;
    id<UITableViewDelegate> del = tableView.delegate;
    if (!ds || !SGTableLooksLikeTaurusMenu(tableView)) return;

    NSInteger sections = [ds respondsToSelector:@selector(numberOfSectionsInTableView:)]
        ? [ds numberOfSectionsInTableView:tableView] : 1;
    NSInteger chosenSection = sections > 0 ? 0 : -1;
    NSInteger chosenRow = 0;

    for (NSInteger s = 0; s < sections; s++) {
        NSInteger rows = [ds tableView:tableView numberOfRowsInSection:s];
        for (NSInteger r = 0; r < rows; r++) {
            NSIndexPath *ip = [NSIndexPath indexPathForRow:r inSection:s];
            UITableViewCell *cell = [ds tableView:tableView cellForRowAtIndexPath:ip];
            NSString *rowTitle = cell.textLabel.text ?: @"";
            if ([rowTitle isEqualToString:@"Appearance"]) {
                chosenSection = s;
                chosenRow = r + 1;
                break;
            }
        }
    }

    if (chosenSection < 0) return;

    SG3DTableProxy *proxy = [SG3DTableProxy alloc];
    proxy.originalDataSource = ds;
    proxy.originalDelegate = del;
    proxy.targetSection = chosenSection;
    proxy.injectedRowIndex = chosenRow;

    objc_setAssociatedObject(tableView, kSG3DInjectedRowKey, proxy, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    objc_setAssociatedObject(tableView, kSG3DOriginalDataSourceKey, ds, OBJC_ASSOCIATION_ASSIGN);
    objc_setAssociatedObject(tableView, kSG3DOriginalDelegateKey, del, OBJC_ASSOCIATION_ASSIGN);

    tableView.dataSource = proxy;
    tableView.delegate = proxy;
    [tableView reloadData];
}

%hook UITableView

- (void)didMoveToWindow {
    %orig;
    if (self.window) {
        dispatch_async(dispatch_get_main_queue(), ^{
            SGMaybeInstallTaurusMenuRow(self);
        });
    }
}

%end

%hook UIWindow

- (void)makeKeyAndVisible {
    %orig;
    SGApply3DThemeOverlayNow();
}

%end
