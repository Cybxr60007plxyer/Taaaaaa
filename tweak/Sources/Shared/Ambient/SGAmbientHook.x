#import <UIKit/UIKit.h>
#import <Logos/Logos.h>
#import <objc/runtime.h>
#import "SGAmbientAudio.h"

@class SGLosslessSoulseekManager;
@interface SGLosslessSoulseekManager : NSObject
+ (instancetype)sharedManager;
- (NSString *)menuSummaryText;
@end
extern UIViewController *SGLosslessSoulseekPage(void);

typedef NS_ENUM(NSInteger, SGTaurusInsertedKind) {
    SGTaurusInsertedNone = 0,
    SGTaurusInsertedAmbient,
    SGTaurusInsertedLosslessSoulseek
};

static NSString *const kSGTaurusRowMarkerKey = @"com.spotifyglass.taurus.menu.row.marker";
static NSString *const kSGTaurusTableProxyKey = @"com.spotifyglass.taurus.menu.table.proxy";
static const NSInteger kSGTaurusAmbientRowTag = 93059;
static const NSInteger kSGTaurusLosslessRowTag = 93060;

static NSString *SGAmbientCurrentDetailText(void) {
    SGAmbientAudioEngine *engine = [SGAmbientAudioEngine sharedEngine];
    if (!engine.isPlaying) {
        return @"Off";
    }
    for (SGAmbientScenePreset *preset in [SGAmbientAudioEngine scenePresets]) {
        if ([preset.identifier isEqualToString:engine.activeSceneID]) {
            return preset.title;
        }
    }
    return @"On";
}

static NSString *SGLosslessSoulseekCurrentDetailText(void) {
    Class mgrCls = NSClassFromString(@"SGLosslessSoulseekManager");
    if (mgrCls && [mgrCls respondsToSelector:@selector(sharedManager)]) {
        id mgr = [mgrCls performSelector:@selector(sharedManager)];
        if ([mgr respondsToSelector:@selector(menuSummaryText)]) {
            NSString *txt = [mgr performSelector:@selector(menuSummaryText)];
            if (txt.length > 0) return txt;
        }
    }
    return @"FLAC";
}

static BOOL SGTaurusCellHasTitle(UITableViewCell *cell, NSString *targetTitle) {
    if (!cell || targetTitle.length == 0) return NO;
    if ([cell.textLabel.text isEqualToString:targetTitle]) {
        return YES;
    }
    for (UIView *sub in cell.contentView.subviews) {
        if ([sub isKindOfClass:[UILabel class]] && [[(UILabel *)sub text] isEqualToString:targetTitle]) {
            return YES;
        }
        for (UIView *nested in sub.subviews) {
            if ([nested isKindOfClass:[UILabel class]] && [[(UILabel *)nested text] isEqualToString:targetTitle]) {
                return YES;
            }
        }
    }
    return NO;
}

static UITableViewCell *SGTaurusMakeRow(UITableView *tableView,
                                        UITableViewCell *referenceCell,
                                        SGTaurusInsertedKind kind) {
    BOOL isAmbient = (kind == SGTaurusInsertedAmbient);
    NSString *reuseID = isAmbient ? @"SGAmbientTaurusRowID" : @"SGLosslessSoulseekTaurusRowID";

    UITableViewCell *cell = [tableView dequeueReusableCellWithIdentifier:reuseID];
    if (!cell) {
        cell = [[UITableViewCell alloc] initWithStyle:UITableViewCellStyleValue1 reuseIdentifier:reuseID];
    }
    cell.tag = isAmbient ? kSGTaurusAmbientRowTag : kSGTaurusLosslessRowTag;
    objc_setAssociatedObject(cell, (__bridge const void *)kSGTaurusRowMarkerKey, @(kind), OBJC_ASSOCIATION_RETAIN_NONATOMIC);

    cell.backgroundColor = referenceCell ? referenceCell.backgroundColor : [UIColor colorWithWhite:0.09 alpha:1.0];
    cell.contentView.backgroundColor = [UIColor clearColor];
    cell.selectionStyle = UITableViewCellSelectionStyleDefault;

    UIView *bg = [[UIView alloc] initWithFrame:CGRectMake(0, 0, CGRectGetWidth(tableView.bounds), 44.0)];
    bg.backgroundColor = [UIColor colorWithWhite:1.0 alpha:0.08];
    cell.selectedBackgroundView = bg;

    UIColor *labelColor = referenceCell.textLabel.textColor ?: [UIColor whiteColor];
    UIFont *labelFont = referenceCell.textLabel.font ?: [UIFont systemFontOfSize:17.0 weight:UIFontWeightMedium];

    cell.textLabel.text = isAmbient ? @"Ambient" : @"Lossless & Soulseek";
    cell.textLabel.textColor = labelColor;
    cell.textLabel.font = labelFont;

    if (isAmbient) {
        BOOL playing = [SGAmbientAudioEngine sharedEngine].isPlaying;
        cell.detailTextLabel.text = SGAmbientCurrentDetailText();
        cell.detailTextLabel.textColor = playing
            ? [UIColor colorWithRed:0.12 green:0.84 blue:0.38 alpha:1.0]
            : [UIColor lightGrayColor];
    } else {
        cell.detailTextLabel.text = SGLosslessSoulseekCurrentDetailText();
        cell.detailTextLabel.textColor = [UIColor colorWithRed:0.12 green:0.84 blue:0.38 alpha:1.0];
    }
    cell.detailTextLabel.font = referenceCell.detailTextLabel.font ?: [UIFont systemFontOfSize:15.0];

    if (@available(iOS 13.0, *)) {
        UIImageSymbolConfiguration *cfg = [UIImageSymbolConfiguration configurationWithPointSize:17.0 weight:UIImageSymbolWeightRegular];
        NSString *symbolName = isAmbient ? @"cloud.rain.fill" : @"waveform.path.ecg";
        UIImage *img = [[UIImage systemImageNamed:symbolName withConfiguration:cfg]
                        imageWithRenderingMode:UIImageRenderingModeAlwaysTemplate];
        cell.imageView.image = img;
        cell.imageView.tintColor = labelColor;
    }

    UIImageView *chevron = nil;
    if (@available(iOS 13.0, *)) {
        UIImage *chevImg = [UIImage systemImageNamed:@"chevron.right"];
        chevron = [[UIImageView alloc] initWithImage:chevImg];
        chevron.tintColor = [UIColor lightGrayColor];
        [chevron sizeToFit];
    }
    cell.accessoryView = chevron;
    cell.accessoryType = chevron ? UITableViewCellAccessoryNone : UITableViewCellAccessoryDisclosureIndicator;

    return cell;
}

static BOOL SGTaurusTableIsMenu(UITableView *tableView) {
    if (![tableView isKindOfClass:[UITableView class]]) return NO;
    NSArray<UITableViewCell *> *visible = [tableView visibleCells];
    for (UITableViewCell *c in visible) {
        if (SGTaurusCellHasTitle(c, @"Audio effects") ||
            SGTaurusCellHasTitle(c, @"Lossless & Soulseek") ||
            SGTaurusCellHasTitle(c, @"Your files")) {
            return YES;
        }
    }
    return NO;
}

static void SGTaurusPresentOrPushController(UIViewController *page, UIViewController *hostVC) {
    if (!page) return;
    UIViewController *target = hostVC;
    while (target.presentedViewController) {
        target = target.presentedViewController;
    }
    if (target.navigationController) {
        [target.navigationController pushViewController:page animated:YES];
    } else if ([target isKindOfClass:[UINavigationController class]]) {
        [(UINavigationController *)target pushViewController:page animated:YES];
    } else {
        UINavigationController *nav = [[UINavigationController alloc] initWithRootViewController:page];
        nav.modalPresentationStyle = UIModalPresentationAutomatic;
        [target presentViewController:nav animated:YES completion:nil];
    }
}

static void SGTaurusOpenKindFromController(SGTaurusInsertedKind kind, UIViewController *hostVC) {
    if (kind == SGTaurusInsertedAmbient) {
        [SGTaurusPresentOrPushController([SGAmbientMenu makePageViewController], hostVC);
    } else if (kind == SGTaurusInsertedLosslessSoulseek) {
        UIViewController *vc = SGLosslessSoulseekPage();
        [SGTaurusPresentOrPushController(vc, hostVC);
    }
}

@interface SGTaurusUnifiedTableProxy : NSObject <UITableViewDataSource, UITableViewDelegate>
@property (nonatomic, weak) id<UITableViewDataSource> originalDataSource;
@property (nonatomic, weak) id<UITableViewDelegate> originalDelegate;
@property (nonatomic, weak) UIViewController *hostViewController;
@property (nonatomic, assign) NSInteger targetSection;
@property (nonatomic, assign) NSInteger ambientRowIndex;
@property (nonatomic, assign) NSInteger losslessRowIndex;
@end

@implementation SGTaurusUnifiedTableProxy

- (BOOL)respondsToSelector:(SEL)aSelector {
    if (aSelector == @selector(tableView:numberOfRowsInSection:) ||
        aSelector == @selector(tableView:cellForRowAtIndexPath:) ||
        aSelector == @selector(tableView:didSelectRowAtIndexPath:) ||
        aSelector == @selector(tableView:heightForRowAtIndexPath:)) {
        return YES;
    }
    return [super respondsToSelector:aSelector] ||
           [self.originalDataSource respondsToSelector:aSelector] ||
           [self.originalDelegate respondsToSelector:aSelector];
}

- (id)forwardingTargetForSelector:(SEL)aSelector {
    if ([self.originalDelegate respondsToSelector:aSelector]) {
        return self.originalDelegate;
    }
    if ([self.originalDataSource respondsToSelector:aSelector]) {
        return self.originalDataSource;
    }
    return [super forwardingTargetForSelector:aSelector];
}

- (NSInteger)extraRowsInSection:(NSInteger)section {
    if (section != self.targetSection) return 0;
    NSInteger extra = 0;
    if (self.ambientRowIndex != NSNotFound) extra++;
    if (self.losslessRowIndex != NSNotFound) extra++;
    return extra;
}

// Maps a final proxy row back to the original table row so every row below inserted ones shifts cleanly.
- (NSIndexPath *)mappedOriginalIndexPath:(NSIndexPath *)indexPath insertedKind:(SGTaurusInsertedKind *)outKind {
    if (outKind) *outKind = SGTaurusInsertedNone;
    if (indexPath.section != self.targetSection) {
        return indexPath;
    }

    NSInteger row = indexPath.row;
    if (self.ambientRowIndex != NSNotFound && row == self.ambientRowIndex) {
        if (outKind) *outKind = SGTaurusInsertedAmbient;
        return indexPath;
    }
    if (self.losslessRowIndex != NSNotFound && row == self.losslessRowIndex) {
        if (outKind) *outKind = SGTaurusInsertedLosslessSoulseek;
        return indexPath;
    }

    NSInteger shift = 0;
    if (self.ambientRowIndex != NSNotFound && row > self.ambientRowIndex) shift++;
    if (self.losslessRowIndex != NSNotFound && row > self.losslessRowIndex) shift++;
    return [NSIndexPath indexPathForRow:MAX((NSInteger)0, row - shift) inSection:indexPath.section];
}

- (NSInteger)numberOfSectionsInTableView:(UITableView *)tableView {
    if ([self.originalDataSource respondsToSelector:@selector(numberOfSectionsInTableView:)]) {
        return [self.originalDataSource numberOfSectionsInTableView:tableView];
    }
    return 1;
}

- (NSInteger)tableView:(UITableView *)tableView numberOfRowsInSection:(NSInteger)section {
    NSInteger baseCount = [self.originalDataSource tableView:tableView numberOfRowsInSection:section];
    if (section == self.targetSection && baseCount > 0) {
        return baseCount + [self extraRowsInSection:section];
    }
    return baseCount;
}

- (UITableViewCell *)tableView:(UITableView *)tableView cellForRowAtIndexPath:(NSIndexPath *)indexPath {
    SGTaurusInsertedKind kind = SGTaurusInsertedNone;
    NSIndexPath *mapped = [self mappedOriginalIndexPath:indexPath insertedKind:&kind];
    if (kind != SGTaurusInsertedNone) {
        NSInteger prevRow = MAX((NSInteger)0, indexPath.row - 1);
        SGTaurusInsertedKind prevKind = SGTaurusInsertedNone;
        NSIndexPath *prevMapped = [self mappedOriginalIndexPath:[NSIndexPath indexPathForRow:prevRow inSection:indexPath.section]
                                                  insertedKind:&prevKind];
        NSInteger origRowCount = [self.originalDataSource tableView:tableView numberOfRowsInSection:indexPath.section];
        UITableViewCell *refCell = nil;
        if (prevKind == SGTaurusInsertedNone && prevMapped.row >= 0 && prevMapped.row < origRowCount) {
            refCell = [self.originalDataSource tableView:tableView cellForRowAtIndexPath:prevMapped];
        }
        return SGTaurusMakeRow(tableView, refCell, kind);
    }
    return [self.originalDataSource tableView:tableView cellForRowAtIndexPath:mapped];
}

- (CGFloat)tableView:(UITableView *)tableView heightForRowAtIndexPath:(NSIndexPath *)indexPath {
    SGTaurusInsertedKind kind = SGTaurusInsertedNone;
    NSIndexPath *mapped = [self mappedOriginalIndexPath:indexPath insertedKind:&kind];
    if ([self.originalDelegate respondsToSelector:@selector(tableView:heightForRowAtIndexPath:)]) {
        return [self.originalDelegate tableView:tableView heightForRowAtIndexPath:mapped];
    }
    return tableView.rowHeight > 0 ? tableView.rowHeight : 54.0;
}

- (void)tableView:(UITableView *)tableView didSelectRowAtIndexPath:(NSIndexPath *)indexPath {
    SGTaurusInsertedKind kind = SGTaurusInsertedNone;
    NSIndexPath *mapped = [self mappedOriginalIndexPath:indexPath insertedKind:&kind];
    if (kind != SGTaurusInsertedNone) {
        [tableView deselectRowAtIndexPath:indexPath animated:YES];
        SGTaurusOpenKindFromController(kind, self.hostViewController);
        return;
    }
    if ([self.originalDelegate respondsToSelector:@selector(tableView:didSelectRowAtIndexPath:)]) {
        [self.originalDelegate tableView:tableView didSelectRowAtIndexPath:mapped];
    }
}

@end

static void SGTaurusAttachUnifiedProxyIfMenu(UIViewController *vc) {
    if (![NSThread isMainThread] || !vc.isViewLoaded || !vc.view) return;

    NSMutableArray<UITableView *> *tables = [NSMutableArray array];
    NSMutableArray<UIView *> *queue = [NSMutableArray arrayWithObject:vc.view];
    while (queue.count > 0) {
        UIView *v = queue.firstObject;
        [queue removeObjectAtIndex:0];
        if ([v isKindOfClass:[UITableView class]]) {
            [tables addObject:(UITableView *)v];
        }
        for (UIView *sub in v.subviews) {
            [queue addObject:sub];
        }
    }

    for (UITableView *tv in tables) {
        if (!tv.dataSource) continue;
        if (!SGTaurusTableIsMenu(tv)) continue;

        NSInteger sections = [tv numberOfSections];
        NSInteger foundSec = NSNotFound;
        NSInteger foundAudioRow = NSNotFound;
        BOOL alreadyHasLosslessRowInBase = NO;

        for (NSInteger s = 0; s < sections; s++) {
            NSInteger rows = [tv numberOfRowsInSection:s];
            for (NSInteger r = 0; r < rows; r++) {
                UITableViewCell *c = [tv cellForRowAtIndexPath:[NSIndexPath indexPathForRow:r inSection:s]];
                if (SGTaurusCellHasTitle(c, @"Audio effects")) {
                    foundSec = s;
                    foundAudioRow = r;
                }
                if (SGTaurusCellHasTitle(c, @"Lossless & Soulseek")) {
                    alreadyHasLosslessRowInBase = YES;
                }
            }
            if (foundSec != NSNotFound) break;
        }

        if (foundSec != NSNotFound && foundAudioRow != NSNotFound) {
            NSInteger ambientIdx = foundAudioRow + 1;
            NSInteger losslessIdx = alreadyHasLosslessRowInBase ? NSNotFound : (foundAudioRow + 2);

            SGTaurusUnifiedTableProxy *existing = objc_getAssociatedObject(tv, (__bridge const void *)kSGTaurusTableProxyKey);
            if ([existing isKindOfClass:[SGTaurusUnifiedTableProxy class]]) {
                existing.hostViewController = vc;
                existing.targetSection = foundSec;
                existing.ambientRowIndex = ambientIdx;
                existing.losslessRowIndex = losslessIdx;
                if (tv.dataSource != existing) tv.dataSource = existing;
                if (tv.delegate != existing) tv.delegate = existing;
                [tv reloadData];
                continue;
            }

            SGTaurusUnifiedTableProxy *proxy = [SGTaurusUnifiedTableProxy new];
            proxy.originalDataSource = tv.dataSource;
            proxy.originalDelegate = tv.delegate;
            proxy.hostViewController = vc;
            proxy.targetSection = foundSec;
            proxy.ambientRowIndex = ambientIdx;
            proxy.losslessRowIndex = losslessIdx;

            objc_setAssociatedObject(tv, (__bridge const void *)kSGTaurusTableProxyKey, proxy, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
            tv.dataSource = proxy;
            tv.delegate = proxy;
            [tv reloadData];
        }
    }
}

%hook UIViewController

- (void)viewDidAppear:(BOOL)animated {
    %orig;
    __weak UIViewController *weakVC = self;
    dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (int64_t)(0.10 * NSEC_PER_SEC)), dispatch_get_main_queue(), ^{
        UIViewController *strongVC = weakVC;
        if (strongVC) {
            SGTaurusAttachUnifiedProxyIfMenu(strongVC);
        }
    });
}

%end