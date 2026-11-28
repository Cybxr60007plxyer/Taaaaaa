#import <UIKit/UIKit.h>

NS_ASSUME_NONNULL_BEGIN

@interface SGTheme3DOverlay : NSObject

+ (NSArray<NSString *> *)availableThemeNames;
+ (void)applyThemeNamed:(NSString *)themeName toView:(UIView *)hostView enabled:(BOOL)enabled;
+ (void)removeFromView:(UIView *)hostView;

@end

NS_ASSUME_NONNULL_END
