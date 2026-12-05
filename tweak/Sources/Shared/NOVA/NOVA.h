#import <UIKit/UIKit.h>

UIViewController *SGNOVAPage(void);
NSString *SGNOVASummary(void);

#ifdef __cplusplus
extern "C" {
#endif
BOOL SGNOVAEngineInitialize(void);
BOOL SGNOVAEngineIsReady(void);
#ifdef __cplusplus
}
#endif
