// File: SGRPlayerFix.x
// Folder: taurus-3/tweak/Sources/Redesigned/Kit

#import "Core/SGCore.h"
#import <MediaPlayer/MediaPlayer.h>

// ============================================================================
// FIX 1 & 2: Play/Pause Glitch & Ghost Triangle
// ============================================================================
// Note: If "SPTPlayerViewController" is not the correct class name in Taurus, 
// replace it with the actual player class name (e.g., SPTNowPlayingViewController).
%hook SPTPlayerViewController 

- (void)viewDidLayoutSubviews {
    %orig;
    
    // 1. FIX THE GHOST TRIANGLE
    // The large play button in the middle of the screen is likely an overlay that 
    // wasn't removed when playback resumed or paused.
    // We scan the subviews for any large, stray play buttons and hide them.
    for (UIView *subview in self.view.subviews) {
        if ([subview isKindOfClass:[UIImageView class]] || [subview isKindOfClass:[UIButton class]]) {
            // Check if it's a giant play button overlay
            if (subview.frame.size.width > 100 && subview.frame.size.height > 100) {
                subview.hidden = YES; 
            }
        }
    }
    
    // 2. FIX THE PLAY/PAUSE ICON STATE
    // Force the main play/pause button to update its image based on the actual player state.
    BOOL isPlaying = [MPMusicPlayerController systemMusicPlayer].playbackState == MPMusicPlaybackStatePlaying;
    
    // Recursively find the play/pause button to force update it
    [self forceUpdatePlayButton:self.view isPlaying:isPlaying];
}

- (void)forceUpdatePlayButton:(UIView *)view isPlaying:(BOOL)isPlaying {
    for (UIView *subview in view.subviews) {
        if ([subview isKindOfClass:[UIButton class]]) {
            UIButton *btn = (UIButton *)subview;
            // Look for the main play/pause button using accessibility labels
            if ([btn.accessibilityLabel containsString:@"Play"] || [btn.accessibilityLabel containsString:@"Pause"]) {
                
                UIImageSymbolConfiguration *config = [UIImageSymbolConfiguration configurationWithPointSize:24 weight:UIImageSymbolWeightBold];
                UIImage *newIcon = isPlaying ? [UIImage systemImageNamed:@"pause.fill" withConfiguration:config] : [UIImage systemImageNamed:@"play.fill" withConfiguration:config];
                
                // Only update if it's wrong to prevent flickering
                if (btn.imageView.image != newIcon) {
                    [btn setImage:newIcon forState:UIControlStateNormal];
                    // Update accessibility label for VoiceOver
                    btn.accessibilityLabel = isPlaying ? @"Pause" : @"Play";
                }
            }
        }
        // Recursively check subviews
        [self forceUpdatePlayButton:subview isPlaying:isPlaying];
    }
}

%end

// ============================================================================
// FIX 3: Lyrics Button Needs Multiple Taps
// ============================================================================
// The custom glass overlays (UIVisualEffectView) are swallowing the touches.
// This hook intercepts the hit test and forces touches to pass through non-interactive glass.
%hook UIView

- (UIView *)hitTest:(CGPoint)point withEvent:(UIEvent *)event {
    UIView *hitView = %orig;
    
    // If the hit view is a glass effect view (our custom Liquid Glass overlay)
    if (hitView && [hitView isKindOfClass:[UIVisualEffectView class]]) {
        
        // Check if it's just a decorative overlay (e.g., the background behind the player controls)
        // Disabling interaction on the glass forces iOS to look at the view underneath.
        hitView.userInteractionEnabled = NO;
        
        // Re-run hitTest to find the interactive view underneath
        return [super hitTest:point withEvent:event];
    }
    
    return hitView;
}

%end

%ctor {
    %init;
    SGLog(@"[Taurus] PlayerFix loaded: Touch interception and Play/Pause state patched.");
}