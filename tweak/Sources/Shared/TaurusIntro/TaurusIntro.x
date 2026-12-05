
#import <UIKit/UIKit.h>
#import "TaurusIntro.h"

%hook UIWindow

- (void)makeKeyAndVisible {
    %orig;

    static BOOL hasShownIntro = NO;

    if (hasShownIntro) return;

    // Ignore alert and keyboard windows.
    if (self.windowLevel != UIWindowLevelNormal) return;

    if (!self.rootViewController) return;

    hasShownIntro = YES;

    UIWindow *spotifyWindow = self;

    dispatch_async(dispatch_get_main_queue(), ^{
        [TaurusIntro showInWindow:spotifyWindow];
    });
}

%end

%ctor {
    %init;
}
