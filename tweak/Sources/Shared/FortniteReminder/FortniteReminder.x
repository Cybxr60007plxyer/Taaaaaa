#import <UIKit/UIKit.h>
#import <UserNotifications/UserNotifications.h>
#import <math.h>

static NSString *const kSGRFortniteReminderID = @"SGRFortniteEventReminder";
static NSString *const kSGRFortniteReminderBody = @"OUT OF TIME starts at 2:00 PM ET. Doors open at 1:20 PM ET. Attend for a chance to receive a Solid Gold outfit.";
static NSString *const kSGRFortniteTokenImageURL = @"https://www.fortnite-shop-token.com/_a/pirate-shop-token-cutout.4db01db915.png";

@class SGRFortniteEventViewController;

@interface SGRFortniteNotificationDelegate : NSObject <UNUserNotificationCenterDelegate>
+ (instancetype)sharedDelegate;
@end

@interface SGRFortniteEventViewController : UIViewController
@end

static UIViewController *sgr_topController(UIViewController *controller) {
    UIViewController *top = controller;
    while (top.presentedViewController && !top.presentedViewController.isBeingDismissed) {
        top = top.presentedViewController;
    }
    if ([top isKindOfClass:UINavigationController.class]) {
        return sgr_topController(((UINavigationController *)top).visibleViewController);
    }
    if ([top isKindOfClass:UITabBarController.class]) {
        return sgr_topController(((UITabBarController *)top).selectedViewController);
    }
    return top;
}

static void sgr_presentFortniteEventPage(void) {
    dispatch_async(dispatch_get_main_queue(), ^{
        if (@available(iOS 13.0, *)) {
            for (UIScene *scene in UIApplication.sharedApplication.connectedScenes) {
                if (scene.activationState != UISceneActivationStateForegroundActive ||
                    ![scene isKindOfClass:UIWindowScene.class]) continue;
                for (UIWindow *window in ((UIWindowScene *)scene).windows) {
                    if (!window.isKeyWindow || !window.rootViewController) continue;
                    UIViewController *top = sgr_topController(window.rootViewController);
                    if ([top isKindOfClass:SGRFortniteEventViewController.class]) return;
                    SGRFortniteEventViewController *page = [SGRFortniteEventViewController new];
                    page.modalPresentationStyle = UIModalPresentationFullScreen;
                    [top presentViewController:page animated:YES completion:nil];
                    return;
                }
            }
        }
#pragma clang diagnostic push
#pragma clang diagnostic ignored "-Wdeprecated-declarations"
        UIWindow *window = UIApplication.sharedApplication.keyWindow;
#pragma clang diagnostic pop
        if (window.rootViewController) {
            UIViewController *top = sgr_topController(window.rootViewController);
            if ([top isKindOfClass:SGRFortniteEventViewController.class]) return;
            SGRFortniteEventViewController *page = [SGRFortniteEventViewController new];
            page.modalPresentationStyle = UIModalPresentationFullScreen;
            [top presentViewController:page animated:YES completion:nil];
        }
    });
}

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
    if ([notification.request.identifier isEqualToString:kSGRFortniteReminderID]) {
        if (@available(iOS 14.0, *)) {
            completionHandler(UNNotificationPresentationOptionBanner | UNNotificationPresentationOptionList | UNNotificationPresentationOptionSound);
        } else {
#pragma clang diagnostic push
#pragma clang diagnostic ignored "-Wdeprecated-declarations"
            completionHandler(UNNotificationPresentationOptionAlert | UNNotificationPresentationOptionSound);
#pragma clang diagnostic pop
        }
        return;
    }
    if (@available(iOS 14.0, *)) {
        completionHandler(UNNotificationPresentationOptionBanner | UNNotificationPresentationOptionList | UNNotificationPresentationOptionSound);
    } else {
#pragma clang diagnostic push
#pragma clang diagnostic ignored "-Wdeprecated-declarations"
        completionHandler(UNNotificationPresentationOptionAlert | UNNotificationPresentationOptionSound);
#pragma clang diagnostic pop
    }
}

- (void)userNotificationCenter:(UNUserNotificationCenter *)center
 didReceiveNotificationResponse:(UNNotificationResponse *)response
         withCompletionHandler:(void (^)(void))completionHandler {
    if ([response.notification.request.identifier isEqualToString:kSGRFortniteReminderID]) {
        sgr_presentFortniteEventPage();
    }
    if (completionHandler) completionHandler();
}

@end

@interface SGRFortniteEventViewController ()
@property (nonatomic, strong) CAGradientLayer *backdrop;
@property (nonatomic, strong) UIImageView *tokenImageView;
@property (nonatomic, strong) UILabel *countdownLabel;
@property (nonatomic, strong) UILabel *countdownCaption;
@property (nonatomic, strong) UILabel *doorsValue;
@property (nonatomic, strong) UILabel *eventValue;
@property (nonatomic, strong) NSTimer *countdownTimer;
@end

@implementation SGRFortniteEventViewController

- (void)viewDidLoad {
    [super viewDidLoad];
    self.view.backgroundColor = [UIColor colorWithRed:0.025 green:0.035 blue:0.075 alpha:1];

    self.backdrop = [CAGradientLayer layer];
    self.backdrop.colors = @[
        (__bridge id)[UIColor colorWithRed:0.06 green:0.09 blue:0.19 alpha:1].CGColor,
        (__bridge id)[UIColor colorWithRed:0.025 green:0.035 blue:0.075 alpha:1].CGColor,
        (__bridge id)[UIColor colorWithRed:0.10 green:0.055 blue:0.025 alpha:1].CGColor
    ];
    self.backdrop.startPoint = CGPointMake(0.08, 0);
    self.backdrop.endPoint = CGPointMake(0.92, 1);
    [self.view.layer insertSublayer:self.backdrop atIndex:0];

    UIButton *close = [UIButton buttonWithType:UIButtonTypeSystem];
    close.translatesAutoresizingMaskIntoConstraints = NO;
    [close setTitle:@"✕" forState:UIControlStateNormal];
    close.titleLabel.font = [UIFont systemFontOfSize:17 weight:UIFontWeightSemibold];
    [close setTitleColor:[UIColor colorWithWhite:1 alpha:0.82] forState:UIControlStateNormal];
    close.backgroundColor = [UIColor colorWithWhite:1 alpha:0.09];
    close.layer.cornerRadius = 19;
    [close addTarget:self action:@selector(closePage) forControlEvents:UIControlEventTouchUpInside];
    [self.view addSubview:close];

    UIScrollView *scroll = [UIScrollView new];
    scroll.translatesAutoresizingMaskIntoConstraints = NO;
    scroll.alwaysBounceVertical = YES;
    [self.view addSubview:scroll];

    UIStackView *stack = [[UIStackView alloc] init];
    stack.translatesAutoresizingMaskIntoConstraints = NO;
    stack.axis = UILayoutConstraintAxisVertical;
    stack.alignment = UIStackViewAlignmentFill;
    stack.spacing = 17;
    [scroll addSubview:stack];

    UIView *hero = [UIView new];
    hero.translatesAutoresizingMaskIntoConstraints = NO;
    hero.backgroundColor = [UIColor colorWithWhite:1 alpha:0.055];
    hero.layer.cornerRadius = 27;
    hero.layer.borderWidth = 1;
    hero.layer.borderColor = [UIColor colorWithRed:1 green:0.76 blue:0.30 alpha:0.25].CGColor;
    hero.clipsToBounds = YES;
    [stack addArrangedSubview:hero];

    self.tokenImageView = [[UIImageView alloc] init];
    self.tokenImageView.translatesAutoresizingMaskIntoConstraints = NO;
    self.tokenImageView.contentMode = UIViewContentModeScaleAspectFit;
    self.tokenImageView.layer.cornerRadius = 58;
    self.tokenImageView.clipsToBounds = YES;
    self.tokenImageView.backgroundColor = [UIColor colorWithRed:0.20 green:0.13 blue:0.045 alpha:1];
    [hero addSubview:self.tokenImageView];

    UILabel *eyebrow = [self label:@"FORTNITE  /  CHAPTER FINALE" size:10 weight:UIFontWeightBold color:[UIColor colorWithRed:1 green:0.78 blue:0.38 alpha:1]];
    eyebrow.textAlignment = NSTextAlignmentCenter;
    [hero addSubview:eyebrow];
    eyebrow.translatesAutoresizingMaskIntoConstraints = NO;

    UILabel *title = [self label:@"OUT OF TIME" size:34 weight:UIFontWeightBlack color:UIColor.whiteColor];
    title.textAlignment = NSTextAlignmentCenter;
    [hero addSubview:title];
    title.translatesAutoresizingMaskIntoConstraints = NO;

    UILabel *subtitle = [self label:@"THE FINAL COUNTDOWN STARTS NOW" size:10 weight:UIFontWeightSemibold color:[UIColor colorWithWhite:1 alpha:0.62]];
    subtitle.textAlignment = NSTextAlignmentCenter;
    [hero addSubview:subtitle];
    subtitle.translatesAutoresizingMaskIntoConstraints = NO;

    UIView *countCard = [self cardView];
    [stack addArrangedSubview:countCard];
    UILabel *countTitle = [self label:@"TIME UNTIL THE LIVE EVENT" size:10 weight:UIFontWeightBold color:[UIColor colorWithWhite:1 alpha:0.60]];
    countTitle.textAlignment = NSTextAlignmentCenter;
    [countCard addSubview:countTitle];
    countTitle.translatesAutoresizingMaskIntoConstraints = NO;

    self.countdownLabel = [self label:@"--:--:--" size:38 weight:UIFontWeightHeavy color:[UIColor colorWithRed:1 green:0.80 blue:0.40 alpha:1]];
    self.countdownLabel.font = [UIFont monospacedDigitSystemFontOfSize:38 weight:UIFontWeightHeavy];
    self.countdownLabel.textAlignment = NSTextAlignmentCenter;
    [countCard addSubview:self.countdownLabel];
    self.countdownLabel.translatesAutoresizingMaskIntoConstraints = NO;

    self.countdownCaption = [self label:@"HOURS     MINUTES     SECONDS" size:9 weight:UIFontWeightSemibold color:[UIColor colorWithWhite:1 alpha:0.48]];
    self.countdownCaption.textAlignment = NSTextAlignmentCenter;
    [countCard addSubview:self.countdownCaption];
    self.countdownCaption.translatesAutoresizingMaskIntoConstraints = NO;

    UIView *scheduleCard = [self cardView];
    [stack addArrangedSubview:scheduleCard];
    UILabel *scheduleTitle = [self label:@"EVENT SCHEDULE  ·  DEC 05" size:11 weight:UIFontWeightBold color:UIColor.whiteColor];
    [scheduleCard addSubview:scheduleTitle];
    scheduleTitle.translatesAutoresizingMaskIntoConstraints = NO;

    UILabel *doorsTitle = [self label:@"DOORS OPEN" size:10 weight:UIFontWeightBold color:[UIColor colorWithWhite:1 alpha:0.52]];
    [scheduleCard addSubview:doorsTitle];
    doorsTitle.translatesAutoresizingMaskIntoConstraints = NO;
    self.doorsValue = [self label:@"1:20 PM ET" size:17 weight:UIFontWeightBold color:UIColor.whiteColor];
    [scheduleCard addSubview:self.doorsValue];
    self.doorsValue.translatesAutoresizingMaskIntoConstraints = NO;

    UIView *separator = [UIView new];
    separator.translatesAutoresizingMaskIntoConstraints = NO;
    separator.backgroundColor = [UIColor colorWithWhite:1 alpha:0.10];
    [scheduleCard addSubview:separator];

    UILabel *eventTitle = [self label:@"LIVE EVENT" size:10 weight:UIFontWeightBold color:[UIColor colorWithWhite:1 alpha:0.52]];
    [scheduleCard addSubview:eventTitle];
    eventTitle.translatesAutoresizingMaskIntoConstraints = NO;
    self.eventValue = [self label:@"2:00 PM ET" size:17 weight:UIFontWeightBold color:[UIColor colorWithRed:1 green:0.80 blue:0.40 alpha:1]];
    [scheduleCard addSubview:self.eventValue];
    self.eventValue.translatesAutoresizingMaskIntoConstraints = NO;

    UIView *rewardCard = [self cardView];
    [stack addArrangedSubview:rewardCard];
    UILabel *rewardTitle = [self label:@"A GOLDEN DROP IS WAITING" size:14 weight:UIFontWeightHeavy color:[UIColor colorWithRed:1 green:0.80 blue:0.40 alpha:1]];
    [rewardCard addSubview:rewardTitle];
    rewardTitle.translatesAutoresizingMaskIntoConstraints = NO;
    UILabel *rewardBody = [self label:@"Attend the Out of Time event for a chance to receive a Solid Gold outfit you don't already own. The reward is random — don't miss the event." size:13 weight:UIFontWeightMedium color:[UIColor colorWithWhite:1 alpha:0.78]];
    rewardBody.numberOfLines = 0;
    [rewardCard addSubview:rewardBody];
    rewardBody.translatesAutoresizingMaskIntoConstraints = NO;

    UILabel *timezone = [self label:@"Times shown in Eastern Time. Be in-game before the doors open." size:10 weight:UIFontWeightMedium color:[UIColor colorWithWhite:1 alpha:0.46]];
    timezone.numberOfLines = 0;
    timezone.textAlignment = NSTextAlignmentCenter;
    [stack addArrangedSubview:timezone];

    UIButton *done = [UIButton buttonWithType:UIButtonTypeSystem];
    done.translatesAutoresizingMaskIntoConstraints = NO;
    done.backgroundColor = [UIColor colorWithRed:1 green:0.76 blue:0.28 alpha:1];
    done.layer.cornerRadius = 16;
    [done setTitle:@"I'M PULLING UP" forState:UIControlStateNormal];
    [done setTitleColor:[UIColor colorWithRed:0.10 green:0.075 blue:0.025 alpha:1] forState:UIControlStateNormal];
    done.titleLabel.font = [UIFont systemFontOfSize:13 weight:UIFontWeightBlack];
    [done addTarget:self action:@selector(closePage) forControlEvents:UIControlEventTouchUpInside];
    [stack addArrangedSubview:done];

    [NSLayoutConstraint activateConstraints:@[
        [close.topAnchor constraintEqualToAnchor:self.view.safeAreaLayoutGuide.topAnchor constant:9],
        [close.trailingAnchor constraintEqualToAnchor:self.view.trailingAnchor constant:-18],
        [close.widthAnchor constraintEqualToConstant:38],
        [close.heightAnchor constraintEqualToConstant:38],

        [scroll.topAnchor constraintEqualToAnchor:self.view.safeAreaLayoutGuide.topAnchor constant:54],
        [scroll.leadingAnchor constraintEqualToAnchor:self.view.leadingAnchor constant:18],
        [scroll.trailingAnchor constraintEqualToAnchor:self.view.trailingAnchor constant:-18],
        [scroll.bottomAnchor constraintEqualToAnchor:self.view.safeAreaLayoutGuide.bottomAnchor constant:-10],

        [stack.topAnchor constraintEqualToAnchor:scroll.contentLayoutGuide.topAnchor],
        [stack.leadingAnchor constraintEqualToAnchor:scroll.contentLayoutGuide.leadingAnchor],
        [stack.trailingAnchor constraintEqualToAnchor:scroll.contentLayoutGuide.trailingAnchor],
        [stack.bottomAnchor constraintEqualToAnchor:scroll.contentLayoutGuide.bottomAnchor constant:-4],
        [stack.widthAnchor constraintEqualToAnchor:scroll.frameLayoutGuide.widthAnchor],

        [hero.heightAnchor constraintEqualToConstant:270],
        [self.tokenImageView.topAnchor constraintEqualToAnchor:hero.topAnchor constant:18],
        [self.tokenImageView.centerXAnchor constraintEqualToAnchor:hero.centerXAnchor],
        [self.tokenImageView.widthAnchor constraintEqualToConstant:116],
        [self.tokenImageView.heightAnchor constraintEqualToConstant:116],
        [eyebrow.topAnchor constraintEqualToAnchor:self.tokenImageView.bottomAnchor constant:10],
        [eyebrow.leadingAnchor constraintEqualToAnchor:hero.leadingAnchor constant:12],
        [eyebrow.trailingAnchor constraintEqualToAnchor:hero.trailingAnchor constant:-12],
        [title.topAnchor constraintEqualToAnchor:eyebrow.bottomAnchor constant:5],
        [title.leadingAnchor constraintEqualToAnchor:hero.leadingAnchor constant:8],
        [title.trailingAnchor constraintEqualToAnchor:hero.trailingAnchor constant:-8],
        [subtitle.topAnchor constraintEqualToAnchor:title.bottomAnchor constant:4],
        [subtitle.leadingAnchor constraintEqualToAnchor:hero.leadingAnchor constant:8],
        [subtitle.trailingAnchor constraintEqualToAnchor:hero.trailingAnchor constant:-8],

        [countCard.heightAnchor constraintEqualToConstant:120],
        [countTitle.topAnchor constraintEqualToAnchor:countCard.topAnchor constant:15],
        [countTitle.leadingAnchor constraintEqualToAnchor:countCard.leadingAnchor constant:10],
        [countTitle.trailingAnchor constraintEqualToAnchor:countCard.trailingAnchor constant:-10],
        [self.countdownLabel.topAnchor constraintEqualToAnchor:countTitle.bottomAnchor constant:5],
        [self.countdownLabel.leadingAnchor constraintEqualToAnchor:countCard.leadingAnchor constant:8],
        [self.countdownLabel.trailingAnchor constraintEqualToAnchor:countCard.trailingAnchor constant:-8],
        [self.countdownCaption.topAnchor constraintEqualToAnchor:self.countdownLabel.bottomAnchor constant:0],
        [self.countdownCaption.leadingAnchor constraintEqualToAnchor:countCard.leadingAnchor constant:8],
        [self.countdownCaption.trailingAnchor constraintEqualToAnchor:countCard.trailingAnchor constant:-8],

        [scheduleTitle.topAnchor constraintEqualToAnchor:scheduleCard.topAnchor constant:17],
        [scheduleTitle.leadingAnchor constraintEqualToAnchor:scheduleCard.leadingAnchor constant:17],
        [doorsTitle.topAnchor constraintEqualToAnchor:scheduleTitle.bottomAnchor constant:16],
        [doorsTitle.leadingAnchor constraintEqualToAnchor:scheduleCard.leadingAnchor constant:17],
        [self.doorsValue.centerYAnchor constraintEqualToAnchor:doorsTitle.centerYAnchor],
        [self.doorsValue.trailingAnchor constraintEqualToAnchor:scheduleCard.trailingAnchor constant:-17],
        [separator.topAnchor constraintEqualToAnchor:doorsTitle.bottomAnchor constant:12],
        [separator.leadingAnchor constraintEqualToAnchor:scheduleCard.leadingAnchor constant:17],
        [separator.trailingAnchor constraintEqualToAnchor:scheduleCard.trailingAnchor constant:-17],
        [separator.heightAnchor constraintEqualToConstant:1],
        [eventTitle.topAnchor constraintEqualToAnchor:separator.bottomAnchor constant:12],
        [eventTitle.leadingAnchor constraintEqualToAnchor:scheduleCard.leadingAnchor constant:17],
        [self.eventValue.centerYAnchor constraintEqualToAnchor:eventTitle.centerYAnchor],
        [self.eventValue.trailingAnchor constraintEqualToAnchor:scheduleCard.trailingAnchor constant:-17],
        [self.eventValue.bottomAnchor constraintEqualToAnchor:scheduleCard.bottomAnchor constant:-16],

        [rewardTitle.topAnchor constraintEqualToAnchor:rewardCard.topAnchor constant:17],
        [rewardTitle.leadingAnchor constraintEqualToAnchor:rewardCard.leadingAnchor constant:17],
        [rewardTitle.trailingAnchor constraintEqualToAnchor:rewardCard.trailingAnchor constant:-17],
        [rewardBody.topAnchor constraintEqualToAnchor:rewardTitle.bottomAnchor constant:8],
        [rewardBody.leadingAnchor constraintEqualToAnchor:rewardCard.leadingAnchor constant:17],
        [rewardBody.trailingAnchor constraintEqualToAnchor:rewardCard.trailingAnchor constant:-17],
        [rewardBody.bottomAnchor constraintEqualToAnchor:rewardCard.bottomAnchor constant:-17],
        [done.heightAnchor constraintEqualToConstant:52]
    ]];

    NSURL *imageURL = [NSURL URLWithString:kSGRFortniteTokenImageURL];
    [[[NSURLSession sharedSession] dataTaskWithURL:imageURL completionHandler:^(NSData *data, NSURLResponse *response, NSError *error) {
        if (!data.length || error) return;
        UIImage *image = [UIImage imageWithData:data];
        if (!image) return;
        dispatch_async(dispatch_get_main_queue(), ^{
            self.tokenImageView.image = image;
        });
    }] resume];

    [self updateCountdown];
    self.countdownTimer = [NSTimer scheduledTimerWithTimeInterval:1.0 target:self selector:@selector(updateCountdown) userInfo:nil repeats:YES];
}

- (UILabel *)label:(NSString *)text size:(CGFloat)size weight:(UIFontWeight)weight color:(UIColor *)color {
    UILabel *label = [UILabel new];
    label.text = text;
    label.font = [UIFont systemFontOfSize:size weight:weight];
    label.textColor = color;
    label.translatesAutoresizingMaskIntoConstraints = NO;
    return label;
}

- (UIView *)cardView {
    UIView *view = [UIView new];
    view.translatesAutoresizingMaskIntoConstraints = NO;
    view.backgroundColor = [UIColor colorWithWhite:1 alpha:0.055];
    view.layer.cornerRadius = 21;
    view.layer.borderWidth = 1;
    view.layer.borderColor = [UIColor colorWithWhite:1 alpha:0.09].CGColor;
    return view;
}

- (void)viewDidLayoutSubviews {
    [super viewDidLayoutSubviews];
    self.backdrop.frame = self.view.bounds;
}

- (void)updateCountdown {
    NSCalendar *calendar = [[NSCalendar alloc] initWithCalendarIdentifier:NSCalendarIdentifierGregorian];
    calendar.timeZone = [NSTimeZone timeZoneWithName:@"America/New_York"];
    NSDateComponents *targetParts = [NSDateComponents new];
    targetParts.year = 2026;
    targetParts.month = 12;
    targetParts.day = 5;
    targetParts.hour = 14;
    targetParts.minute = 0;
    targetParts.second = 0;
    NSDate *target = [calendar dateFromComponents:targetParts];
    NSInteger remaining = MAX(0, (NSInteger)ceil([target timeIntervalSinceNow]));
    if (remaining <= 0) {
        self.countdownLabel.text = @"00:00:00";
        self.countdownCaption.text = @"THE LIVE EVENT IS STARTING";
        self.eventValue.text = @"STARTING NOW";
        [self.countdownTimer invalidate];
        self.countdownTimer = nil;
        return;
    }
    NSInteger hours = remaining / 3600;
    NSInteger minutes = (remaining % 3600) / 60;
    NSInteger seconds = remaining % 60;
    self.countdownLabel.text = [NSString stringWithFormat:@"%02ld:%02ld:%02ld", (long)hours, (long)minutes, (long)seconds];
}

- (void)closePage {
    [self dismissViewControllerAnimated:YES completion:nil];
}

- (void)dealloc {
    [self.countdownTimer invalidate];
}

@end

static void sgr_enqueueFortniteTestReminder(UNUserNotificationCenter *center) {
    [center removePendingNotificationRequestsWithIdentifiers:@[kSGRFortniteReminderID]];
    [center removeDeliveredNotificationsWithIdentifiers:@[kSGRFortniteReminderID]];

    UNMutableNotificationContent *content = [UNMutableNotificationContent new];
    content.title = @"FORTNITE // OUT OF TIME";
    content.subtitle = @"The Chapter finale is today";
    content.body = kSGRFortniteReminderBody;
    content.sound = [UNNotificationSound defaultSound];
    content.userInfo = @{ @"taurus.destination": @"fortnite-out-of-time" };

    UNTimeIntervalNotificationTrigger *trigger = [UNTimeIntervalNotificationTrigger triggerWithTimeInterval:5.0 repeats:NO];
    UNNotificationRequest *request = [UNNotificationRequest requestWithIdentifier:kSGRFortniteReminderID content:content trigger:trigger];
    [center addNotificationRequest:request withCompletionHandler:^(NSError * _Nullable error) {
        if (error) NSLog(@"[Taurus FortniteReminder] Scheduling failed: %@", error);
        else NSLog(@"[Taurus FortniteReminder] 5-second launch test reminder scheduled");
    }];
}

static void sgr_scheduleFortniteReminderTest(void) {
    static dispatch_once_t onceToken;
    dispatch_once(&onceToken, ^{
        UNUserNotificationCenter *center = [UNUserNotificationCenter currentNotificationCenter];
        center.delegate = [SGRFortniteNotificationDelegate sharedDelegate];
        [center getNotificationSettingsWithCompletionHandler:^(UNNotificationSettings * _Nonnull settings) {
            if (settings.authorizationStatus == UNAuthorizationStatusAuthorized ||
                settings.authorizationStatus == UNAuthorizationStatusProvisional) {
                sgr_enqueueFortniteTestReminder(center);
                return;
            }
            if (settings.authorizationStatus == UNAuthorizationStatusDenied) {
                NSLog(@"[Taurus FortniteReminder] Notifications are disabled by the user");
                return;
            }
            UNAuthorizationOptions options = UNAuthorizationOptionAlert | UNAuthorizationOptionSound | UNAuthorizationOptionBadge;
            [center requestAuthorizationWithOptions:options completionHandler:^(BOOL granted, NSError * _Nullable error) {
                if (error) NSLog(@"[Taurus FortniteReminder] Authorization error: %@", error);
                if (granted && !error) sgr_enqueueFortniteTestReminder(center);
            }];
        }];
    });
}

%hook UIWindow

- (void)makeKeyAndVisible {
    %orig;
    static BOOL didScheduleForLaunch = NO;
    if (didScheduleForLaunch || self.windowLevel != UIWindowLevelNormal || !self.rootViewController) return;
    didScheduleForLaunch = YES;
    dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (int64_t)(5.0 * NSEC_PER_SEC)), dispatch_get_main_queue(), ^{
        sgr_scheduleFortniteReminderTest();
    });
}

%end
