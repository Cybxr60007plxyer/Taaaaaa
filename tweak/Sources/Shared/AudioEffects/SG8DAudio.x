#import <UIKit/UIKit.h>
#import <objc/runtime.h>
#import <math.h>
#import "Core/SGCore.h"
#import "Shared/AudioEffects/AudioEffects.h"
#import "Shared/Player/PlayerState.h"

@interface SG8DAudioController : NSObject <SGPlayerStateObserver>
@property (nonatomic, assign) BOOL enabled8D;
@property (nonatomic, assign) BOOL playing;
@property (nonatomic, assign) double panSpeedHz;
@property (nonatomic, assign) double widthCenter;
@property (nonatomic, assign) double widthSwing;
@property (nonatomic, assign) double reverbAmount;
@property (nonatomic, assign) BOOL savedMasterDSP;
@property (nonatomic, assign) BOOL savedWideSwitch;
@property (nonatomic, assign) double savedWideLevel;
@property (nonatomic, assign) BOOL savedReverbSwitch;
@property (nonatomic, assign) double savedReverbAmount;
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
        inst.panSpeedHz = 0.18;
        inst.widthCenter = 65.0;
        inst.widthSwing = 30.0;
        inst.reverbAmount = 20.0;
        [[NSNotificationCenter defaultCenter] addObserver:inst
                                                 selector:@selector(refreshSwitchState)
                                                     name:NSUserDefaultsDidChangeNotification
                                                   object:nil];
        inst.pollTimer = [NSTimer scheduledTimerWithTimeInterval:0.5
                                                        target:inst
                                                      selector:@selector(refreshSwitchState)
                                                      userInfo:nil
                                                       repeats:YES];
    });
    return inst;
}

- (void)refreshSwitchState {
    BOOL wantOn = SGDSPSwitch(SGKeyDSP8D);
    if (wantOn == self.enabled8D) {
        if (wantOn && self.playing && !self.displayLink) {
            [self startEffect];
        }
        return;
    }
    self.enabled8D = wantOn;
    if (self.enabled8D && self.playing) {
        [self startEffect];
    } else {
        [self stopEffect];
    }
}

- (void)captureBaselineIfNeeded {
    if (self.capturedBaseline) return;
    self.savedMasterDSP = SGDSPSwitch(SGKeyDSP);
    self.savedWideSwitch = SGDSPSwitch(SGKeyDSPStereoWide);
    self.savedWideLevel = SGDSPNumber(SGKeyDSPStereoWideLevel);
    self.savedReverbSwitch = SGDSPSwitch(SGKeyDSPReverb);
    self.savedReverbAmount = SGDSPNumber(SGKeyDSPReverbAmount);
    self.capturedBaseline = YES;
}

- (void)restoreBaselineIfNeeded {
    if (!self.capturedBaseline) return;
    SGDSPSetSwitch(SGKeyDSPStereoWide, self.savedWideSwitch);
    SGDSPSetNumber(SGKeyDSPStereoWideLevel, self.savedWideLevel);
    SGDSPSetSwitch(SGKeyDSPReverb, self.savedReverbSwitch);
    SGDSPSetReverbAmount(self.savedReverbAmount);
    SGDSPSetSwitch(SGKeyDSP, self.savedMasterDSP);
    self.capturedBaseline = NO;
}

- (void)startEffect {
    if (!self.enabled8D) {
        [self stopEffect];
        return;
    }
    [self captureBaselineIfNeeded];
    SGDSPSetSwitch(SGKeyDSP, YES);
    SGDSPSetSwitch(SGKeyDSPStereoWide, YES);
    if (self.reverbAmount > 0.0) {
        SGDSPSetSwitch(SGKeyDSPReverb, YES);
        SGDSPSetReverbAmount(self.reverbAmount);
    }
    if (!self.displayLink) {
        self.startTime = CACurrentMediaTime();
        self.displayLink = [CADisplayLink displayLinkWithTarget:self selector:@selector(tick8D:)];
        self.displayLink.preferredFramesPerSecond = 30;
        [self.displayLink addToRunLoop:[NSRunLoop mainRunLoop] forMode:NSRunLoopCommonModes];
    }
}

- (void)stopEffect {
    if (self.displayLink) {
        [self.displayLink invalidate];
        self.displayLink = nil;
    }
    [self restoreBaselineIfNeeded];
}

- (void)tick8D:(CADisplayLink *)link {
    if (!self.enabled8D) {
        [self stopEffect];
        return;
    }
    CFTimeInterval elapsed = CACurrentMediaTime() - self.startTime;
    double wave = sin(2.0 * M_PI * self.panSpeedHz * elapsed);
    double targetWidth = self.widthCenter + (wave * self.widthSwing);
    SGDSPSetNumber(SGKeyDSPStereoWideLevel, targetWidth);
}

- (void)playerStateDidChange:(SPTPlayerState *)state {
    if (!state) return;
    self.playing = !state.isPaused;
    self.enabled8D = SGDSPSwitch(SGKeyDSP8D);
    if (self.enabled8D && self.playing) {
        [self startEffect];
    } else if (!self.playing && self.displayLink) {
        [self.displayLink invalidate];
        self.displayLink = nil;
    }
}

@end

%ctor {
    %init;
    static SG8DAudioController *ctrl;
    ctrl = [SG8DAudioController sharedInstance];
    [ctrl refreshSwitchState];
    SGAddPlayerStateObserver(ctrl);
}
