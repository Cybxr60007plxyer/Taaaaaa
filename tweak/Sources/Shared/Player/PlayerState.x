#import <objc/runtime.h>
#import <objc/message.h>
#import "Core/SGCore.h"
#import "PlayerState.h"

NSString *SGURIString(id uri) {
    if ([uri isKindOfClass:NSString.class]) return uri;
    if ([uri isKindOfClass:NSURL.class]) return ((NSURL *)uri).absoluteString;
    return nil;
}

static NSHashTable<id> *sg_stateObservers;
static SPTPlayerState *sg_playerState;
static NSString *sg_stateKey;
static __weak id sg_activePlayer;

// Keep platform as primary, but allow player fallback if platform hasn't updated yet or reports nil.
static BOOL sg_platformReported = NO;

static void capturePlayer(id candidate) {
    if (!candidate || candidate == NSNull.null) return;
    if ([candidate respondsToSelector:@selector(pause:)] ||
        [candidate respondsToSelector:@selector(resume:)] ||
        [candidate respondsToSelector:@selector(skipToNextTrack)] ||
        [candidate respondsToSelector:@selector(skipToNextTrackWithOptions:)] ||
        [candidate respondsToSelector:@selector(skipToPreviousTrackWithOptions:)] ||
        [candidate respondsToSelector:@selector(addPlayerObserver:)]) {
        sg_activePlayer = candidate;
    }
}

id SGLandscapeRegisteredPlayer(void) {
    return sg_activePlayer;
}

void SGAddPlayerStateObserver(id observer) {
    if (!observer) return;
    if (!sg_stateObservers) sg_stateObservers = [NSHashTable weakObjectsHashTable];
    [sg_stateObservers addObject:observer];
}

SPTPlayerState *SGPlayerState(void) {
    return sg_playerState;
}

static NSString *safeTrackUID(id track) {
    if (!track || track == NSNull.null) return @"";
    if (![track respondsToSelector:@selector(UID)]) return @"";
    id (*uidMsg)(id, SEL) = (id (*)(id, SEL))objc_msgSend;
    id raw = uidMsg(track, @selector(UID));
    return [raw isKindOfClass:NSString.class] ? (NSString *)raw : @"";
}

// What an observer is told about; the state object itself is new with every position report.
static NSString *keyOf(SPTPlayerState *state) {
    SPTPlayerOptions *options = [state respondsToSelector:@selector(options)] ? state.options : nil;
    BOOL shuffling = [options respondsToSelector:@selector(shufflingContext)] && options.shufflingContext;
    NSDictionary *metadata = [state.track.metadata isKindOfClass:NSDictionary.class] ? state.track.metadata : nil;
    NSString *canvas = [metadata[@"canvas.url"] isKindOfClass:NSString.class] ? metadata[@"canvas.url"] : @"";
    NSString *kind = [metadata[@"canvas.type"] isKindOfClass:NSString.class] ? metadata[@"canvas.type"] : @"";
    NSString *uid = safeTrackUID(state.track);
    return [NSString stringWithFormat:@"%@|%@|%@|%d%d%d%d|%@|%@",
            SGURIString(state.track.URI),
            uid,
            SGURIString(state.contextURI),
            state.isPaused,
            state.isPlaying,
            [state respondsToSelector:@selector(isLoading)] && state.isLoading,
            shuffling,
            canvas,
            kind];
}

static void publish(SPTPlayerState *state) {
    if (!state) return;
    NSString *key = keyOf(state);
    BOOL changed = ![key isEqualToString:sg_stateKey];
    sg_playerState = state;
    if (!changed) return;
    sg_stateKey = key;
    for (id observer in sg_stateObservers.allObjects) {
        if ([observer respondsToSelector:@selector(playerStateDidChange:)]) {
            [observer playerStateDidChange:state];
        }
    }
}

static void report(id state, BOOL platform) {
    if (![state isKindOfClass:objc_getClass("SPTPlayerState")]) return;
    dispatch_block_t apply = ^{
        SPTPlayerState *typed = (SPTPlayerState *)state;
        BOOL hasTrack = SGURIString(typed.track.URI).length > 0;
        if (platform) {
            if (hasTrack) {
                sg_platformReported = YES;
            }
            publish(typed);
        } else {
            // Allow fallback updates when platform hasn't reported a track yet or reports an empty/nil track.
            if (!sg_platformReported || !hasTrack || !SGURIString(sg_playerState.track.URI).length) {
                publish(typed);
            }
        }
    };
    if (NSThread.isMainThread) apply();
    else dispatch_async(dispatch_get_main_queue(), apply);
}

@interface SGPlayerObserver : NSObject
@end

@implementation SGPlayerObserver

- (void)player:(id)player stateDidChange:(id)state {
    capturePlayer(player);
    report(state, NO);
}

@end

static SGPlayerObserver *sg_ownObserver;

%hook _TtC23NowPlaying_PlatformImpl28StatefulPlayerImplementation

- (void)player:(id)player stateDidChange:(id)state {
    %orig;
    capturePlayer(player);
    if ([player respondsToSelector:@selector(player)]) {
        capturePlayer([player valueForKey:@"player"]);
    }
    report(state, YES);
}

%end

%hook SPTEsperantoPlayer

- (void)addPlayerObserver:(id)observer {
    %orig;
    id player = self;
    capturePlayer(player);
    static dispatch_once_t once;
    dispatch_once(&once, ^{
        dispatch_async(dispatch_get_main_queue(), ^{
            sg_ownObserver = [SGPlayerObserver new];
            [(id)player addPlayerObserver:sg_ownObserver];
            id state = nil;
            if ([player respondsToSelector:@selector(state)]) {
                id (*stateMsg)(id, SEL) = (id (*)(id, SEL))objc_msgSend;
                state = stateMsg(player, @selector(state));
            }
            if (state) report(state, NO);
        });
    });
}

%end

%ctor {
    %init;
    SGRequireClasses(@[@"_TtC23NowPlaying_PlatformImpl28StatefulPlayerImplementation", @"SPTEsperantoPlayer", @"SPTPlayerState"]);
}