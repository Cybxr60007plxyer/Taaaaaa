// File: SGRClassFinder.x
// Folder: taurus-3/tweak/Sources/Redesigned/Kit

#import "Core/SGCore.h"
#import <UIKit/UIKit.h>

// We use a static set to remember which classes we've already alerted for,
// so it doesn't pop up the exact same class 50 times in a row.
static NSMutableSet *alertedClasses;

%hook UIViewController

- (void)viewDidAppear:(BOOL)animated {
    %orig;
    
    NSString *className = NSStringFromClass([self class]);
    
    // Ignore Apple's default classes and alert controllers to reduce spam
    if (![className hasPrefix:@"UI"] && 
        ![className hasPrefix:@"_UI"] && 
        ![className containsString:@"Alert"] &&
        ![className containsString:@"Keyboard"]) {
        
        // Only alert if we haven't seen this class yet in this session
        static dispatch_once_t onceToken;
        dispatch_once(&onceToken, ^{
            alertedClasses = [NSMutableSet new];
        });
        
        if (![alertedClasses containsObject:className]) {
            [alertedClasses addObject:className];
            
            // Show an alert on the screen with the class name
            dispatch_async(dispatch_get_main_queue(), ^{
                UIAlertController *alert = [UIAlertController alertControllerWithTitle:@"Class Found!" 
                                                                               message:className 
                                                                        preferredStyle:UIAlertControllerStyleAlert];
                
                // Action 1: Copy to clipboard (life saver for mobile devs)
                UIAlertAction *copy = [UIAlertAction actionWithTitle:@"Copy Name" style:UIAlertActionStyleDefault handler:^(UIAlertAction * _Nonnull action) {
                    [UIPasteboard generalPasteboard].string = className;
                }];
                
                // Action 2: Dismiss
                UIAlertAction *ok = [UIAlertAction actionWithTitle:@"OK" style:UIAlertActionStyleCancel handler:nil];
                
                [alert addAction:copy];
                [alert addAction:ok];
                
                // Present the alert
                [self presentViewController:alert animated:YES completion:nil];
            });
            
            SGLog(@"[Class Finder] Screen appeared: %@", className);
        }
    }
}

%end

%ctor {
    %init;
    SGLog(@"[Taurus] Class Finder loaded. Tap around the app to find class names.");
}