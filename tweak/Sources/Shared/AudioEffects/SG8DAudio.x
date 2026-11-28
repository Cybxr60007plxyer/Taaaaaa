#import <UIKit/UIKit.h>
#import <objc/runtime.h>
#import <math.h>
#import "Core/SGCore.h"
#import "Shared/AudioEffects/AudioEffects.h"
#import "Shared/Player/PlayerState.h"

@interface SG8DAudioController : NSObject <SGPlayerStateObserver>
@property (nonatomic, assign) BOOL enabled8D;
@property (nonatomic, assign) BOOL playing;
@property (nonatomic, assign) BOOL effectActive;
@property (nonatomic, assign) BOOL applyingDSP;
@property (nonatomic, assign) double panSpeedHz;
@property (nonatomic, assign) double widthCenter;
@property (nonatomic, assign) double widthSwing;
@property (nonatomic, assign) double lastAppliedWidth;
@property (nonatomic, assign) BOOL savedMasterDSP;
@property (nonatomic, assign) BOOL savedWideSwitch;
@property (nonatomic, assign) double savedWideLevel;
@property (nonatomic, assign) BOOL capturedBaseline;
@property (nonatomic, strong) CADisplayLink *displayLink;
@property (nonatomic, strong) NSTimer *pollTimer;
@property (nonatomic, assign) CFTimeInterval startTime;
+ (instancetype)sharedInstance;
- (void)refreshSwitchState;
- (void)startEffect;
- (void)stopEffect;
@end

@implementation SG8DAudioController

+ (instancetype)sharedInstance {
    static SG8DAudioController *inst = nil;
    static dispatch_once_t onceToken;
    dispatch_once(&onceToken, ^{
        inst = [[self alloc] init];
        inst.enabled8D = NO;
        inst.playing = NO;
        inst.effectActive = NO;
        inst.applyingDSP = NO;
        inst.panSpeedHz = 0.18;
        inst.widthCenter = 65.0;
        inst.widthSwing = 30.0;
        inst.lastAppliedWidth = NAN;
        inst.pollTimer = [NSTimer scheduledTimerWithTimeInterval:0.5
                                                        target:inst
                                                      selector:@selector(refreshSwitchState)
                                                      userInfo:nil
                                                       repeats:YES];
    });
    return inst;
}

- (BOOL)read8DSwitch {
    @try {
        return SGDSPSwitch(SGKeyDSP8D);
    } @catch (__unused NSException *ex) {
        return [[NSUserDefaults standardUserDefaults] boolForKey:SGKeyDSP8D];
    }
}

- (void)refreshSwitchState {
    if (![NSThread isMainThread]) {
        dispatch_async(dispatch_get_main_queue(), ^{
            [self refreshSwitchState];
        });
        return;
    }
    if (self.applyingDSP) return;

    BOOL wantOn = [self read8DSwitch];
    self.enabled8D = wantOn;

    if (self.enabled8D && self.playing) {
        if (!self.effectActive) {
            [self startEffect];
        }
    } else if (self.effectActive || self.displayLink) {
        [self stopEffect];
    }
}

- (void)captureBaselineIfNeeded {
    if (self.capturedBaseline) return;
    self.savedMasterDSP = SGDSPSwitch(SGKeyDSP);
    self.savedWideSwitch = SGDSPSwitch(SGKeyDSPStereoWide);
    double currentWidth = SGDSPNumber(SGKeyDSPStereoWideLevel);
    if (isnan(currentWidth) || isinf(currentWidth) || currentWidth < 0.0 || currentWidth > 100.0) {
        currentWidth = 50.0;
    }
    self.savedWideLevel = currentWidth;
    self.capturedBaseline = YES;
}

- (void)restoreBaselineIfNeeded {
    if (!self.capturedBaseline || self.applyingDSP) return;
    self.applyingDSP = YES;
    @try {
        SGDSPSetSwitch(SGKeyDSPStereoWide, self.savedWideSwitch);
        SGDSPSetNumber(SGKeyDSPStereoWideLevel, self.savedWideLevel);
        SGDSPSetSwitch(SGKeyDSP, self.savedMasterDSP);
    } @finally {
        self.applyingDSP = NO;
        self.capturedBaseline = NO;
        self.lastAppliedWidth = NAN;
    }
}

- (void)startEffect {
    if (![NSThread isMainThread]) {
        dispatch_async(dispatch_get_main_queue(), ^{
            [self startEffect];
        });
        return;
    }
    if (!self.enabled8D || !self.playing || self.applyingDSP) {
        [self stopEffect];
        return;
    }

    [self captureBaselineIfNeeded];
    self.effectActive = YES;
    self.lastAppliedWidth = NAN;

    self.applyingDSP = YES;
    @try {
        SGDSPSetSwitch(SGKeyDSP, YES);
        SGDSPSetSwitch(SGKeyDSPStereoWide, YES);
    } @finally {
        self.applyingDSP = NO;
    }

    if (!self.displayLink) {
        self.startTime = CACurrentMediaTime();
        self.displayLink = [CADisplayLink displayLinkWithTarget:self selector:@selector(tick8D:)];
        self.displayLink.preferredFramesPerSecond = 20;
        [self.displayLink addToRunLoop:[NSRunLoop mainRunLoop] forMode:NSRunLoopCommonModes];
    }
}

- (void)stopEffect {
    if (![NSThread isMainThread]) {
        dispatch_async(dispatch_get_main_queue(), ^{
            [self stopEffect];
        });
        return;
    }
    self.effectActive = NO;
    if (self.displayLink) {
        [self.displayLink invalidate];
        self.displayLink = nil;
    }
    [self restoreBaselineIfNeeded];
}

- (void)tick8D:(CADisplayLink *)link {
    if (!self.effectActive || !self.enabled8D || !self.playing) {
        [self stopEffect];
        return;
    }
    if (self.applyingDSP) return;

    CFTimeInterval elapsed = CACurrentMediaTime() - self.startTime;
    double wave = sin(2.0 * M_PI * self.panSpeedHz * elapsed);
    double targetWidth = self.widthCenter + (wave * self.widthSwing);
    if (targetWidth < 0.0) targetWidth = 0.0;
    if (targetWidth > 100.0) targetWidth = 100.0;

    if (!isnan(self.lastAppliedWidth) && fabs(targetWidth - self.lastAppliedWidth) < 1.5) {
        return;
    }

    self.applyingDSP = YES;
    @try {
        SGDSPSetNumber(SGKeyDSPStereoWideLevel, targetWidth);
        self.lastAppliedWidth = targetWidth;
    } @finally {
        self.applyingDSP = NO;
    }
}

- (void)playerStateDidChange:(SPTPlayerState *)state {
    if (!state) return;
    BOOL nowPlaying = !state.isPaused;
    if (![NSThread isMainThread]) {
        dispatch_async(dispatch_get_main_queue(), ^{
            self.playing = nowPlaying;
            [self refreshSwitchState];
        });
        return;
    }
    self.playing = nowPlaying;
    [self refreshSwitchState];
}

@end

%ctor {
    %init;
    dispatch_async(dispatch_get_main_queue(), ^{
        SG8DAudioController *ctrl = [SG8DAudioController sharedInstance];
        [ctrl refreshSwitchState];
        SGAddPlayerStateObserver(ctrl);
    });
}
