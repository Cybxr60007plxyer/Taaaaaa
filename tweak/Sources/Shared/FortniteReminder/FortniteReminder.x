#import <UIKit/UIKit.h>
#import <UserNotifications/UserNotifications.h>

static NSString *const kSGRFortniteReminderID = @"SGRFortniteEventReminder";
static NSString *const kSGRFortniteReminderBody = @"FORTNITE EVENT IN 2 HOURS, JOIN BEFORE 2:00 PM IF YOU DONT WANNA EXPERIENCE LONG QUEUE TIMES + Playlist opens at 12:30 PM.";

@interface SGRFortniteNotificationDelegate : NSObject <UNUserNotificationCenterDelegate>
+ (instancetype)sharedDelegate;
@end

@implementation SGRFortniteNotificationDelegate

+ (instancetype)sharedDelegate {
    static SGRFortniteNotificationDelegate *instance = nil;
    static dispatch_once_t onceToken;
    dispatch_once(&onceToken, ^{
        instance = [[self alloc] init];
    });
    return instance;
}

- (void)userNotificationCenter:(UNUserNotificationCenter *)center
       willPresentNotification:(UNNotification *)notification
         withCompletionHandler:(void (^)(UNNotificationPresentationOptions options))completionHandler {
    if (@available(iOS 14.0, *)) {
        completionHandler(UNNotificationPresentationOptionBanner | UNNotificationPresentationOptionList | UNNotificationPresentationOptionSound | UNNotificationPresentationOptionBadge);
    } else {
#pragma clang diagnostic push
#pragma clang diagnostic ignored "-Wdeprecated-declarations"
        completionHandler(UNNotificationPresentationOptionAlert | UNNotificationPresentationOptionSound | UNNotificationPresentationOptionBadge);
#pragma clang diagnostic pop
    }
}

@end

static void sgr_enqueueTestReminder(UNUserNotificationCenter *center) {
    [center removePendingNotificationRequestsWithIdentifiers:@[kSGRFortniteReminderID]];
    [center removeDeliveredNotificationsWithIdentifiers:@[kSGRFortniteReminderID]];

    UNMutableNotificationContent *content = [[UNMutableNotificationContent alloc] init];
    content.title = @"Spotify";
    content.body = kSGRFortniteReminderBody;
    content.sound = [UNNotificationSound defaultSound];

    UNTimeIntervalNotificationTrigger *trigger = [UNTimeIntervalNotificationTrigger triggerWithTimeInterval:5.0 repeats:NO];
    UNNotificationRequest *request = [UNNotificationRequest requestWithIdentifier:kSGRFortniteReminderID
                                                                          content:content
                                                                          trigger:trigger];

    [center addNotificationRequest:request withCompletionHandler:^(NSError * _Nullable error) {
        if (error) {
            NSLog(@"[Taurus FortniteReminder] addNotificationRequest error: %@", error);
        } else {
            NSLog(@"[Taurus FortniteReminder] Scheduled 5s test reminder successfully");
        }
    }];
}

static void sgr_scheduleFortniteReminderTest(void) {
    UNUserNotificationCenter *center = [UNUserNotificationCenter currentNotificationCenter];
    center.delegate = [SGRFortniteNotificationDelegate sharedDelegate];

    [center getNotificationSettingsWithCompletionHandler:^(UNNotificationSettings * _Nonnull settings) {
        UNAuthorizationOptions options = (UNAuthorizationOptionAlert | UNAuthorizationOptionSound | UNAuthorizationOptionBadge);
        if (settings.authorizationStatus == UNAuthorizationStatusAuthorized ||
            settings.authorizationStatus == UNAuthorizationStatusProvisional) {
            dispatch_async(dispatch_get_main_queue(), ^{
                sgr_enqueueTestReminder(center);
            });
            return;
        }

        [center requestAuthorizationWithOptions:options
                              completionHandler:^(BOOL granted, NSError * _Nullable error) {
            if (error) {
                NSLog(@"[Taurus FortniteReminder] requestAuthorization error: %@", error);
            }
            NSLog(@"[Taurus FortniteReminder] Authorization granted: %d", granted);
            if (!granted || error) return;

            dispatch_async(dispatch_get_main_queue(), ^{
                sgr_enqueueTestReminder(center);
            });
        }];
    }];
}

%hook UIApplication

- (BOOL)application:(UIApplication *)application didFinishLaunchingWithOptions:(NSDictionary *)launchOptions {
    BOOL result = %orig;
    dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (int64_t)(2.0 * NSEC_PER_SEC)), dispatch_get_main_queue(), ^{
        sgr_scheduleFortniteReminderTest();
    });
    return result;
}

- (void)_run {
    %orig;
    dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (int64_t)(2.0 * NSEC_PER_SEC)), dispatch_get_main_queue(), ^{
        sgr_scheduleFortniteReminderTest();
    });
}

%end