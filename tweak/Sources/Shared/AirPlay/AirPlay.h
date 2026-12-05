#import <Foundation/Foundation.h>
#import <UIKit/UIKit.h>

#define SGKeyAirPlayFlashlightEnabled @"spotifyglass.airplay.flashlight"
#define SGKeyAirPlayLyricsEnabled @"spotifyglass.airplay.lyrics"
#define SGKeyAirPlayShowVideoSwitch @"spotifyglass.airplay.videoSwitch"
extern NSNotificationName const SGAirPlayRouteDidChangeNotification;
BOOL SGAirPlayOutputActive(void);
UIViewController *SGAirPlaySettingsPage(void);
