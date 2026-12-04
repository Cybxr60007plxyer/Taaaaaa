
#import <UIKit/UIKit.h>
#import "/Shared/TaurusIntro.h"

%hook UIApplication

- (void)applicationDidBecomeActive:(UIApplication *)application {
    %orig;

    static BOOL hasShownIntro = NO;

    if (hasShownIntro) return;

    hasShownIntro = YES;

    dispatch_after(
        dispatch_time(DISPATCH_TIME_NOW, (int64_t)(0.45 * NSEC_PER_SEC)),
        dispatch_get_main_queue(), ^{
            [TaurusIntro showIfNeeded];
        }
    );
}

%end

%ctor {
    %init;
}
