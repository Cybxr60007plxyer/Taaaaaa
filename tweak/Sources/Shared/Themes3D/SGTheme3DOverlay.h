#import <UIKit/UIKit.h>

NS_ASSUME_NONNULL_BEGIN

@interface SGTheme3DOverlay : NSObject

+ (NSArray<NSString *> *)availableThemes;
+ (void)applyThemeNamed:(nullable NSString *)themeName toView:(nullable UIView *)targetView;
+ (void)removeFromView:(nullable UIView *)targetView;

@end

NS_ASSUME_NONNULL_END
