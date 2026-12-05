#import <AVFoundation/AVFoundation.h>
#import "Core/SGCore.h"
#import "GameMode.h"

// Game Mode only adjusts Spotify's own audio-session request. It cannot control
// another process or prevent iOS from granting a game exclusive audio focus.
static AVAudioSessionCategoryOptions sgGameModeOptions(AVAudioSessionCategoryOptions options) {
    return SGGameModeEnabled() ? (options | AVAudioSessionCategoryOptionMixWithOthers) : options;
}

%hook AVAudioSession
- (BOOL)setCategory:(AVAudioSessionCategory)category
               mode:(AVAudioSessionMode)mode
            options:(AVAudioSessionCategoryOptions)options
              error:(NSError **)outError {
    return %orig(category, mode, sgGameModeOptions(options), outError);
}

- (BOOL)setCategory:(AVAudioSessionCategory)category
        withOptions:(AVAudioSessionCategoryOptions)options
              error:(NSError **)outError {
    return %orig(category, sgGameModeOptions(options), outError);
}
%end

%ctor {
    %init;
    SGLog(@"game mode: audio mixing hook ready");
}
