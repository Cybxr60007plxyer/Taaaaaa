#import <UIKit/UIKit.h>

FOUNDATION_EXPORT NSNotificationName const SGRImmersiveUIConfigDidChangeNotification;

@interface SGRImmersiveUIConfig : NSObject

@property (nonatomic, getter=isEnabled) BOOL enabled;
@property (nonatomic) BOOL immersiveQueueTint;
@property (nonatomic) BOOL showLastFMAndCaptureStatus;
@property (nonatomic) BOOL artistMusicLibraryPill;
@property (nonatomic) BOOL floatingGlassDock;
@property (nonatomic, strong) UIColor *surfaceColor;

+ (instancetype)sharedConfig;
- (NSString *)statusSummary;

@end
