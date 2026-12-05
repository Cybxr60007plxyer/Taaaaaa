
#import <UIKit/UIKit.h>
#import "Core/SGCore.h"
#import "Shared/LocalFiles/LocalFiles.h"
#import "Shared/Player/PlayerState.h"

#pragma mark - Current native player information unit

static __weak UIViewController *sg_nativeTrackInfoUnit;

#pragma mark - Find Spotify's actual labels

static UILabel *SGNativeFindLabel(UIView *view, NSString *identifier) {
    if (!view || !identifier.length) return nil;

    if ([view isKindOfClass:UILabel.class] &&
        [view.accessibilityIdentifier isEqualToString:identifier]) {
        return (UILabel *)view;
    }

    for (UIView *child in view.subviews) {
        UILabel *found = SGNativeFindLabel(child, identifier);
        if (found) return found;
    }

    return nil;
}

#pragma mark - Read the saved catalog-track edits

static NSDictionary *SGNativeCurrentTrackEdit(SPTPlayerTrack **outTrack) {
    SPTPlayerState *state = SGPlayerState();
    SPTPlayerTrack *track = state.track;

    if (outTrack) *outTrack = track;
    if (!track) return nil;

    NSString *uri = SGURIString(track.URI);
    if (!uri.length) return nil;

    NSDictionary *metadata =
        [track.metadata isKindOfClass:NSDictionary.class]
            ? track.metadata : nil;

    NSString *albumURI =
        [metadata[@"album_uri"] isKindOfClass:NSString.class]
            ? metadata[@"album_uri"] : nil;

    return SGTrackEditFor(uri, albumURI);
}

#pragma mark - Refresh the visible Spotify labels

static void SGNativeRefreshTrackLabels(void) {
    UIViewController *unit = sg_nativeTrackInfoUnit;
    UIView *host = unit.viewIfLoaded;

    if (!host) return;

    SPTPlayerTrack *track = nil;
    NSDictionary *edit = SGNativeCurrentTrackEdit(&track);

    if (!track || !edit) return;

    NSString *titleText =
        [edit[@"title"] isKindOfClass:NSString.class]
            ? edit[@"title"] : nil;

    NSString *artistText =
        [edit[@"artist"] isKindOfClass:NSString.class]
            ? edit[@"artist"] : nil;

    UILabel *title = SGNativeFindLabel(
        host, @"now-playing-title-label"
    );

    UILabel *artist = SGNativeFindLabel(
        host, @"now-playing-subtitle-label"
    );

    if (titleText.length && title &&
        ![title.text isEqualToString:titleText]) {
        title.text = titleText;
        [title setNeedsLayout];
    }

    if (artistText.length && artist &&
        ![artist.text isEqualToString:artistText]) {
        artist.text = artistText;
        [artist setNeedsLayout];
    }

    [host setNeedsLayout];
}

static void SGNativeScheduleTrackRefresh(void) {
    dispatch_async(dispatch_get_main_queue(), ^{
        SGNativeRefreshTrackLabels();
    });

    dispatch_after(
        dispatch_time(DISPATCH_TIME_NOW, (int64_t)(0.25 * NSEC_PER_SEC)),
        dispatch_get_main_queue(), ^{
            SGNativeRefreshTrackLabels();
        }
    );

    dispatch_after(
        dispatch_time(DISPATCH_TIME_NOW, (int64_t)(0.75 * NSEC_PER_SEC)),
        dispatch_get_main_queue(), ^{
            SGNativeRefreshTrackLabels();
        }
    );
}

#pragma mark - Keep Spotify from replacing edited labels

%hook UILabel

- (void)setText:(NSString *)text {
    NSString *identifier = self.accessibilityIdentifier;

    if ([identifier isEqualToString:@"now-playing-title-label"] ||
        [identifier isEqualToString:@"now-playing-subtitle-label"]) {

        NSDictionary *edit = SGNativeCurrentTrackEdit(NULL);

        NSString *custom =
            [identifier isEqualToString:@"now-playing-title-label"]
                ? edit[@"title"] : edit[@"artist"];

        if ([custom isKindOfClass:NSString.class] && custom.length) {
            text = custom;
        }
    }

    %orig(text);
}

%end

#pragma mark - Native Spotify player information controller

%hook _TtC20NowPlaying_ModesImpl23InformationElementsUnit

- (void)viewDidLayoutSubviews {
    %orig;

    sg_nativeTrackInfoUnit = (UIViewController *)self;

    SGNativeRefreshTrackLabels();
}

%end

#pragma mark - Edit Info save notification

static void SGNativeTrackEditsChanged(NSNotification *note) {
    SPTPlayerState *state = SGPlayerState();
    SPTPlayerTrack *track = state.track;

    if (!track) return;

    NSString *currentURI = SGURIString(track.URI);

    NSDictionary *metadata =
        [track.metadata isKindOfClass:NSDictionary.class]
            ? track.metadata : nil;

    NSString *currentAlbum =
        [metadata[@"album_uri"] isKindOfClass:NSString.class]
            ? metadata[@"album_uri"] : nil;

    NSString *editedURI =
        [note.object isKindOfClass:NSString.class]
            ? (NSString *)note.object : nil;

    NSString *editedAlbum =
        [note.userInfo[@"albumURI"] isKindOfClass:NSString.class]
            ? note.userInfo[@"albumURI"] : nil;

    BOOL sameTrack =
        editedURI.length &&
        [editedURI isEqualToString:currentURI];

    BOOL sameAlbum =
        editedAlbum.length &&
        [editedAlbum isEqualToString:currentAlbum];

    if (!sameTrack && !sameAlbum) return;

    SGNativeScheduleTrackRefresh();
}

#pragma mark - Initialization

%ctor {
    if (!SGNativeUI()) return;

    %init;

    [NSNotificationCenter.defaultCenter
        addObserverForName:SGLocalFileEditsDidChangeNotification
                    object:nil
                     queue:NSOperationQueue.mainQueue
                usingBlock:^(NSNotification *note) {
        SGNativeTrackEditsChanged(note);
    }];

    SGRequireClasses(@[
        @"_TtC20NowPlaying_ModesImpl23InformationElementsUnit"
    ]);
}
