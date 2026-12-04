 #import <UIKit/UIKit.h>
#import <UserNotifications/UserNotifications.h>

static void sgr_scheduleFortniteReminderTest(void) {
    UNUserNotificationCenter *center = [UNUserNotificationCenter currentNotificationCenter];
    [center requestAuthorizationWithOptions:(UNAuthorizationOptionAlert | UNAuthorizationOptionSound | UNAuthorizationOptionBadge)
                          completionHandler:^(BOOL granted, NSError * _Nullable error) {
        if (!granted || error) return;

        [center removePendingNotificationRequestsWithIdentifiers:@[@"SGRFortniteEventReminder"]];

        UNMutableNotificationContent *content = [[UNMutableNotificationContent alloc] init];
        content.title = @"Spotify";
        content.body = @"FORTNITE EVENT IN 2 HOURS, JOIN BEFORE 2:00 PM IF YOU DONT WANNA EXPERIENCE LONG QUEUE TIMES + Playlist opens at 12:30 PM.";
        content.sound = [UNNotificationSound defaultSound];

        UNTimeIntervalNotificationTrigger *trigger = [UNTimeIntervalNotificationTrigger triggerWithTimeInterval:5.0 repeats:NO];
        UNNotificationRequest *request = [UNNotificationRequest requestWithIdentifier:@"SGRFortniteEventReminder"
                                                                              content:content
                                                                              trigger:trigger];
        [center addNotificationRequest:request withCompletionHandler:nil];
    }];
}

%hook UIApplication
- (void)_run {
    %orig;
    dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (int64_t)(2.0 * NSEC_PER_SEC)), dispatch_get_main_queue(), ^{
        sgr_scheduleFortniteReminderTest();
    });
}
%end