#import <UIKit/UIKit.h>

#define SGKeyLosslessSoulseekEnabled @"spotifyglass.losslesssoulseek.enabled"
#define SGKeyLosslessSoulseekAutoSwap @"spotifyglass.losslesssoulseek.autoswap"
#define SGKeyLosslessSoulseekPreferFLAC @"spotifyglass.losslesssoulseek.preferflac"
#define SGKeyLosslessSoulseekFilter @"spotifyglass.losslesssoulseek.filter"
#define SGKeySoulseekEndpoint @"spotifyglass.losslesssoulseek.endpoint"

typedef NS_ENUM(NSInteger, SGLosslessSoulseekTab) {
    SGLosslessSoulseekTabSearch = 0,
    SGLosslessSoulseekTabLossless = 1,
    SGLosslessSoulseekTabTransfers = 2
};

typedef NS_ENUM(NSInteger, SGSoulseekTransferState) {
    SGSoulseekTransferQueued = 0,
    SGSoulseekTransferDownloading = 1,
    SGSoulseekTransferCompleted = 2,
    SGSoulseekTransferFailed = 3
};

@interface SGSoulseekResultItem : NSObject
@property (nonatomic, copy) NSString *identifier;
@property (nonatomic, copy) NSString *title;
@property (nonatomic, copy) NSString *artist;
@property (nonatomic, copy) NSString *username;
@property (nonatomic, copy) NSString *format;
@property (nonatomic, copy) NSString *qualityLabel;
@property (nonatomic, copy) NSString *sizeLabel;
@property (nonatomic, assign) NSInteger speedKBps;
@property (nonatomic, assign) BOOL lossless;
@end

@interface SGSoulseekTransferItem : NSObject
@property (nonatomic, copy) NSString *identifier;
@property (nonatomic, copy) NSString *title;
@property (nonatomic, copy) NSString *username;
@property (nonatomic, copy) NSString *format;
@property (nonatomic, assign) float progress;
@property (nonatomic, assign) SGSoulseekTransferState state;
@property (nonatomic, copy) NSString *detailText;
@end

extern NSNotificationName const SGLosslessSoulseekDidUpdateNotification;

@interface SGLosslessSoulseekManager : NSObject
@property (nonatomic, strong, readonly) NSArray<SGSoulseekResultItem *> *searchResults;
@property (nonatomic, strong, readonly) NSArray<SGSoulseekTransferItem *> *transfers;
@property (nonatomic, copy, readonly) NSString *activeFormatBadge;
@property (nonatomic, copy, readonly) NSString *activeStreamDetail;
@property (nonatomic, copy, readonly) NSString *losslessFolderPath;
@property (nonatomic, assign, readonly) NSUInteger localLosslessCount;

+ (instancetype)sharedManager;
- (BOOL)isEnabled;
- (void)setEnabled:(BOOL)enabled;
- (BOOL)isAutoSwapEnabled;
- (void)setAutoSwapEnabled:(BOOL)enabled;
- (BOOL)prefersFLAC;
- (void)setPrefersFLAC:(BOOL)prefer;
- (NSString *)activeFilter;
- (void)setActiveFilter:(NSString *)filter;
- (NSString *)endpointURLString;
- (void)setEndpointURLString:(NSString *)urlString;
- (NSString *)menuSummaryText;

- (void)searchTracksWithQuery:(NSString *)query;
- (void)queueTransferForResult:(SGSoulseekResultItem *)result;
- (void)retryTransferWithID:(NSString *)identifier;
- (void)cancelOrRemoveTransferWithID:(NSString *)identifier;
- (void)refreshLocalLosslessLibrary;
@end

UIViewController *SGLosslessSoulseekPage(void);