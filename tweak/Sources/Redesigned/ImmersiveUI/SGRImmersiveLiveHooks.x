#import <UIKit/UIKit.h>
#import <objc/runtime.h>
#import "Core/SGCore.h"
#import "Redesigned/Kit/SGRKit.h"
#import "Shared/ImmersiveUI/SGRImmersiveUIConfig.h"

static char kLiveQueueAppliedKey;
static char kLiveArtistPillKey;
static char kLiveOriginalBGKey;

@interface SGRImmersiveLiveCoordinator : NSObject
+ (instancetype)sharedCoordinator;
- (void)applyAllVisibleViews;
- (void)applyToViewTree:(UIView *)root;
@end

@implementation SGRImmersiveLiveCoordinator

+ (instancetype)sharedCoordinator {
    static SGRImmersiveLiveCoordinator *coord;
    static dispatch_once_t onceToken;
    dispatch_once(&onceToken, ^{
        coord = [SGRImmersiveLiveCoordinator new];
        [[NSNotificationCenter defaultCenter] addObserver:coord
                                                 selector:@selector(configDidChange:)
                                                     name:SGRImmersiveUIConfigDidChangeNotification
                                                   object:nil];
    });
    return coord;
}

- (void)configDidChange:(NSNotification *)note {
    (void)note;
    [self applyAllVisibleViews];
}

- (void)applyAllVisibleViews {
    for (UIWindowScene *scene in UIApplication.sharedApplication.connectedScenes) {
        if (![scene isKindOfClass:UIWindowScene.class]) continue;
        for (UIWindow *window in scene.windows) {
            if (!window.hidden && window.alpha > 0.01) {
                [self applyToViewTree:window];
            }
        }
    }
}

- (BOOL)isQueueLikeView:(UIView *)view {
    if (!view) return NO;
    NSString *cls = NSStringFromClass(view.class);
    if ([cls containsString:@"Queue"] || [cls containsString:@"UpNext"]) {
        return YES;
    }
    if ([view isKindOfClass:UITableView.class] || [view isKindOfClass:UICollectionView.class]) {
        NSString *acc = view.accessibilityLabel ?: @"";
        if ([acc.lowercaseString containsString:@"queue"]) return YES;
        UIView *cur = view.superview;
        int depth = 0;
        while (cur && depth < 6) {
            NSString *pcls = NSStringFromClass(cur.class);
            if ([pcls containsString:@"Queue"] || [pcls containsString:@"UpNext"]) return YES;
            cur = cur.superview;
            depth++;
        }
    }
    return NO;
}

- (BOOL)isArtistHeaderLikeView:(UIView *)view {
    if (!view || view.bounds.size.width < 240.0 || view.bounds.size.height < 140.0) return NO;
    NSString *cls = NSStringFromClass(view.class);
    if ([cls containsString:@"Artist"] && ([cls containsString:@"Header"] || [cls containsString:@"Banner"] || [cls containsString:@"Hero"])) {
        return YES;
    }
    return NO;
}

- (void)restoreOriginalBackgroundIfNeeded:(UIView *)view {
    UIColor *orig = objc_getAssociatedObject(view, &kLiveOriginalBGKey);
    if (orig) {
        view.backgroundColor = ([orig isKindOfClass:NSNull.class]) ? nil : orig;
    }
}

- (void)storeOriginalBackgroundIfNeeded:(UIView *)view {
    if (!objc_getAssociatedObject(view, &kLiveOriginalBGKey)) {
        objc_setAssociatedObject(view, &kLiveOriginalBGKey, view.backgroundColor ?: NSNull.null, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    }
}

- (void)applyToViewTree:(UIView *)root {
    if (!root || root.hidden || root.alpha < 0.01) return;
    SGRImmersiveUIConfig *cfg = [SGRImmersiveUIConfig sharedConfig];
    BOOL active = cfg.isEnabled;

    if ([self isQueueLikeView:root]) {
        if (active && cfg.immersiveQueueTint) {
            [self storeOriginalBackgroundIfNeeded:root];
            if ([root isKindOfClass:UITableView.class] || [root isKindOfClass:UICollectionView.class]) {
                root.backgroundColor = UIColor.clearColor;
                if (root.superview) {
                    [self storeOriginalBackgroundIfNeeded:root.superview];
                    root.superview.backgroundColor = cfg.surfaceColor;
                }
            } else {
                root.backgroundColor = cfg.surfaceColor;
            }
            objc_setAssociatedObject(root, &kLiveQueueAppliedKey, @YES, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
        } else if (objc_getAssociatedObject(root, &kLiveQueueAppliedKey)) {
            [self restoreOriginalBackgroundIfNeeded:root];
            if (root.superview) [self restoreOriginalBackgroundIfNeeded:root.superview];
            objc_setAssociatedObject(root, &kLiveQueueAppliedKey, nil, OBJC_ASSOCIATION_ASSIGN);
        }
    }

    if ([self isArtistHeaderLikeView:root]) {
        UISegmentedControl *pill = objc_getAssociatedObject(root, &kLiveArtistPillKey);
        if (active && cfg.artistMusicLibraryPill) {
            if (!pill) {
                pill = [[UISegmentedControl alloc] initWithItems:@[@"Music", @"Library"]];
                pill.selectedSegmentIndex = 0;
                pill.translatesAutoresizingMaskIntoConstraints = NO;
                [root addSubview:pill];
                [NSLayoutConstraint activateConstraints:@[
                    [pill.leadingAnchor constraintEqualToAnchor:root.leadingAnchor constant:16.0],
                    [pill.bottomAnchor constraintEqualToAnchor:root.bottomAnchor constant:-12.0]
                ]];
                objc_setAssociatedObject(root, &kLiveArtistPillKey, pill, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
            }
            pill.hidden = NO;
        } else if (pill) {
            pill.hidden = YES;
        }
    }

    for (UIView *sub in root.subviews) {
        [self applyToViewTree:sub];
    }
}

@end

%hook UIView

- (void)layoutSubviews {
    %orig;
    UIView *v = (UIView *)self;
    if (!v.window || v.bounds.size.width < 120.0) return;
    if ([SGRImmersiveUIConfig sharedConfig].isEnabled) {
        [[SGRImmersiveLiveCoordinator sharedCoordinator] applyToViewTree:v];
    }
}

%end

%ctor {
    if (!SGRedesignedUI()) return;
    %init;
    [SGRImmersiveLiveCoordinator sharedCoordinator];
}
