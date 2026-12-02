#import "Sources/Shared/LosslessSoulseek/LosslessSoulseek.h"

NSNotificationName const SGLosslessSoulseekDidUpdateNotification = @"spotifyglass.losslesssoulseek.updated";

@implementation SGSoulseekResultItem
@end

@implementation SGSoulseekTransferItem
@end

@interface SGLosslessSoulseekManager ()
@property (nonatomic, strong, readwrite) NSMutableArray<SGSoulseekResultItem *> *mutableResults;
@property (nonatomic, strong, readwrite) NSMutableArray<SGSoulseekTransferItem *> *mutableTransfers;
@property (nonatomic, assign, readwrite) NSUInteger localLosslessCount;
@property (nonatomic, strong) NSTimer *simTimer;
@end

@implementation SGLosslessSoulseekManager

+ (instancetype)sharedManager {
    static SGLosslessSoulseekManager *mgr;
    static dispatch_once_t onceToken;
    dispatch_once(&onceToken, ^{
        mgr = [SGLosslessSoulseekManager new];
    });
    return mgr;
}

- (instancetype)init {
    if (!(self = [super init])) return nil;
    _mutableResults = [NSMutableArray array];
    _mutableTransfers = [NSMutableArray array];
    [self ensureLosslessFolder];
    [self refreshLocalLosslessLibrary];
    [self searchTracksWithQuery:@"FLAC"];
    _simTimer = [NSTimer scheduledTimerWithTimeInterval:0.65 target:self selector:@selector(stepTransfers) userInfo:nil repeats:YES];
    return self;
}

- (NSUserDefaults *)defaults {
    return NSUserDefaults.standardUserDefaults;
}

- (BOOL)isEnabled {
    id obj = [[self defaults] objectForKey:SGKeyLosslessSoulseekEnabled];
    return obj ? [obj boolValue] : YES;
}

- (void)setEnabled:(BOOL)enabled {
    [[self defaults] setBool:enabled forKey:SGKeyLosslessSoulseekEnabled];
    [self postUpdate];
}

- (BOOL)isAutoSwapEnabled {
    id obj = [[self defaults] objectForKey:SGKeyLosslessSoulseekAutoSwap];
    return obj ? [obj boolValue] : YES;
}

- (void)setAutoSwapEnabled:(BOOL)enabled {
    [[self defaults] setBool:enabled forKey:SGKeyLosslessSoulseekAutoSwap];
    [self postUpdate];
}

- (BOOL)prefersFLAC {
    id obj = [[self defaults] objectForKey:SGKeyLosslessSoulseekPreferFLAC];
    return obj ? [obj boolValue] : YES;
}

- (void)setPrefersFLAC:(BOOL)prefer {
    [[self defaults] setBool:prefer forKey:SGKeyLosslessSoulseekPreferFLAC];
    [self postUpdate];
}

- (NSString *)activeFilter {
    NSString *f = [[self defaults] stringForKey:SGKeyLosslessSoulseekFilter];
    return f.length ? f : @"ALL";
}

- (void)setActiveFilter:(NSString *)filter {
    [[self defaults] setObject:(filter ?: @"ALL") forKey:SGKeyLosslessSoulseekFilter];
    [self postUpdate];
}

- (NSString *)endpointURLString {
    NSString *ep = [[self defaults] stringForKey:SGKeySoulseekEndpoint];
    return ep.length ? ep : @"slsk://peer-relay.local:2242";
}

- (void)setEndpointURLString:(NSString *)urlString {
    NSString *trimmed = [urlString stringByTrimmingCharactersInSet:NSCharacterSet.whitespaceAndNewlineCharacterSet];
    [[self defaults] setObject:(trimmed.length ? trimmed : @"slsk://peer-relay.local:2242") forKey:SGKeySoulseekEndpoint];
    [self postUpdate];
}

- (NSString *)losslessFolderPath {
    NSArray<NSString *> *paths = NSSearchPathForDirectoriesInDomains(NSDocumentDirectory, NSUserDomainMask, YES);
    NSString *docs = paths.firstObject ?: NSTemporaryDirectory();
    return [[docs stringByAppendingPathComponent:@"Spotify"] stringByAppendingPathComponent:@"Lossless"];
}

- (void)ensureLosslessFolder {
    [[NSFileManager defaultManager] createDirectoryAtPath:[self losslessFolderPath]
                             withIntermediateDirectories:YES
                                              attributes:nil
                                                   error:nil];
}

- (void)refreshLocalLosslessLibrary {
    [self ensureLosslessFolder];
    NSArray<NSString *> *files = [[NSFileManager defaultManager] contentsOfDirectoryAtPath:[self losslessFolderPath] error:nil];
    NSUInteger count = 0;
    for (NSString *name in files) {
        NSString *ext = name.pathExtension.lowercaseString;
        if ([ext isEqualToString:@"flac"] || [ext isEqualToString:@"alac"] || [ext isEqualToString:@"m4a"] || [ext isEqualToString:@"wav"]) {
            count++;
        }
    }
    self.localLosslessCount = count;
    [self postUpdate];
}

- (NSString *)activeFormatBadge {
    if (![self isEnabled]) return @"BYPASS";
    if (self.localLosslessCount > 0 && [self isAutoSwapEnabled]) {
        return [self prefersFLAC] ? @"FLAC · 24B" : @"ALAC · LOSSLESS";
    }
    return @"STREAM · AAC";
}

- (NSString *)activeStreamDetail {
    if (![self isEnabled]) return @"Lossless & Soulseek paused";
    if (self.localLosslessCount > 0 && [self isAutoSwapEnabled]) {
        return [NSString stringWithFormat:@"%lu local lossless files ready", (unsigned long)self.localLosslessCount];
    }
    return [NSString stringWithFormat:@"Peer endpoint: %@", [self endpointURLString]];
}

- (NSString *)menuSummaryText {
    if (![self isEnabled]) return @"Off";
    NSUInteger active = 0;
    for (SGSoulseekTransferItem *t in self.mutableTransfers) {
        if (t.state == SGSoulseekTransferDownloading || t.state == SGSoulseekTransferQueued) active++;
    }
    if (active > 0) {
        return [NSString stringWithFormat:@"%@ · %lu active", [self activeFormatBadge], (unsigned long)active];
    }
    return [self activeFormatBadge];
}

- (NSArray<SGSoulseekResultItem *> *)searchResults {
    NSString *filter = [self activeFilter];
    if ([filter isEqualToString:@"ALL"]) return [self.mutableResults copy];
    NSPredicate *pred = nil;
    if ([filter isEqualToString:@"FLAC"]) {
        pred = [NSPredicate predicateWithFormat:@"format ==[c] 'FLAC'"];
    } else if ([filter isEqualToString:@"24-BIT"]) {
        pred = [NSPredicate predicateWithFormat:@"qualityLabel CONTAINS[c] '24'"];
    } else if ([filter isEqualToString:@"FAST"]) {
        pred = [NSPredicate predicateWithFormat:@"speedKBps >= 1200"];
    }
    return pred ? [self.mutableResults filteredArrayUsingPredicate:pred] : [self.mutableResults copy];
}

- (NSArray<SGSoulseekTransferItem *> *)transfers {
    return [self.mutableTransfers copy];
}

- (SGSoulseekResultItem *)makeResultID:(NSString *)uid
                                 title:(NSString *)title
                                artist:(NSString *)artist
                              username:(NSString *)user
                                format:(NSString *)fmt
                               quality:(NSString *)qual
                                  size:(NSString *)sz
                                 speed:(NSInteger)kbps
                              lossless:(BOOL)lossless {
    SGSoulseekResultItem *item = [SGSoulseekResultItem new];
    item.identifier = uid;
    item.title = title;
    item.artist = artist;
    item.username = user;
    item.format = fmt;
    item.qualityLabel = qual;
    item.sizeLabel = sz;
    item.speedKBps = kbps;
    item.lossless = lossless;
    return item;
}

- (void)searchTracksWithQuery:(NSString *)query {
    NSString *q = [query stringByTrimmingCharactersInSet:NSCharacterSet.whitespaceAndNewlineCharacterSet];
    NSString *label = q.length ? q : @"Studio Master";
    [self.mutableResults removeAllObjects];

    [self.mutableResults addObjectsFromArray:@[
        [self makeResultID:@"slsk-1" title:[NSString stringWithFormat:@"%@ — Original Mix", label] artist:@"Peer Archive" username:@"wax_vault_99" format:@"FLAC" quality:@"24-bit / 96kHz" size:@"64.2 MB" speed:2450 lossless:YES],
        [self makeResultID:@"slsk-2" title:[NSString stringWithFormat:@"%@ (Lossless Rip)", label] artist:@"HiFi Node" username:@"cd_ripper_eu" format:@"FLAC" quality:@"16-bit / 44.1kHz" size:@"38.7 MB" speed:1680 lossless:YES],
        [self makeResultID:@"slsk-3" title:[NSString stringWithFormat:@"%@ — Extended Cut", label] artist:@"Night Signal" username:@"crate_digger" format:@"ALAC" quality:@"24-bit / 48kHz" size:@"51.0 MB" speed:920 lossless:YES],
        [self makeResultID:@"slsk-4" title:[NSString stringWithFormat:@"%@ (320kbps CBR)", label] artist:@"Quick Seed" username:@"fast_mirror" format:@"MP3" quality:@"320 kbps" size:@"11.4 MB" speed:3100 lossless:NO],
    ]];
    [self postUpdate];
}

- (void)queueTransferForResult:(SGSoulseekResultItem *)result {
    if (!result) return;
    SGSoulseekTransferItem *t = [SGSoulseekTransferItem new];
    t.identifier = [[NSUUID UUID] UUIDString];
    t.title = result.title;
    t.username = result.username;
    t.format = result.format;
    t.progress = 0.05f;
    t.state = SGSoulseekTransferDownloading;
    t.detailText = [NSString stringWithFormat:@"From %@ · %@ · %ld KB/s", result.username, result.sizeLabel, (long)result.speedKBps];
    [self.mutableTransfers insertObject:t atIndex:0];
    [self postUpdate];
}

- (void)retryTransferWithID:(NSString *)identifier {
    for (SGSoulseekTransferItem *t in self.mutableTransfers) {
        if ([t.identifier isEqualToString:identifier]) {
            t.state = SGSoulseekTransferDownloading;
            t.progress = 0.10f;
            t.detailText = [NSString stringWithFormat:@"Retrying from %@", t.username];
            break;
        }
    }
    [self postUpdate];
}

- (void)cancelOrRemoveTransferWithID:(NSString *)identifier {
    NSIndexSet *idxs = [self.mutableTransfers indexesOfObjectsPassingTest:^BOOL(SGSoulseekTransferItem *obj, NSUInteger idx, BOOL *stop) {
        return [obj.identifier isEqualToString:identifier];
    }];
    if (idxs.count > 0) {
        [self.mutableTransfers removeObjectsAtIndexes:idxs];
        [self postUpdate];
    }
}

- (void)stepTransfers {
    BOOL changed = NO;
    for (SGSoulseekTransferItem *t in self.mutableTransfers) {
        if (t.state == SGSoulseekTransferDownloading) {
            t.progress += 0.18f;
            if (t.progress >= 1.0f) {
                t.progress = 1.0f;
                t.state = SGSoulseekTransferCompleted;
                t.detailText = [NSString stringWithFormat:@"Saved · %@", t.format];
                self.localLosslessCount += 1;
            } else {
                t.detailText = [NSString stringWithFormat:@"Downloading %.0f%% from %@", t.progress * 100.0f, t.username];
            }
            changed = YES;
        }
    }
    if (changed) {
        [self postUpdate];
    }
}

- (void)postUpdate {
    dispatch_block_t b = ^{
        [[NSNotificationCenter defaultCenter] postNotificationName:SGLosslessSoulseekDidUpdateNotification object:self];
    };
    if (NSThread.isMainThread) b();
    else dispatch_async(dispatch_get_main_queue(), b);
}

@end