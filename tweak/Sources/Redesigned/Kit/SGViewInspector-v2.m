#import <UIKit/UIKit.h>
#import <objc/runtime.h>
#import <objc/message.h>
#import "SGViewInspector.h"

static NSString *SGShortDesc(UIView *v) {
    if (!v) return @"<nil>";
    NSString *cls = NSStringFromClass(v.class);
    CGRect f = v.frame;
    NSString *aid = v.accessibilityIdentifier.length ? [NSString stringWithFormat:@" id=\"%@\"", v.accessibilityIdentifier] : @"";
    NSString *flags = @"";
    if (v.hidden) flags = [flags stringByAppendingString:@" HIDDEN"];
    if (v.alpha < 0.01) flags = [flags stringByAppendingFormat:@" alpha=%.2f", v.alpha];
    else if (v.alpha < 0.99) flags = [flags stringByAppendingFormat:@" a=%.2f", v.alpha];
    if (CGRectIsEmpty(f)) flags = [flags stringByAppendingString:@" ZERO_RECT"];
    if (!CGAffineTransformIsIdentity(v.transform)) {
        flags = [flags stringByAppendingFormat:@" xf=(%.2f,%.2f)", v.transform.a, v.transform.d];
    }

    NSString *extra = @"";
    if ([v isKindOfClass:UILabel.class]) {
        NSString *t = ((UILabel *)v).text;
        if (t.length) extra = [NSString stringWithFormat:@" text=\"%@\"", t];
    } else if ([v isKindOfClass:UIButton.class]) {
        NSString *t = [((UIButton *)v) titleForState:UIControlStateNormal];
        if (t.length) extra = [NSString stringWithFormat:@" btn=\"%@\"", t];
    } else if ([v isKindOfClass:UICollectionView.class]) {
        UICollectionView *cv = (UICollectionView *)v;
        NSInteger secs = cv.numberOfSections;
        NSInteger total = 0;
        for (NSInteger s = 0; s < secs; s++) total += [cv numberOfItemsInSection:s];
        extra = [NSString stringWithFormat:@" [CV secs=%ld items=%ld vis=%lu]", (long)secs, (long)total, (unsigned long)cv.visibleCells.count];
    } else if ([v isKindOfClass:UITableView.class]) {
        UITableView *tv = (UITableView *)v;
        NSInteger secs = tv.numberOfSections;
        NSInteger total = 0;
        for (NSInteger s = 0; s < secs; s++) total += [tv numberOfRowsInSection:s];
        extra = [NSString stringWithFormat:@" [TV secs=%ld rows=%ld vis=%lu]", (long)secs, (long)total, (unsigned long)tv.visibleCells.count];
    } else if ([v isKindOfClass:UIScrollView.class]) {
        UIScrollView *sv = (UIScrollView *)v;
        extra = [NSString stringWithFormat:@" [SV off=(%.0f,%.0f) cnt=(%.0f,%.0f)]",
                 sv.contentOffset.x, sv.contentOffset.y, sv.contentSize.width, sv.contentSize.height];
    }

    return [NSString stringWithFormat:@"%@ (%.0f,%.0f %.0fx%.0f)%@%@%@",
            cls, f.origin.x, f.origin.y, f.size.width, f.size.height, aid, flags, extra];
}

static void SGWalk(UIView *v, NSInteger depth, NSInteger maxDepth, NSMutableString *out) {
    if (!v || depth > maxDepth) return;
    NSMutableString *pad = [NSMutableString stringWithCapacity:depth * 2];
    for (NSInteger i = 0; i < depth; i++) [pad appendString:@"  "];
    [out appendFormat:@"%@%@\n", pad, SGShortDesc(v)];
    for (UIView *sub in v.subviews) {
        SGWalk(sub, depth + 1, maxDepth, out);
    }
}

NSString *SGInspectViewTree(UIView *root, NSInteger maxDepth) {
    NSMutableString *out = [NSMutableString string];
    SGWalk(root, 0, maxDepth > 0 ? maxDepth : 14, out);
    return out;
}

void SGDumpViewHierarchyToLog(UIView *root, NSInteger maxDepth) {
    NSString *dump = SGInspectViewTree(root, maxDepth);
    for (NSString *line in [dump componentsSeparatedByString:@"\n"]) {
        if (line.length) NSLog(@"[SGInspect] %@", line);
    }
}

NSArray<UIView *> *SGFindViewsMatchingClass(UIView *root, NSString *classSubstring) {
    NSMutableArray<UIView *> *matches = [NSMutableArray array];
    if (!root || !classSubstring.length) return matches;
    NSMutableArray<UIView *> *queue = [NSMutableArray arrayWithObject:root];
    while (queue.count) {
        UIView *v = queue.firstObject;
        [queue removeObjectAtIndex:0];
        if ([NSStringFromClass(v.class) containsString:classSubstring]) {
            [matches addObject:v];
        }
        for (UIView *sub in v.subviews) [queue addObject:sub];
    }
    return matches;
}

void SGDumpWindowHierarchy(NSInteger maxDepth) {
    NSMutableArray<UIWindow *> *wins = [NSMutableArray array];
    if (@available(iOS 13.0, *)) {
        for (UIScene *scene in UIApplication.sharedApplication.connectedScenes) {
            if (![scene isKindOfClass:UIWindowScene.class]) continue;
            for (UIWindow *w in ((UIWindowScene *)scene).windows) {
                if (!w.hidden && w.alpha > 0.01) [wins addObject:w];
            }
        }
    }
#pragma clang diagnostic push
#pragma clang diagnostic ignored "-Wdeprecated-declarations"
    if (!wins.count && UIApplication.sharedApplication.keyWindow) {
        [wins addObject:UIApplication.sharedApplication.keyWindow];
    }
#pragma clang diagnostic pop
    NSInteger idx = 0;
    for (UIWindow *w in wins) {
        NSLog(@"[SGInspect] === WINDOW #%ld level=%.0f ===", (long)idx++, w.windowLevel);
        SGDumpViewHierarchyToLog(w, maxDepth);
    }
}

static void SGCollectPaths(UIView *v, NSString *path, NSInteger depth, NSInteger maxDepth, NSMutableDictionary<NSString *, NSString *> *map) {
    if (!v || depth > maxDepth) return;
    NSString *key = [NSString stringWithFormat:@"%@/%@[%ld]", path, NSStringFromClass(v.class), (long)depth];
    map[key] = SGShortDesc(v);
    NSInteger i = 0;
    for (UIView *sub in v.subviews) {
        SGCollectPaths(sub, [NSString stringWithFormat:@"%@.%ld", key, (long)i++], depth + 1, maxDepth, map);
    }
}

void SGDumpCallStack(NSString *tag) {
    NSArray<NSString *> *syms = NSThread.callStackSymbols;
    NSLog(@"[SGTrace:%@] === STACK ===", tag ?: @"trace");
    for (NSUInteger i = 1; i < MIN(syms.count, (NSUInteger)14); i++) {
        NSLog(@"[SGTrace:%@]  #%lu %@", tag ?: @"trace", (unsigned long)i, syms[i]);
    }
}

void SGDiffViewTree(UIView *beforeRoot, UIView *afterRoot, NSInteger maxDepth) {
    NSInteger limit = maxDepth > 0 ? maxDepth : 14;
    NSMutableDictionary<NSString *, NSString *> *beforeMap = [NSMutableDictionary dictionary];
    NSMutableDictionary<NSString *, NSString *> *afterMap = [NSMutableDictionary dictionary];
    SGCollectPaths(beforeRoot, @"root", 0, limit, beforeMap);
    SGCollectPaths(afterRoot, @"root", 0, limit, afterMap);

    for (NSString *k in beforeMap) {
        if (!afterMap[k]) {
            NSLog(@"[SGDiff] REMOVED %@ -> %@", k, beforeMap[k]);
        } else if (![beforeMap[k] isEqualToString:afterMap[k]]) {
            NSLog(@"[SGDiff] CHANGED %@\n  BEFORE: %@\n  AFTER : %@", k, beforeMap[k], afterMap[k]);
        }
    }
    for (NSString *k in afterMap) {
        if (!beforeMap[k]) {
            NSLog(@"[SGDiff] ADDED %@ -> %@", k, afterMap[k]);
        }
    }
}

void SGWatchNotification(NSString *name) {
    if (!name.length) return;
    [NSNotificationCenter.defaultCenter addObserverForName:name object:nil queue:nil usingBlock:^(NSNotification *note) {
        NSLog(@"[SGNotif] %@ obj=%@ info=%@", note.name, [note.object class], note.userInfo);
    }];
}

void SGWatchClassMethods(Class cls, NSArray<NSString *> *selectorNames) {
    if (!cls || !selectorNames.count) return;
    for (NSString *selName in selectorNames) {
        SEL sel = NSSelectorFromString(selName);
        if (!sel) continue;
        Method m = class_getInstanceMethod(cls, sel);
        if (!m) continue;
        IMP origIMP = method_getImplementation(m);
        const char *types = method_getTypeEncoding(m);
        NSString *label = [NSString stringWithFormat:@"%@ -[%@ %@]", selName, NSStringFromClass(cls), selName];
        IMP hookIMP = imp_implementationWithBlock(^(id self) {
            NSLog(@"[SGWatch] HIT %@", label);
            SGDumpCallStack(label);
            ((void (*)(id, SEL))origIMP)(self, sel);
        });
        class_replaceMethod(cls, sel, hookIMP, types);
    }
}

static void SGWalkControllers(UIViewController *vc, NSInteger depth, NSString *filter) {
    if (!vc) return;
    NSString *cls = NSStringFromClass(vc.class);
    if (!filter.length || [cls containsString:filter]) {
        NSString *pad = [@"" stringByPaddingToLength:depth * 2 withString:@" " startingAtIndex:0];
        NSLog(@"[SGVC] %@%@ view=%@ presented=%@ parent=%@",
              pad, cls, vc.isViewLoaded ? NSStringFromCGRect(vc.view.frame) : @"unloaded",
              NSStringFromClass(vc.presentedViewController.class),
              NSStringFromClass(vc.parentViewController.class));
    }
    for (UIViewController *child in vc.childViewControllers) {
        SGWalkControllers(child, depth + 1, filter);
    }
    if (vc.presentedViewController) {
        SGWalkControllers(vc.presentedViewController, depth + 1, filter);
    }
}

void SGFindViewControllers(NSString *classSubstring) {
    if (@available(iOS 13.0, *)) {
        for (UIScene *scene in UIApplication.sharedApplication.connectedScenes) {
            if (![scene isKindOfClass:UIWindowScene.class]) continue;
            for (UIWindow *w in ((UIWindowScene *)scene).windows) {
                if (w.rootViewController) SGWalkControllers(w.rootViewController, 0, classSubstring);
            }
        }
    }
}

void SGInspectResponderChain(UIView *view) {
    UIResponder *r = view;
    NSInteger idx = 0;
    while (r) {
        NSString *extra = [r isKindOfClass:UIViewController.class]
            ? [NSString stringWithFormat:@" (VC title=%@)", ((UIViewController *)r).title ?: @"(none)"]
            : @"";
        NSLog(@"[SGChain] #%ld %@%@", (long)idx++, NSStringFromClass(r.class), extra);
        r = r.nextResponder;
    }
}
