#import <UIKit/UIKit.h>
#import <UserNotifications/UserNotifications.h>
#import <AVFoundation/AVFoundation.h>
#import <AudioToolbox/AudioToolbox.h>
#import <math.h>
#import <stdint.h>
#import <string.h>

static NSString *const kSGRFortniteReminderID = @"SGRFortniteEventReminder";
static NSString *const kSGRFortniteReminderBody = @"OUT OF TIME starts at 2:00 PM ET. Doors open at 1:20 PM ET. Attend for a chance to receive a Solid Gold outfit.";
static NSString *const kSGRFortniteTokenImageURL = @"https://www.fortnite-shop-token.com/_a/pirate-shop-token-cutout.4db01db915.png";

static void sgr_writeLE16(uint8_t *bytes, uint16_t value) {
    bytes[0] = (uint8_t)(value & 0xff);
    bytes[1] = (uint8_t)((value >> 8) & 0xff);
}

static void sgr_writeLE32(uint8_t *bytes, uint32_t value) {
    bytes[0] = (uint8_t)(value & 0xff);
    bytes[1] = (uint8_t)((value >> 8) & 0xff);
    bytes[2] = (uint8_t)((value >> 16) & 0xff);
    bytes[3] = (uint8_t)((value >> 24) & 0xff);
}

// Original synthesized live-event score, opening impact, countdown ticks and finale stinger.
static NSData *sgr_fortniteAudioData(NSUInteger kind) {
    const uint32_t sampleRate = 22050;
    const double duration = kind == 0 ? 48.0 : (kind == 1 ? 1.35 : (kind == 2 ? 0.10 : (kind == 3 ? 0.34 : 2.1)));
    const uint32_t frames = (uint32_t)(sampleRate * duration);
    NSMutableData *data = [NSMutableData dataWithLength:44 + frames * sizeof(int16_t)];
    uint8_t *bytes = (uint8_t *)data.mutableBytes;
    memcpy(bytes, "RIFF", 4);
    sgr_writeLE32(bytes + 4, (uint32_t)(36 + frames * 2));
    memcpy(bytes + 8, "WAVEfmt ", 8);
    sgr_writeLE32(bytes + 16, 16);
    sgr_writeLE16(bytes + 20, 1);
    sgr_writeLE16(bytes + 22, 1);
    sgr_writeLE32(bytes + 24, sampleRate);
    sgr_writeLE32(bytes + 28, sampleRate * 2);
    sgr_writeLE16(bytes + 32, 2);
    sgr_writeLE16(bytes + 34, 16);
    memcpy(bytes + 36, "data", 4);
    sgr_writeLE32(bytes + 40, frames * 2);
    int16_t *samples = (int16_t *)(bytes + 44);
    for (uint32_t i = 0; i < frames; i++) {
        double t = (double)i / sampleRate;
        double envelope = 0.0;
        double sample = 0.0;
        if (kind == 0) {
            // Original 48-second OG-inspired live-event score, arranged in three rising acts.
            // 120 BPM, C minor progression, evolving pads, arpeggio, bass, drums and finale.
            const double beat = 0.5;
            const int chordRoots[4] = {48, 44, 39, 46}; // Cm, Ab, Eb, Bb
            const int chordIntervals[4] = {0, 3, 7, 10};
            const int melody[32] = {
                72, 79, 75, 82, 79, 75, 72, 70,
                72, 75, 79, 84, 82, 79, 75, 72,
                75, 82, 79, 87, 84, 82, 79, 75,
                72, 79, 84, 87, 84, 82, 79, 75
            };
            double beatPosition = t / beat;
            int beatIndex = (int)floor(beatPosition);
            int barIndex = ((int)floor(t / 2.0)) % 8;
            int chordIndex = (barIndex / 2) % 4;
            double beatPhase = beatPosition - floor(beatPosition);
            double act = t < 16.0 ? 0.0 : (t < 32.0 ? 1.0 : 2.0);
            double actProgress = fmod(t, 16.0) / 16.0;
            double fadeIn = fmin(1.0, t / 2.5);
            double fadeOut = fmin(1.0, (duration - t) / 1.8);
            double chord = 0.0;
            for (int n = 0; n < 4; n++) {
                double midi = chordRoots[chordIndex] + chordIntervals[n] + (n == 3 ? 12 : 0);
                double hz = 440.0 * pow(2.0, (midi - 69.0) / 12.0);
                double vibrato = 1.0 + 0.0025 * sin(2.0 * M_PI * 5.0 * t);
                double voice = sin(2.0 * M_PI * hz * vibrato * t)
                    + 0.20 * sin(2.0 * M_PI * hz * 2.003 * t);
                chord += voice * (n == 0 ? 0.105 : 0.068);
            }
            double padPulse = 0.82 + 0.18 * sin(2.0 * M_PI * 0.125 * t);
            double pad = chord * padPulse * (act == 0.0 ? 0.70 : 0.92);
            int melodyIndex = ((int)floor(beatPosition * 2.0)) % 32;
            double melodyPhase = fmod(beatPosition * 2.0, 1.0);
            double melodyHz = 440.0 * pow(2.0, (melody[melodyIndex] - 69.0) / 12.0);
            double melodyEnvelope = (1.0 - exp(-melodyPhase * 35.0)) * exp(-melodyPhase * 2.4);
            double lead = (sin(2.0 * M_PI * melodyHz * t)
                + 0.32 * sin(2.0 * M_PI * melodyHz * 2.0 * t)
                + 0.12 * sin(2.0 * M_PI * melodyHz * 3.0 * t))
                * melodyEnvelope * (act == 0.0 ? 0.15 : (act == 1.0 ? 0.22 : 0.29));
            double arp = 0.0;
            const int arpSteps[4] = {0, 7, 12, 7};
            int arpIndex = ((int)floor(beatPosition * 2.0)) % 4;
            double arpMidi = chordRoots[chordIndex] + 24 + arpSteps[arpIndex];
            double arpHz = 440.0 * pow(2.0, (arpMidi - 69.0) / 12.0);
            double arpPhase = fmod(beatPosition * 2.0, 1.0);
            double arpEnvelope = exp(-arpPhase * 5.0);
            arp = (sin(2.0 * M_PI * arpHz * t) + 0.22 * sin(2.0 * M_PI * arpHz * 2.0 * t))
                * arpEnvelope * (act == 0.0 ? 0.045 : (act == 1.0 ? 0.075 : 0.095));
            double bassHz = 440.0 * pow(2.0, (chordRoots[chordIndex] - 69.0) / 12.0);
            double bassEnvelope = 0.72 + 0.28 * sin(2.0 * M_PI * beatPhase);
            double bass = (sin(2.0 * M_PI * bassHz * 0.5 * t)
                + 0.24 * sin(2.0 * M_PI * bassHz * t))
                * bassEnvelope * (act == 0.0 ? 0.13 : 0.23);
            double kickPhase = fmod(t, beat);
            double kickEnvelope = exp(-kickPhase * 18.0);
            double kick = sin(2.0 * M_PI * (78.0 - 42.0 * kickPhase) * kickPhase)
                * kickEnvelope * (act == 0.0 ? 0.12 : (act == 1.0 ? 0.28 : 0.40));
            double barBeat = fmod(beatPosition, 4.0);
            double snarePhase = fmod(t, beat * 2.0);
            double snareEnvelope = exp(-snarePhase * 24.0);
            double noise = sin(2.0 * M_PI * 1733.0 * t) * 0.45
                + sin(2.0 * M_PI * 2311.0 * t) * 0.30
                + sin(2.0 * M_PI * 3191.0 * t) * 0.25;
            BOOL snareHit = ((barBeat > 1.0) && (barBeat < 1.08))
                || ((barBeat > 3.0) && (barBeat < 3.08));
            double snare = (act > 0.0 && snareHit)
                ? noise * snareEnvelope * (act == 1.0 ? 0.12 : 0.23) : 0.0;
            double hatPhase = fmod(t, beat * 0.5);
            double hatEnvelope = exp(-hatPhase * 75.0);
            double hat = (sin(2.0 * M_PI * 6200.0 * t) * 0.55
                + sin(2.0 * M_PI * 8100.0 * t) * 0.45)
                * hatEnvelope * (act == 0.0 ? 0.018 : (act == 1.0 ? 0.045 : 0.065));
            double riserHz = 280.0 + 1500.0 * (t / duration);
            double riser = sin(2.0 * M_PI * riserHz * t)
                * (0.018 + 0.065 * (t / duration)) * (0.5 + 0.5 * sin(2.0 * M_PI * 0.25 * t));
            double downbeatImpact = 0.0;
            if (act > 0.0 && beatIndex % 8 == 0) {
                double impactPhase = fmod(t, 4.0);
                downbeatImpact = sin(2.0 * M_PI * 58.0 * impactPhase)
                    * exp(-impactPhase * 10.0) * (act == 2.0 ? 0.13 : 0.07);
            }
            // The third act opens up into the strongest drum and lead section.
            double actLift = act == 2.0 ? 1.13 : 1.0;
            sample = (pad + lead + arp + bass + kick + snare + hat + riser + downbeatImpact)
                * actLift * fadeIn * fadeOut * 0.78;
            (void)actProgress;
        } else if (kind == 1) {
            envelope = exp(-3.0 * t) * fmin(1.0, t * 22.0);
            double sweep = sin(2.0 * M_PI * (105.0 * t - 31.0 * t * t));
            double impactBody = sin(2.0 * M_PI * 180.0 * t) * 0.28 + sin(2.0 * M_PI * 360.0 * t) * 0.20;
            double bright = sin(2.0 * M_PI * 720.0 * t) * 0.12 + sin(2.0 * M_PI * 1080.0 * t) * 0.07;
            sample = (sweep * 0.52 + impactBody + bright) * envelope * 0.90;
        } else if (kind == 2) {
            envelope = exp(-48.0 * t);
            sample = sin(2.0 * M_PI * 1450.0 * t) * envelope * 0.28;
        } else if (kind == 3) {
            envelope = exp(-7.0 * t);
            sample = (sin(2.0 * M_PI * 440.0 * t) * 0.48 + sin(2.0 * M_PI * 660.0 * t) * 0.30) * envelope * 0.52;
        } else {
            envelope = exp(-2.25 * t);
            double sub = sin(2.0 * M_PI * (48.0 * t - 5.0 * t * t));
            double body = sin(2.0 * M_PI * 120.0 * t) * 0.22 + sin(2.0 * M_PI * 240.0 * t) * 0.18;
            double shimmer = (sin(2.0 * M_PI * 440.0 * t) * 0.12 +
                              sin(2.0 * M_PI * 880.0 * t) * 0.10 +
                              sin(2.0 * M_PI * 1320.0 * t) * 0.06) * exp(-3.5 * t);
            sample = (sub * 0.48 + body + shimmer) * envelope * 0.92;
        }
        sample = fmax(-0.98, fmin(0.98, sample));
        samples[i] = (int16_t)(sample * 32767.0);
    }
    return data;
}

@class SGRFortniteEventViewController;

@interface SGRFortniteNotificationDelegate : NSObject <UNUserNotificationCenterDelegate>
@property (nonatomic, weak) id<UNUserNotificationCenterDelegate> previousDelegate;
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
    id<UNUserNotificationCenterDelegate> previous = self.previousDelegate;
    if (previous && [previous respondsToSelector:_cmd]) {
        [previous userNotificationCenter:center willPresentNotification:notification withCompletionHandler:completionHandler];
    } else {
        completionHandler(UNNotificationPresentationOptionNone);
    }
}

- (void)userNotificationCenter:(UNUserNotificationCenter *)center
 didReceiveNotificationResponse:(UNNotificationResponse *)response
         withCompletionHandler:(void (^)(void))completionHandler {
    if ([response.notification.request.identifier isEqualToString:kSGRFortniteReminderID]) {
        sgr_presentFortniteEventPage();
    }
    id<UNUserNotificationCenterDelegate> previous = self.previousDelegate;
    if (previous && [previous respondsToSelector:_cmd]) {
        [previous userNotificationCenter:center didReceiveNotificationResponse:response withCompletionHandler:^{
            if (completionHandler) completionHandler();
        }];
    } else if (completionHandler) {
        completionHandler();
    }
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
@property (nonatomic, strong) UIButton *soundButton;
@property (nonatomic, strong) AVAudioPlayer *ambiencePlayer;
@property (nonatomic, strong) AVAudioPlayer *effectPlayer;
@property (nonatomic, copy) AVAudioSessionCategory previousAudioCategory;
@property (nonatomic, copy) AVAudioSessionMode previousAudioMode;
@property (nonatomic, assign) AVAudioSessionCategoryOptions previousAudioOptions;
@property (nonatomic, assign) BOOL hasSavedAudioSession;
@property (nonatomic, assign) BOOL soundEnabled;
@property (nonatomic, assign) BOOL eventSoundPlayed;
@property (nonatomic, assign) BOOL eventHasStarted;
@property (nonatomic, assign) NSInteger eventElapsed;
@property (nonatomic, strong) UIView *eventOverlay;
@property (nonatomic, strong) UIImageView *eventTokenView;
@property (nonatomic, strong) UILabel *eventPhaseLabel;
@property (nonatomic, strong) UILabel *eventHeadlineLabel;
@property (nonatomic, strong) UILabel *eventDetailLabel;
@property (nonatomic, strong) UIView *eventCoreView;
@property (nonatomic, strong) NSTimer *eventStageTimer;
@property (nonatomic, assign) NSInteger lastSoundCountdownSecond;
@property (nonatomic, assign) BOOL hasInstalledPageCorruptionFX;
@end

@implementation SGRFortniteEventViewController

- (void)viewDidLoad {
    [super viewDidLoad];
    self.view.backgroundColor = [UIColor colorWithRed:0.025 green:0.035 blue:0.075 alpha:1];
    self.soundEnabled = YES;
    self.lastSoundCountdownSecond = NSIntegerMax;
    NSNotificationCenter *notifications = NSNotificationCenter.defaultCenter;
    [notifications addObserver:self selector:@selector(fortniteAppDidEnterBackground) name:UIApplicationDidEnterBackgroundNotification object:nil];
    [notifications addObserver:self selector:@selector(fortniteAppWillEnterForeground) name:UIApplicationWillEnterForegroundNotification object:nil];

    self.backdrop = [CAGradientLayer layer];
    self.backdrop.colors = @[
        (__bridge id)[UIColor colorWithRed:0.06 green:0.09 blue:0.19 alpha:1].CGColor,
        (__bridge id)[UIColor colorWithRed:0.025 green:0.035 blue:0.075 alpha:1].CGColor,
        (__bridge id)[UIColor colorWithRed:0.10 green:0.055 blue:0.025 alpha:1].CGColor
    ];
    self.backdrop.startPoint = CGPointMake(0.08, 0);
    self.backdrop.endPoint = CGPointMake(0.92, 1);
    [self.view.layer insertSublayer:self.backdrop atIndex:0];

    [self installCorruptionFXInView:self.view intensity:1.0];


    self.soundButton = [UIButton buttonWithType:UIButtonTypeSystem];
    self.soundButton.translatesAutoresizingMaskIntoConstraints = NO;
    [self.soundButton setTitle:@"♫ SOUND ON" forState:UIControlStateNormal];
    self.soundButton.titleLabel.font = [UIFont systemFontOfSize:10 weight:UIFontWeightBold];
    [self.soundButton setTitleColor:[UIColor colorWithWhite:1 alpha:0.88] forState:UIControlStateNormal];
    self.soundButton.backgroundColor = [UIColor colorWithWhite:1 alpha:0.09];
    self.soundButton.layer.cornerRadius = 17;
    [self.soundButton addTarget:self action:@selector(toggleSound) forControlEvents:UIControlEventTouchUpInside];
    [self.view addSubview:self.soundButton];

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

    self.tokenImageView.layer.borderWidth = 1.5;
    self.tokenImageView.layer.borderColor = [UIColor colorWithRed:0.35 green:0.88 blue:1 alpha:0.82].CGColor;
    self.tokenImageView.layer.shadowColor = [UIColor colorWithRed:0.25 green:0.70 blue:1 alpha:1].CGColor;
    self.tokenImageView.layer.shadowRadius = 22;
    self.tokenImageView.layer.shadowOpacity = 0.85;
    CABasicAnimation *tokenSpin = [CABasicAnimation animationWithKeyPath:@"transform.rotation.y"];
    tokenSpin.fromValue = @-0.20;
    tokenSpin.toValue = @(M_PI * 2.0 - 0.20);
    tokenSpin.duration = 9.0;
    tokenSpin.repeatCount = HUGE_VALF;
    [self.tokenImageView.layer addAnimation:tokenSpin forKey:@"sgr.corrupt.token3D"];
    CABasicAnimation *tokenFloat = [CABasicAnimation animationWithKeyPath:@"transform.translation.y"];
    tokenFloat.fromValue = @-5;
    tokenFloat.toValue = @5;
    tokenFloat.duration = 2.4;
    tokenFloat.autoreverses = YES;
    tokenFloat.repeatCount = HUGE_VALF;
    tokenFloat.timingFunction = [CAMediaTimingFunction functionWithName:kCAMediaTimingFunctionEaseInEaseOut];
    [self.tokenImageView.layer addAnimation:tokenFloat forKey:@"sgr.corrupt.tokenFloat"];

    UILabel *eyebrow = [self label:@"FORTNITE  /  GENO: OVERRIDE" size:10 weight:UIFontWeightBold color:[UIColor colorWithRed:1 green:0.78 blue:0.38 alpha:1]];
    eyebrow.textAlignment = NSTextAlignmentCenter;
    [hero addSubview:eyebrow];
    eyebrow.translatesAutoresizingMaskIntoConstraints = NO;

    UILabel *title = [self label:@"GENO’S PERFECT WORLD" size:34 weight:UIFontWeightBlack color:UIColor.whiteColor];
    title.textAlignment = NSTextAlignmentCenter;
    [hero addSubview:title];
    title.translatesAutoresizingMaskIntoConstraints = NO;

    CABasicAnimation *titleGlitch = [CABasicAnimation animationWithKeyPath:@"transform.translation.x"];
    titleGlitch.fromValue = @-2.5;
    titleGlitch.toValue = @2.5;
    titleGlitch.duration = 0.075;
    titleGlitch.autoreverses = YES;
    titleGlitch.repeatCount = HUGE_VALF;
    titleGlitch.timeOffset = 0.9;
    [title.layer addAnimation:titleGlitch forKey:@"sgr.corrupt.titleGlitch"];
    CAKeyframeAnimation *titleFlicker = [CAKeyframeAnimation animationWithKeyPath:@"opacity"];
    titleFlicker.values = @[@1.0, @0.76, @1.0, @0.92, @1.0];
    titleFlicker.keyTimes = @[@0.0, @0.08, @0.13, @0.18, @1.0];
    titleFlicker.duration = 3.2;
    titleFlicker.repeatCount = HUGE_VALF;
    [title.layer addAnimation:titleFlicker forKey:@"sgr.corrupt.titleFlicker"];

    UILabel *subtitle = [self label:@"THE ZERO POINT BELONGS TO GENO" size:10 weight:UIFontWeightSemibold color:[UIColor colorWithWhite:1 alpha:0.62]];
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
        [self.soundButton.topAnchor constraintEqualToAnchor:self.view.safeAreaLayoutGuide.topAnchor constant:9],
        [self.soundButton.leadingAnchor constraintEqualToAnchor:self.view.leadingAnchor constant:18],
        [self.soundButton.widthAnchor constraintEqualToConstant:94],
        [self.soundButton.heightAnchor constraintEqualToConstant:36],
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
            self.eventTokenView.image = image;
        });
    }] resume];

    self.countdownTimer = [NSTimer timerWithTimeInterval:1.0 target:self selector:@selector(updateCountdown) userInfo:nil repeats:YES];
    [[NSRunLoop mainRunLoop] addTimer:self.countdownTimer forMode:NSRunLoopCommonModes];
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


- (void)installCorruptionFXInView:(UIView *)host intensity:(CGFloat)intensity {
    if (!host || CGRectIsEmpty(host.bounds)) return;
    if (host == self.view) self.hasInstalledPageCorruptionFX = YES;

    // Perspective shards: each fragment rotates in 3D space and drifts across the screen.
    NSUInteger shardCount = (NSUInteger)(17.0 * intensity);
    for (NSUInteger i = 0; i < shardCount; i++) {
        CGFloat x = fmod((CGFloat)(i * 83 + 29), MAX(1.0, CGRectGetWidth(host.bounds)));
        CGFloat y = fmod((CGFloat)(i * 137 + 61), MAX(1.0, CGRectGetHeight(host.bounds)));
        CGFloat width = 8.0 + (CGFloat)(i % 5) * 5.0;
        CGFloat height = 18.0 + (CGFloat)(i % 7) * 7.0;
        UIBezierPath *shape = [UIBezierPath bezierPath];
        [shape moveToPoint:CGPointMake(width * 0.50, 0)];
        [shape addLineToPoint:CGPointMake(width, height * 0.36)];
        [shape addLineToPoint:CGPointMake(width * 0.34, height)];
        [shape addLineToPoint:CGPointMake(0, height * 0.62)];
        [shape closePath];

        CAShapeLayer *shard = [CAShapeLayer layer];
        shard.path = shape.CGPath;
        shard.bounds = CGRectMake(0, 0, width, height);
        shard.position = CGPointMake(x, y);
        shard.fillColor = (i % 3 == 0
            ? [UIColor colorWithRed:0.16 green:0.82 blue:1 alpha:0.24].CGColor
            : (i % 3 == 1
                ? [UIColor colorWithRed:0.72 green:0.24 blue:1 alpha:0.20].CGColor
                : [UIColor colorWithRed:1 green:0.16 blue:0.35 alpha:0.16].CGColor));
        shard.strokeColor = [UIColor colorWithWhite:1 alpha:0.30].CGColor;
        shard.lineWidth = 0.55;
        shard.opacity = 0.0;
        [host.layer addSublayer:shard];

        CATransform3D a = CATransform3DIdentity;
        a.m34 = -1.0 / 420.0;
        a = CATransform3DRotate(a, -0.7, 1, 0, 0);
        a = CATransform3DRotate(a, 0.45, 0, 1, 0);
        CATransform3D b = CATransform3DIdentity;
        b.m34 = -1.0 / 420.0;
        b = CATransform3DRotate(b, 2.6, 1, 0, 0);
        b = CATransform3DRotate(b, -2.1, 0, 1, 0);
        CATransform3D c = CATransform3DIdentity;
        c.m34 = -1.0 / 420.0;
        c = CATransform3DRotate(c, 5.0, 1, 0, 0);
        c = CATransform3DRotate(c, 3.7, 0, 1, 0);
        CAKeyframeAnimation *rotation = [CAKeyframeAnimation animationWithKeyPath:@"transform"];
        rotation.values = @[[NSValue valueWithCATransform3D:a],
                            [NSValue valueWithCATransform3D:b],
                            [NSValue valueWithCATransform3D:c],
                            [NSValue valueWithCATransform3D:a]];
        rotation.duration = 5.5 + (i % 6) * 0.8;
        rotation.repeatCount = HUGE_VALF;
        rotation.calculationMode = kCAAnimationCubic;
        rotation.timeOffset = (CFTimeInterval)i * 0.31;
        [shard addAnimation:rotation forKey:@"sgr.corrupt.shard3D"];

        CABasicAnimation *drift = [CABasicAnimation animationWithKeyPath:@"position.y"];
        drift.fromValue = @(y + 45.0);
        drift.toValue = @(y - 65.0);
        drift.duration = 6.0 + (i % 5);
        drift.repeatCount = HUGE_VALF;
        drift.timingFunction = [CAMediaTimingFunction functionWithName:kCAMediaTimingFunctionLinear];
        [shard addAnimation:drift forKey:@"sgr.corrupt.shardDrift"];

        CAKeyframeAnimation *flicker = [CAKeyframeAnimation animationWithKeyPath:@"opacity"];
        flicker.values = @[@0.0, @(0.32 * intensity), @0.08, @(0.48 * intensity), @0.0];
        flicker.duration = 2.2 + (i % 4) * 0.45;
        flicker.repeatCount = HUGE_VALF;
        flicker.timeOffset = (CFTimeInterval)i * 0.17;
        [shard addAnimation:flicker forKey:@"sgr.corrupt.shardFlicker"];
    }

    // Horizontal data-tear bands snap across the interface at irregular intervals.
    for (NSUInteger i = 0; i < 5; i++) {
        CALayer *tear = [CALayer layer];
        CGFloat width = CGRectGetWidth(host.bounds) * (0.22 + 0.09 * (i % 4));
        CGFloat height = 1.0 + (i % 3);
        tear.bounds = CGRectMake(0, 0, width, height);
        tear.position = CGPointMake(-width, 90 + i * 117);
        tear.backgroundColor = (i % 2 == 0
            ? [UIColor colorWithRed:0.10 green:0.86 blue:1 alpha:0.68].CGColor
            : [UIColor colorWithRed:1 green:0.12 blue:0.42 alpha:0.62].CGColor);
        [host.layer addSublayer:tear];
        CAKeyframeAnimation *tearMove = [CAKeyframeAnimation animationWithKeyPath:@"position.x"];
        tearMove.values = @[@(-width), @(CGRectGetWidth(host.bounds) * 0.40), @(-width * 0.2), @(CGRectGetWidth(host.bounds) + width)];
        tearMove.keyTimes = @[@0.0, @0.12, @0.18, @0.30];
        tearMove.duration = 4.0 + i * 0.83;
        tearMove.repeatCount = HUGE_VALF;
        tearMove.timeOffset = i * 0.61;
        [tear addAnimation:tearMove forKey:@"sgr.corrupt.dataTear"];
        CABasicAnimation *tearOpacity = [CABasicAnimation animationWithKeyPath:@"opacity"];
        tearOpacity.fromValue = @0.0;
        tearOpacity.toValue = @0.75;
        tearOpacity.duration = 0.10;
        tearOpacity.autoreverses = YES;
        tearOpacity.repeatCount = HUGE_VALF;
        [tear addAnimation:tearOpacity forKey:@"sgr.corrupt.tearFlash"];
    }

    // A faint perspective grid gives the page a fractured simulation-chamber floor.
    CAShapeLayer *grid = [CAShapeLayer layer];
    UIBezierPath *gridPath = [UIBezierPath bezierPath];
    CGFloat width = CGRectGetWidth(host.bounds);
    CGFloat height = CGRectGetHeight(host.bounds);
    for (NSUInteger i = 0; i < 13; i++) {
        CGFloat x = width * ((CGFloat)i / 12.0);
        [gridPath moveToPoint:CGPointMake(width * 0.5, height * 0.48)];
        [gridPath addLineToPoint:CGPointMake(x, height)];
    }
    for (NSUInteger i = 0; i < 8; i++) {
        CGFloat y = height * (0.57 + 0.43 * ((CGFloat)i / 7.0));
        [gridPath moveToPoint:CGPointMake(0, y)];
        [gridPath addLineToPoint:CGPointMake(width, y)];
    }
    grid.path = gridPath.CGPath;
    grid.fillColor = UIColor.clearColor.CGColor;
    grid.strokeColor = [UIColor colorWithRed:0.22 green:0.72 blue:1 alpha:0.12].CGColor;
    grid.lineWidth = 0.65;
    [host.layer addSublayer:grid];

    CABasicAnimation *gridPulse = [CABasicAnimation animationWithKeyPath:@"opacity"];
    gridPulse.fromValue = @0.18;
    gridPulse.toValue = @0.78;
    gridPulse.duration = 3.6;
    gridPulse.autoreverses = YES;
    gridPulse.repeatCount = HUGE_VALF;
    [grid addAnimation:gridPulse forKey:@"sgr.corrupt.gridPulse"];
}

- (void)viewDidLayoutSubviews {
    [super viewDidLayoutSubviews];
    self.backdrop.frame = self.view.bounds;
    if (!self.hasInstalledPageCorruptionFX) {
        [self installCorruptionFXInView:self.view intensity:1.0];
    }
}

- (void)viewDidAppear:(BOOL)animated {
    [super viewDidAppear:animated];
    [self startFortniteAudioWithIntro:YES];
    [self updateCountdown];
}

- (void)fortniteAppDidEnterBackground {
    [self stopFortniteAudio];
}

- (void)fortniteAppWillEnterForeground {
    if (self.isViewLoaded && self.view.window) {
        [self startFortniteAudioWithIntro:NO];
        [self updateCountdown];
    }
}

- (void)startFortniteAudioWithIntro:(BOOL)playIntro {
    if (!self.soundEnabled) return;
    NSError *sessionError = nil;
    AVAudioSession *audioSession = [AVAudioSession sharedInstance];
    if (!self.hasSavedAudioSession) {
        self.previousAudioCategory = audioSession.category;
        self.previousAudioMode = audioSession.mode;
        self.previousAudioOptions = audioSession.categoryOptions;
        self.hasSavedAudioSession = YES;
    }
    BOOL categorySet = [audioSession setCategory:AVAudioSessionCategoryPlayback
                                     withOptions:AVAudioSessionCategoryOptionMixWithOthers
                                           error:&sessionError];
    if (!categorySet) NSLog(@"[Taurus FortniteReminder] Audio category failed: %@", sessionError);
    NSError *activationError = nil;
    if (![audioSession setActive:YES error:&activationError]) {
        NSLog(@"[Taurus FortniteReminder] Audio session activation failed: %@", activationError);
        AudioServicesPlaySystemSound(1057);
    } else {
        AVAudioSessionRouteDescription *route = audioSession.currentRoute;
        NSLog(@"[Taurus FortniteReminder] Audio active; output route: %@", route.outputs);
    }
    if (!self.ambiencePlayer || !self.ambiencePlayer.isPlaying) {
        NSError *ambienceError = nil;
        self.ambiencePlayer = [[AVAudioPlayer alloc] initWithData:sgr_fortniteAudioData(0) error:&ambienceError];
        if (!self.ambiencePlayer) {
            NSLog(@"[Taurus FortniteReminder] Ambience player creation failed: %@", ambienceError);
        } else {
            self.ambiencePlayer.numberOfLoops = -1;
            self.ambiencePlayer.volume = 0.78;
            [self.ambiencePlayer prepareToPlay];
            if (![self.ambiencePlayer play]) {
                NSLog(@"[Taurus FortniteReminder] Ambience playback failed; player prepared=%d", self.ambiencePlayer.isPlaying);
            } else {
                NSLog(@"[Taurus FortniteReminder] Ambience started");
            }
        }
    }
    if (playIntro) [self playFortniteEffect:1 volume:0.72];
}

- (void)playFortniteEffect:(NSUInteger)kind volume:(float)volume {
    if (!self.soundEnabled) return;
    NSError *playerError = nil;
    AVAudioPlayer *player = [[AVAudioPlayer alloc] initWithData:sgr_fortniteAudioData(kind) error:&playerError];
    if (!player) {
        NSLog(@"[Taurus FortniteReminder] Effect player creation failed: %@; using system cue", playerError);
        AudioServicesPlaySystemSound(1057);
        return;
    }
    self.effectPlayer = player;
    player.volume = MIN(1.0f, MAX(volume, 0.85f));
    [player prepareToPlay];
    if (![player play]) {
        NSLog(@"[Taurus FortniteReminder] Effect playback failed (kind %lu); using system cue", (unsigned long)kind);
        AudioServicesPlaySystemSound(1057);
    } else {
        NSLog(@"[Taurus FortniteReminder] Effect started (kind %lu)", (unsigned long)kind);
    }
}

- (void)toggleSound {
    self.soundEnabled = !self.soundEnabled;
    [self.soundButton setTitle:(self.soundEnabled ? @"♫ SOUND ON" : @"♫ SOUND OFF") forState:UIControlStateNormal];
    if (self.soundEnabled) {
        [self startFortniteAudioWithIntro:YES];
    } else {
        [self stopFortniteAudio];
    }
}

- (void)stopFortniteAudio {
    [self.ambiencePlayer stop];
    [self.effectPlayer stop];
    self.ambiencePlayer = nil;
    self.effectPlayer = nil;
    if (self.hasSavedAudioSession) {
        NSError *restoreError = nil;
        AVAudioSession *audioSession = [AVAudioSession sharedInstance];
        BOOL restored = [audioSession setCategory:self.previousAudioCategory
                                             mode:self.previousAudioMode
                                          options:self.previousAudioOptions
                                            error:&restoreError];
        if (!restored) {
            NSLog(@"[Taurus FortniteReminder] Audio session restore failed: %@", restoreError);
        } else {
            NSLog(@"[Taurus FortniteReminder] Previous audio session restored");
        }
        self.hasSavedAudioSession = NO;
    }
}

- (void)beginFortniteLiveEvent {
    if (self.eventHasStarted) return;
    self.eventHasStarted = YES;
    self.eventElapsed = 0;
    [self.countdownTimer invalidate];
    self.countdownTimer = nil;
    self.countdownLabel.text = @"00:00:00";
    self.countdownCaption.text = @"THE EVENT IS LIVE";
    self.eventValue.text = @"LIVE NOW";
    [self playFortniteEffect:4 volume:1.0];

    UIView *overlay = [[UIView alloc] initWithFrame:self.view.bounds];
    overlay.translatesAutoresizingMaskIntoConstraints = NO;
    overlay.backgroundColor = [UIColor colorWithRed:0.008 green:0.012 blue:0.035 alpha:1];
    overlay.alpha = 0.0;
    overlay.clipsToBounds = YES;
    [self.view addSubview:overlay];
    self.eventOverlay = overlay;
    [NSLayoutConstraint activateConstraints:@[
        [overlay.topAnchor constraintEqualToAnchor:self.view.topAnchor],
        [overlay.leadingAnchor constraintEqualToAnchor:self.view.leadingAnchor],
        [overlay.trailingAnchor constraintEqualToAnchor:self.view.trailingAnchor],
        [overlay.bottomAnchor constraintEqualToAnchor:self.view.bottomAnchor]
    ]];

    CAGradientLayer *eventBackdrop = [CAGradientLayer layer];
    eventBackdrop.frame = self.view.bounds;
    eventBackdrop.colors = @[
        (__bridge id)[UIColor colorWithRed:0.015 green:0.025 blue:0.075 alpha:1].CGColor,
        (__bridge id)[UIColor colorWithRed:0.055 green:0.025 blue:0.10 alpha:1].CGColor,
        (__bridge id)[UIColor colorWithRed:0.12 green:0.065 blue:0.018 alpha:1].CGColor
    ];
    eventBackdrop.startPoint = CGPointMake(0.5, 0);
    eventBackdrop.endPoint = CGPointMake(0.5, 1);
    [overlay.layer addSublayer:eventBackdrop];
    [self installCorruptionFXInView:overlay intensity:1.35];


    UIView *horizon = [UIView new];
    horizon.translatesAutoresizingMaskIntoConstraints = NO;
    horizon.backgroundColor = [UIColor colorWithRed:1 green:0.67 blue:0.19 alpha:0.10];
    horizon.layer.cornerRadius = 140;
    horizon.layer.shadowColor = [UIColor colorWithRed:1 green:0.58 blue:0.12 alpha:1].CGColor;
    horizon.layer.shadowRadius = 70;
    horizon.layer.shadowOpacity = 1;
    [overlay addSubview:horizon];

    UIView *ring = [UIView new];
    ring.translatesAutoresizingMaskIntoConstraints = NO;
    ring.layer.cornerRadius = 112;
    ring.layer.borderWidth = 1.5;
    ring.layer.borderColor = [UIColor colorWithRed:1 green:0.78 blue:0.34 alpha:0.75].CGColor;
    ring.alpha = 0.0;
    [overlay addSubview:ring];

    UIView *innerRing = [UIView new];
    innerRing.translatesAutoresizingMaskIntoConstraints = NO;
    innerRing.layer.cornerRadius = 82;
    innerRing.layer.borderWidth = 1;
    innerRing.layer.borderColor = [UIColor colorWithRed:0.45 green:0.75 blue:1 alpha:0.65].CGColor;
    innerRing.alpha = 0.0;
    [overlay addSubview:innerRing];

    CATransform3D ringPerspective = CATransform3DIdentity;
    ringPerspective.m34 = -1.0 / 500.0;
    ringPerspective = CATransform3DRotate(ringPerspective, 0.92, 1, 0, 0);
    ring.layer.transform = ringPerspective;
    innerRing.layer.transform = CATransform3DRotate(ringPerspective, -0.55, 0, 1, 0);
    CABasicAnimation *outerRotation = [CABasicAnimation animationWithKeyPath:@"transform.rotation.z"];
    outerRotation.fromValue = @0;
    outerRotation.toValue = @(M_PI * 2.0);
    outerRotation.duration = 18.0;
    outerRotation.repeatCount = HUGE_VALF;
    [ring.layer addAnimation:outerRotation forKey:@"sgr.corrupt.portalSpin"];
    CABasicAnimation *innerRotation = [CABasicAnimation animationWithKeyPath:@"transform.rotation.z"];
    innerRotation.fromValue = @0;
    innerRotation.toValue = @(-M_PI * 2.0);
    innerRotation.duration = 11.0;
    innerRotation.repeatCount = HUGE_VALF;
    [innerRing.layer addAnimation:innerRotation forKey:@"sgr.corrupt.portalCounterSpin"];

    self.eventCoreView = horizon;
    self.eventTokenView = [[UIImageView alloc] initWithImage:self.tokenImageView.image];
    self.eventTokenView.translatesAutoresizingMaskIntoConstraints = NO;
    self.eventTokenView.contentMode = UIViewContentModeScaleAspectFit;
    self.eventTokenView.image = nil;
    self.eventTokenView.alpha = 0.0;
    self.eventTokenView.transform = CGAffineTransformMakeScale(0.35, 0.35);
    [overlay addSubview:self.eventTokenView];

    CATransform3D tokenPerspective = CATransform3DIdentity;
    tokenPerspective.m34 = -1.0 / 380.0;
    self.eventTokenView.layer.transform = tokenPerspective;
    CABasicAnimation *liveTokenSpin = [CABasicAnimation animationWithKeyPath:@"transform.rotation.y"];
    liveTokenSpin.fromValue = @0;
    liveTokenSpin.toValue = @(M_PI * 2.0);
    liveTokenSpin.duration = 4.5;
    liveTokenSpin.repeatCount = HUGE_VALF;
    [self.eventTokenView.layer addAnimation:liveTokenSpin forKey:@"sgr.corrupt.liveToken3D"];

    UILabel *phase = [self label:@"INCOMING TRANSMISSION // THE SEVEN" size:10 weight:UIFontWeightBlack color:[UIColor colorWithRed:1 green:0.78 blue:0.35 alpha:1]];
    phase.textAlignment = NSTextAlignmentCenter;
    phase.translatesAutoresizingMaskIntoConstraints = NO;
    [overlay addSubview:phase];
    self.eventPhaseLabel = phase;

    UILabel *headline = [self label:@"THE VISITOR\nWAS NEVER THE VISITOR" size:35 weight:UIFontWeightBlack color:UIColor.whiteColor];
    headline.textAlignment = NSTextAlignmentCenter;
    headline.numberOfLines = 2;
    headline.translatesAutoresizingMaskIntoConstraints = NO;
    [overlay addSubview:headline];
    self.eventHeadlineLabel = headline;

    UILabel *detail = [self label:@"Geno has been hiding in plain sight. The founder of the Imagined Order is back." size:13 weight:UIFontWeightMedium color:[UIColor colorWithWhite:1 alpha:0.72]];
    detail.textAlignment = NSTextAlignmentCenter;
    detail.numberOfLines = 0;
    detail.translatesAutoresizingMaskIntoConstraints = NO;
    [overlay addSubview:detail];
    self.eventDetailLabel = detail;

    [NSLayoutConstraint activateConstraints:@[
        [horizon.centerXAnchor constraintEqualToAnchor:overlay.centerXAnchor],
        [horizon.centerYAnchor constraintEqualToAnchor:overlay.centerYAnchor constant:-12],
        [horizon.widthAnchor constraintEqualToConstant:280],
        [horizon.heightAnchor constraintEqualToConstant:280],
        [ring.centerXAnchor constraintEqualToAnchor:overlay.centerXAnchor],
        [ring.centerYAnchor constraintEqualToAnchor:overlay.centerYAnchor constant:-12],
        [ring.widthAnchor constraintEqualToConstant:224],
        [ring.heightAnchor constraintEqualToConstant:224],
        [innerRing.centerXAnchor constraintEqualToAnchor:overlay.centerXAnchor],
        [innerRing.centerYAnchor constraintEqualToAnchor:overlay.centerYAnchor constant:-12],
        [innerRing.widthAnchor constraintEqualToConstant:164],
        [innerRing.heightAnchor constraintEqualToConstant:164],
        [self.eventTokenView.centerXAnchor constraintEqualToAnchor:overlay.centerXAnchor],
        [self.eventTokenView.centerYAnchor constraintEqualToAnchor:overlay.centerYAnchor constant:-12],
        [self.eventTokenView.widthAnchor constraintEqualToConstant:154],
        [self.eventTokenView.heightAnchor constraintEqualToConstant:154],
        [phase.leadingAnchor constraintEqualToAnchor:overlay.leadingAnchor constant:20],
        [phase.trailingAnchor constraintEqualToAnchor:overlay.trailingAnchor constant:-20],
        [phase.bottomAnchor constraintEqualToAnchor:self.eventTokenView.topAnchor constant:-35],
        [headline.topAnchor constraintEqualToAnchor:self.eventTokenView.bottomAnchor constant:35],
        [headline.leadingAnchor constraintEqualToAnchor:overlay.leadingAnchor constant:18],
        [headline.trailingAnchor constraintEqualToAnchor:overlay.trailingAnchor constant:-18],
        [detail.topAnchor constraintEqualToAnchor:headline.bottomAnchor constant:12],
        [detail.leadingAnchor constraintEqualToAnchor:overlay.leadingAnchor constant:32],
        [detail.trailingAnchor constraintEqualToAnchor:overlay.trailingAnchor constant:-32]
    ]];

    [UIView animateWithDuration:1.0 delay:0 options:UIViewAnimationOptionCurveEaseOut animations:^{
        overlay.alpha = 1.0;
        phase.alpha = 1.0;
        horizon.alpha = 1.0;
        ring.alpha = 1.0;
        innerRing.alpha = 0.8;
    } completion:nil];
    [UIView animateWithDuration:1.8 delay:0.2 usingSpringWithDamping:0.58 initialSpringVelocity:0.35 options:UIViewAnimationOptionCurveEaseOut animations:^{
        self.eventTokenView.alpha = 1.0;
        self.eventTokenView.transform = CGAffineTransformIdentity;
    } completion:nil];

    CABasicAnimation *ringPulse = [CABasicAnimation animationWithKeyPath:@"transform.scale"];
    ringPulse.fromValue = @0.82;
    ringPulse.toValue = @1.22;
    ringPulse.duration = 3.0;
    ringPulse.autoreverses = YES;
    ringPulse.repeatCount = HUGE_VALF;
    [ring.layer addAnimation:ringPulse forKey:@"sgr.event.ringPulse"];
    CABasicAnimation *corePulse = [CABasicAnimation animationWithKeyPath:@"opacity"];
    corePulse.fromValue = @0.42;
    corePulse.toValue = @1.0;
    corePulse.duration = 1.25;
    corePulse.autoreverses = YES;
    corePulse.repeatCount = HUGE_VALF;
    [horizon.layer addAnimation:corePulse forKey:@"sgr.event.corePulse"];

    self.eventStageTimer = [NSTimer scheduledTimerWithTimeInterval:1.0 target:self selector:@selector(advanceFortniteLiveEvent) userInfo:nil repeats:YES];
    [[NSRunLoop mainRunLoop] addTimer:self.eventStageTimer forMode:NSRunLoopCommonModes];
}

- (void)advanceFortniteLiveEvent {
    self.eventElapsed += 1;
    NSInteger t = self.eventElapsed;
    if (t == 5) {
        self.eventPhaseLabel.text = @"THE SEVEN UNCOVER THE TRUTH";
        self.eventHeadlineLabel.text = @"GENO WAS\nTHE VISITOR";
        self.eventDetailLabel.text = @"The man who stood beside the Seven was the founder of the Imagined Order.";
        [self playFortniteEffect:1 volume:0.95];
        [UIView animateWithDuration:1.0 animations:^{
            self.eventCoreView.transform = CGAffineTransformMakeScale(1.18, 1.18);
            self.eventCoreView.alpha = 0.72;
        }];
    } else if (t == 11) {
        self.eventPhaseLabel.text = @"JONES IS DOWN";
        self.eventHeadlineLabel.text = @"THE WARNING\nCAME TOO LATE";
        self.eventDetailLabel.text = @"Geno shoots Jones. Hope, Order and Slone are left to uncover what he has done.";
        [self playFortniteEffect:4 volume:1.0];
        [UIView animateWithDuration:0.8 animations:^{
            self.eventCoreView.transform = CGAffineTransformMakeScale(0.86, 0.86);
            self.eventCoreView.alpha = 0.48;
        }];
    } else if (t == 17) {
        self.eventPhaseLabel.text = @"THE STABILIZER IS COMPROMISED";
        self.eventHeadlineLabel.text = @"OVERRIDE\nACCEPTED";
        self.eventDetailLabel.text = @"Geno's backdoor takes control. Slone shuts the Stabilizer down, but the Island is thrown back into the Loop.";
        [self playFortniteEffect:1 volume:1.0];
        [UIView animateWithDuration:0.9 animations:^{
            self.eventCoreView.transform = CGAffineTransformMakeScale(1.30, 1.30);
            self.eventCoreView.alpha = 1.0;
        }];
    } else if (t == 23) {
        self.eventPhaseLabel.text = @"GENO'S MACHINE IS ONLINE";
        self.eventHeadlineLabel.text = @"REALITY\nUNDER HIS RULE";
        self.eventDetailLabel.text = @"The Zero Point is caged. Geno's Machine is turning the Island into his idea of perfection.";
        [self playFortniteEffect:4 volume:1.0];
        [UIView animateWithDuration:1.0 animations:^{
            self.eventCoreView.transform = CGAffineTransformMakeScale(1.52, 1.52);
        }];
    } else if (t == 29) {
        self.eventPhaseLabel.text = @"THE LAST CHANCE";
        self.eventHeadlineLabel.text = @"FIND THE\nZERO POINT SLIVER";
        self.eventDetailLabel.text = @"Hope, Jones and Slone need the Sliver. Geno has put a bounty on it — and on Jones.";
        [self playFortniteEffect:1 volume:1.0];
        [UIView animateWithDuration:0.8 animations:^{
            self.eventCoreView.transform = CGAffineTransformMakeScale(0.72, 0.72);
            self.eventCoreView.alpha = 0.85;
        }];
    } else if (t == 35) {
        self.eventPhaseLabel.text = @"GENO'S MESSAGE";
        self.eventHeadlineLabel.text = @"YOU ARE\nOUT OF TIME";
        self.eventDetailLabel.text = @"The treasure hunt was never the real threat. Geno's Machine is still destroying the Island.";
        [self playFortniteEffect:4 volume:1.0];
        UIView *flash = [[UIView alloc] initWithFrame:self.eventOverlay.bounds];
        flash.autoresizingMask = UIViewAutoresizingFlexibleWidth | UIViewAutoresizingFlexibleHeight;
        flash.backgroundColor = UIColor.whiteColor;
        flash.alpha = 0.0;
        [self.eventOverlay addSubview:flash];
        [UIView animateWithDuration:0.12 animations:^{
            flash.alpha = 0.9;
            self.eventCoreView.alpha = 0.0;
        } completion:^(BOOL finished) {
            [UIView animateWithDuration:0.75 animations:^{
                flash.alpha = 0.0;
                self.eventPhaseLabel.alpha = 1.0;
                self.eventHeadlineLabel.alpha = 1.0;
                self.eventDetailLabel.alpha = 1.0;
            } completion:^(BOOL completed) {
                [flash removeFromSuperview];
            }];
        }];
    } else if (t == 42) {
        self.eventPhaseLabel.text = @"CHAPTER FINALE // OUT OF TIME";
        self.eventHeadlineLabel.text = @"TO BE\nCONTINUED";
        self.eventDetailLabel.text = @"Geno's next move has not been revealed. The Zero Point is still in danger.";
        [UIView animateWithDuration:0.8 animations:^{
            self.eventHeadlineLabel.transform = CGAffineTransformMakeScale(1.06, 1.06);
        }];
        UIButton *finish = [UIButton buttonWithType:UIButtonTypeSystem];
        finish.translatesAutoresizingMaskIntoConstraints = NO;
        finish.backgroundColor = [UIColor colorWithRed:1 green:0.77 blue:0.30 alpha:1];
        finish.layer.cornerRadius = 16;
        [finish setTitle:@"CLOSE EVENT" forState:UIControlStateNormal];
        [finish setTitleColor:[UIColor colorWithRed:0.08 green:0.06 blue:0.025 alpha:1] forState:UIControlStateNormal];
        finish.titleLabel.font = [UIFont systemFontOfSize:12 weight:UIFontWeightBlack];
        [finish addTarget:self action:@selector(closePage) forControlEvents:UIControlEventTouchUpInside];
        [self.eventOverlay addSubview:finish];
        [NSLayoutConstraint activateConstraints:@[
            [finish.topAnchor constraintEqualToAnchor:self.eventDetailLabel.bottomAnchor constant:30],
            [finish.centerXAnchor constraintEqualToAnchor:self.eventOverlay.centerXAnchor],
            [finish.widthAnchor constraintEqualToConstant:170],
            [finish.heightAnchor constraintEqualToConstant:50]
        ]];
    } else if (t >= 52) {
        [self.eventStageTimer invalidate];
        self.eventStageTimer = nil;
    }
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
        if (!self.eventSoundPlayed) self.eventSoundPlayed = YES;
        [self beginFortniteLiveEvent];
        return;
    }
    if (remaining <= 60 && remaining != self.lastSoundCountdownSecond) {
        self.lastSoundCountdownSecond = remaining;
        if (remaining <= 10) [self playFortniteEffect:3 volume:0.62];
        else [self playFortniteEffect:2 volume:0.24];
    }
    NSInteger hours = remaining / 3600;
    NSInteger minutes = (remaining % 3600) / 60;
    NSInteger seconds = remaining % 60;
    self.countdownLabel.text = [NSString stringWithFormat:@"%02ld:%02ld:%02ld", (long)hours, (long)minutes, (long)seconds];
}

- (void)closePage {
    [self.countdownTimer invalidate];
    self.countdownTimer = nil;
    [self.eventStageTimer invalidate];
    self.eventStageTimer = nil;
    [self stopFortniteAudio];
    [self dismissViewControllerAnimated:YES completion:nil];
}

- (void)viewWillDisappear:(BOOL)animated {
    [super viewWillDisappear:animated];
    [self.countdownTimer invalidate];
    self.countdownTimer = nil;
    [self.eventStageTimer invalidate];
    self.eventStageTimer = nil;
    [self stopFortniteAudio];
}

- (void)dealloc {
    [NSNotificationCenter.defaultCenter removeObserver:self];
    [self.countdownTimer invalidate];
    [self.eventStageTimer invalidate];
    [self.ambiencePlayer stop];
    [self.effectPlayer stop];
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

    NSCalendar *calendar = [NSCalendar calendarWithIdentifier:NSCalendarIdentifierGregorian];
    calendar.timeZone = [NSTimeZone timeZoneWithName:@"America/New_York"];
    NSDateComponents *fireDate = [NSDateComponents new];
    fireDate.year = 2026;
    fireDate.month = 12;
    fireDate.day = 5;
    fireDate.hour = 13;
    fireDate.minute = 15;
    fireDate.second = 0;
    UNCalendarNotificationTrigger *trigger = [UNCalendarNotificationTrigger triggerWithDateMatchingComponents:fireDate repeats:NO];
    UNNotificationRequest *request = [UNNotificationRequest requestWithIdentifier:kSGRFortniteReminderID content:content trigger:trigger];
    [center addNotificationRequest:request withCompletionHandler:^(NSError * _Nullable error) {
        if (error) NSLog(@"[Taurus FortniteReminder] Scheduling failed: %@", error);
        else NSLog(@"[Taurus FortniteReminder] 1:15 PM ET event reminder scheduled");
    }];
}

static void sgr_scheduleFortniteReminderTest(void) {
    static dispatch_once_t onceToken;
    dispatch_once(&onceToken, ^{
        UNUserNotificationCenter *center = [UNUserNotificationCenter currentNotificationCenter];
        SGRFortniteNotificationDelegate *delegate = [SGRFortniteNotificationDelegate sharedDelegate];
        if (center.delegate != delegate) {
            delegate.previousDelegate = center.delegate;
            center.delegate = delegate;
        }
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
    sgr_scheduleFortniteReminderTest();
}

%end
