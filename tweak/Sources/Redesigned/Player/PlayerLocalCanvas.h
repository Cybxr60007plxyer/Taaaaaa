#import <UIKit/UIKit.h>

NS_ASSUME_NONNULL_BEGIN

@interface SGRLocalCanvasPlayerController : NSObject

- (instancetype)initWithContainerView:(UIView *)containerView;
- (void)layoutInContainerBounds:(CGRect)bounds cornerRadius:(CGFloat)cornerRadius;
- (void)updateWithVideoURL:(nullable NSURL *)videoURL active:(BOOL)active;
- (void)pause;
- (void)resumeIfNeeded;

@end

// Refreshes active local canvas controllers when a video is added or removed.
FOUNDATION_EXPORT void SGRRefreshActiveLocalCanvas(void);

NS_ASSUME_NONNULL_END
