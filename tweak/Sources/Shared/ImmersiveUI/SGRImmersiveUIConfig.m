#import "Shared/ImmersiveUI/SGRImmersiveUIConfig.h"

NSNotificationName const SGRImmersiveUIConfigDidChangeNotification = @"SGRImmersiveUIConfigDidChangeNotification";

static NSString *const kEnabledKey          = @"spotifyglass.immersiveui.enabled";
static NSString *const kQueueTintKey        = @"spotifyglass.immersiveui.queueTint";
static NSString *const kLastFMStatusKey     = @"spotifyglass.immersiveui.lastfmStatus";
static NSString *const kArtistPillKey       = @"spotifyglass.immersiveui.artistPill";
static NSString *const kFloatingDockKey     = @"spotifyglass.immersiveui.floatingDock";
static NSString *const kSurfaceRedKey       = @"spotifyglass.immersiveui.surfaceRed";
static NSString *const kSurfaceGreenKey     = @"spotifyglass.immersiveui.surfaceGreen";
static NSString *const kSurfaceBlueKey      = @"spotifyglass.immersiveui.surfaceBlue";

@implementation SGRImmersiveUIConfig

+ (instancetype)sharedConfig {
    static SGRImmersiveUIConfig *config;
    static dispatch_once_t onceToken;
    dispatch_once(&onceToken, ^{
        config = [SGRImmersiveUIConfig new];
    });
    return config;
}

- (instancetype)init {
    if (!(self = [super init])) return nil;
    NSUserDefaults *d = NSUserDefaults.standardUserDefaults;
    _enabled = [d objectForKey:kEnabledKey] ? [d boolForKey:kEnabledKey] : YES;
    _immersiveQueueTint = [d objectForKey:kQueueTintKey] ? [d boolForKey:kQueueTintKey] : YES;
    _showLastFMAndCaptureStatus = [d objectForKey:kLastFMStatusKey] ? [d boolForKey:kLastFMStatusKey] : YES;
    _artistMusicLibraryPill = [d objectForKey:kArtistPillKey] ? [d boolForKey:kArtistPillKey] : YES;
    _floatingGlassDock = [d objectForKey:kFloatingDockKey] ? [d boolForKey:kFloatingDockKey] : YES;

    CGFloat r = [d objectForKey:kSurfaceRedKey] ? [d floatForKey:kSurfaceRedKey] : 0.44;
    CGFloat g = [d objectForKey:kSurfaceGreenKey] ? [d floatForKey:kSurfaceGreenKey] : 0.05;
    CGFloat b = [d objectForKey:kSurfaceBlueKey] ? [d floatForKey:kSurfaceBlueKey] : 0.08;
    _surfaceColor = [UIColor colorWithRed:r green:g blue:b alpha:1.0];
    return self;
}

- (void)postChange {
    [[NSNotificationCenter defaultCenter] postNotificationName:SGRImmersiveUIConfigDidChangeNotification object:self];
}

- (void)setEnabled:(BOOL)enabled {
    _enabled = enabled;
    [NSUserDefaults.standardUserDefaults setBool:enabled forKey:kEnabledKey];
    [self postChange];
}

- (void)setImmersiveQueueTint:(BOOL)immersiveQueueTint {
    _immersiveQueueTint = immersiveQueueTint;
    [NSUserDefaults.standardUserDefaults setBool:immersiveQueueTint forKey:kQueueTintKey];
    [self postChange];
}

- (void)setShowLastFMAndCaptureStatus:(BOOL)showLastFMAndCaptureStatus {
    _showLastFMAndCaptureStatus = showLastFMAndCaptureStatus;
    [NSUserDefaults.standardUserDefaults setBool:showLastFMAndCaptureStatus forKey:kLastFMStatusKey];
    [self postChange];
}

- (void)setArtistMusicLibraryPill:(BOOL)artistMusicLibraryPill {
    _artistMusicLibraryPill = artistMusicLibraryPill;
    [NSUserDefaults.standardUserDefaults setBool:artistMusicLibraryPill forKey:kArtistPillKey];
    [self postChange];
}

- (void)setFloatingGlassDock:(BOOL)floatingGlassDock {
    _floatingGlassDock = floatingGlassDock;
    [NSUserDefaults.standardUserDefaults setBool:floatingGlassDock forKey:kFloatingDockKey];
    [self postChange];
}

- (void)setSurfaceColor:(UIColor *)surfaceColor {
    _surfaceColor = surfaceColor ?: [UIColor colorWithRed:0.44 green:0.05 blue:0.08 alpha:1.0];
    CGFloat r = 0.44, g = 0.05, b = 0.08, a = 1.0;
    [_surfaceColor getRed:&r green:&g blue:&b alpha:&a];
    NSUserDefaults *d = NSUserDefaults.standardUserDefaults;
    [d setFloat:(float)r forKey:kSurfaceRedKey];
    [d setFloat:(float)g forKey:kSurfaceGreenKey];
    [d setFloat:(float)b forKey:kSurfaceBlueKey];
    [self postChange];
}

- (NSString *)statusSummary {
    return self.isEnabled ? @"On" : @"Off";
}

@end
