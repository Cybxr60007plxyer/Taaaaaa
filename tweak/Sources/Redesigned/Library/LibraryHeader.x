#import "Core/SGCore.h"
#import "Redesigned/Kit/SGRKit.h"
#import "Library.h"

NSString *const SGRLibraryListIdentifier = @"YourLibraryContent.collectionView";

static const CGFloat kRowInset = 8;
static char kTitleKey, kRowWatchedKey;
static char kRecentsKey, kSearchKey, kPlusKey, kHeaderTitleKey;
static char kBackKey, kMenuKey, kFolderPlusKey, kPlayKey, kPauseKey, kFolderTitleKey;

static void vanish(UIView *view) {
    if (!view) return;
    if (view.alpha != 0) view.alpha = 0;
    if (view.userInteractionEnabled) view.userInteractionEnabled = NO;
    view.accessibilityElementsHidden = YES;
}

static UIView *childNamed(UIView *host, NSString *marker) {
    for (UIView *sub in host.subviews) {
        if ([NSStringFromClass(sub.class) containsString:marker]) return sub;
    }
    return nil;
}

void SGRLibraryClearScrim(UIView *header) {
    vanish(childNamed(header, @"GradientView"));
}

#pragma mark - filter pills

static NSString *pillTitleIn(UIView *view) {
    __block NSString *found = nil;
    SGForEachView(view, ^(UIView *sub) {
        if (found) return;
        if ([sub isKindOfClass:UILabel.class]) {
            NSString *t = ((UILabel *)sub).text;
            if (t.length) found = t;
        } else if ([sub isKindOfClass:UIButton.class]) {
            NSString *t = [(UIButton *)sub titleForState:UIControlStateNormal];
            if (t.length) found = t;
        }
    });
    return found ?: @"";
}

static BOOL isMergedMusicFollowingTitle(NSString *title) {
    return [title isEqualToString:@"Music"] || [title isEqualToString:@"Following"] ||
           ([title containsString:@"Music"] && [title containsString:@"Following"]);
}

static BOOL isFilterPillSelected(UIView *view) {
    NSString *title = pillTitleIn(view);
    if (isMergedMusicFollowingTitle(title)) return YES;

    UIColor *bg = view.backgroundColor ?: [UIColor colorWithCGColor:view.layer.backgroundColor];
    if (!bg) return NO;
    CGFloat r = 0, g = 0, b = 0, a = 0;
    if ([bg getRed:&r green:&g blue:&b alpha:&a] && a > 0.1) {
        return g > 0.55 && g > r * 1.4 && g > b * 1.4;
    }
    return NO;
}

static void styleFilterPillView(UIView *pill) {
    if (!pill || pill.bounds.size.width < 12 || pill.bounds.size.height < 12) return;
    NSString *title = pillTitleIn(pill);
    BOOL mergedActive = isMergedMusicFollowingTitle(title);
    BOOL selected = mergedActive || isFilterPillSelected(pill);

    UIColor *activeFill = SGGreen();
    UIColor *inactiveFill = [UIColor colorWithWhite:1.0 alpha:0.12];
    UIColor *fill = selected ? activeFill : inactiveFill;

    pill.backgroundColor = fill;
    pill.layer.backgroundColor = fill.CGColor;
    pill.layer.cornerRadius = MIN(17, CGRectGetHeight(pill.bounds) * 0.5);
    pill.layer.masksToBounds = YES;

    UIColor *labelColor = selected ? UIColor.blackColor : SGRPrimary();
    SGForEachView(pill, ^(UIView *sub) {
        if ([sub isKindOfClass:UILabel.class]) {
            UILabel *lbl = (UILabel *)sub;
            lbl.textColor = labelColor;
            if (mergedActive) {
                lbl.backgroundColor = UIColor.clearColor;
                lbl.layer.backgroundColor = UIColor.clearColor.CGColor;
            }
        } else if ([sub isKindOfClass:UIButton.class]) {
            UIButton *btn = (UIButton *)sub;
            [btn setTitleColor:labelColor forState:UIControlStateNormal];
            [btn setTitleColor:UIColor.blackColor forState:UIControlStateSelected];
            if (mergedActive) {
                btn.backgroundColor = UIColor.clearColor;
                btn.layer.backgroundColor = UIColor.clearColor.CGColor;
            }
        }
    });
}

static void mergeMusicFollowingPillIfNeeded(UIView *filtersView) {
    NSMutableArray<UIView *> *mfPills = [NSMutableArray array];
    SGForEachView(filtersView, ^(UIView *view) {
        if (view == filtersView) return;
        if (view.bounds.size.height >= 24 && view.bounds.size.height <= 44 && view.bounds.size.width >= 28) {
            NSString *title = pillTitleIn(view);
            if ([title isEqualToString:@"Music"] || [title isEqualToString:@"Following"]) {
                [mfPills addObject:view];
            }
        }
    });
    if (mfPills.count < 2) return;

    [mfPills sortUsingComparator:^NSComparisonResult(UIView *a, UIView *b) {
        CGFloat ax = [a.superview convertPoint:CGPointMake(CGRectGetMinX(a.bounds), 0) toView:filtersView].x;
        CGFloat bx = [b.superview convertPoint:CGPointMake(CGRectGetMinX(b.bounds), 0) toView:filtersView].x;
        if (ax < bx) return NSOrderedAscending;
        if (ax > bx) return NSOrderedDescending;
        return NSOrderedSame;
    }];

    UIView *first = mfPills.firstObject;
    UIView *last = mfPills.lastObject;
    if (first.superview && first.superview == last.superview) {
        CGRect firstInParent = [first.superview convertRect:first.bounds toView:first.superview];
        CGRect lastInParent = [last.superview convertRect:last.bounds toView:first.superview];
        CGFloat minX = MIN(CGRectGetMinX(firstInParent), CGRectGetMinX(lastInParent));
        CGFloat maxX = MAX(CGRectGetMaxX(firstInParent), CGRectGetMaxX(lastInParent));
        CGFloat height = MAX(CGRectGetHeight(first.bounds), CGRectGetHeight(last.bounds));
        CGFloat midY = CGRectGetMidY(firstInParent);

        // Stretch the first pill container to bridge across "Music" and "Following" and hide the duplicate background on the second.
        first.frame = CGRectMake(minX, round(midY - height * 0.5), MAX(first.bounds.size.width, maxX - minX), height);
        styleFilterPillView(first);

        for (NSUInteger i = 1; i < mfPills.count; i++) {
            UIView *extra = mfPills[i];
            extra.backgroundColor = UIColor.clearColor;
            extra.layer.backgroundColor = UIColor.clearColor.CGColor;
            extra.layer.masksToBounds = NO;
            SGForEachView(extra, ^(UIView *sub) {
                if ([sub isKindOfClass:UILabel.class]) {
                    ((UILabel *)sub).textColor = UIColor.blackColor;
                    ((UILabel *)sub).backgroundColor = UIColor.clearColor;
                } else if ([sub isKindOfClass:UIButton.class]) {
                    [(UIButton *)sub setTitleColor:UIColor.blackColor forState:UIControlStateNormal];
                    ((UIButton *)sub).backgroundColor = UIColor.clearColor;
                }
            });
        }
    }
}

static void styleLibraryFilterBar(UIView *header) {
    UIView *filtersView = childNamed(header, @"YourLibraryHeaderContentFiltersView");
    if (!filtersView || filtersView.hidden || filtersView.alpha <= 0.01) return;

    SGForEachView(filtersView, ^(UIView *view) {
        if (view == filtersView) return;
        if (view.bounds.size.height >= 24 && view.bounds.size.height <= 44 &&
            view.bounds.size.width >= 28 && view.bounds.size.width < filtersView.bounds.size.width * 0.65) {
            __block BOOL hasLabel = NO;
            SGForEachView(view, ^(UIView *child) {
                if ([child isKindOfClass:UILabel.class] || [child isKindOfClass:UIButton.class]) {
                    hasLabel = YES;
                }
            });
            if (hasLabel) styleFilterPillView(view);
        }
    });

    mergeMusicFollowingPillIfNeeded(filtersView);
}

#pragma mark - the controls

static NSMutableArray<UIView *> *controlsIn(UIView *header, NSArray<NSString *> *identifiers, const void **keys) {
    NSMutableArray<UIView *> *found = [NSMutableArray array];
    for (NSUInteger i = 0; i < identifiers.count; i++) {
        UIView *control = SGRFindByIdentifier(header, identifiers[i], keys[i]);
        if (control && !control.hidden && control.alpha > 0.01 && control.bounds.size.width > 1) [found addObject:control];
    }
    return found;
}

static CGFloat placeTrailing(UIView *header, NSArray<UIView *> *controls) {
    CGFloat right = header.bounds.size.width - kRowInset;
    for (UIView *control in controls.reverseObjectEnumerator) {
        CGFloat width = control.bounds.size.width;
        // The centre is where Auto Layout put the control, whatever transform is on it; its frame is not.
        CGFloat natural = [control.superview convertPoint:CGPointZero toView:header].x + control.center.x - width / 2;
        CGAffineTransform move = CGAffineTransformMakeTranslation(right - width - natural, 0);
        if (!CGAffineTransformEqualToTransform(control.transform, move)) control.transform = move;
        right -= width;
    }
    return right;
}

static void watchRow(UIView *row, UIView *header, NSArray<UIView *> *(*place)(UIView *header)) {
    if (!row || objc_getAssociatedObject(row, &kRowWatchedKey)) return;
    objc_setAssociatedObject(row, &kRowWatchedKey, @YES, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    __weak UIView *weakHeader = header;
    SGRObserveLayout(row, ^(UIView *view) {
        UIView *owner = weakHeader;
        if (!owner || ![view isDescendantOfView:owner]) return;
        styleLibraryFilterBar(owner);
        // Once, the first time the row's pass finds a control away from where the page's pass left it.
        static BOOL logged;
        NSMutableArray<NSNumber *> *before = logged ? nil : [NSMutableArray array];
        for (UIView *sub in before ? view.subviews : @[]) [before addObject:@(sub.transform.tx)];
        NSArray<UIView *> *placed = place(owner);
        if (!before || !owner.window) return;
        for (NSUInteger i = 0; i < before.count && i < view.subviews.count; i++) {
            if (fabs(view.subviews[i].transform.tx - before[i].doubleValue) < 0.5) continue;
            logged = YES;
            SGLog(@"redesign library: the header's row laid out on its own after the page, its %lu controls placed again",
                  (unsigned long)placed.count);
            break;
        }
    });
}

#pragma mark - the title

static NSString *textIn(UIView *label) {
    __block NSString *text = nil;
    SGForEachView(label, ^(UIView *view) {
        if (!text && [view isKindOfClass:UILabel.class] && ((UILabel *)view).text.length) text = ((UILabel *)view).text;
    });
    return text;
}

static UILabel *titleIn(UIView *header) {
    UILabel *title = objc_getAssociatedObject(header, &kTitleKey);
    if (!title) {
        title = [UILabel new];
        title.textColor = SGRPrimary();
        title.accessibilityTraits = UIAccessibilityTraitHeader;
        title.adjustsFontSizeToFitWidth = YES;
        title.minimumScaleFactor = 0.6;
        title.userInteractionEnabled = NO;
        objc_setAssociatedObject(header, &kTitleKey, title, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    }
    if (title.superview != header) [header addSubview:title];
    return title;
}

// The title Spotify's own says, so it follows the app's language, in the Music app's size on the row's middle.
static void layoutTitle(UIView *header, UIView *spotifyTitle, CGFloat leading, CGFloat trailing, CGFloat middle) {
    UILabel *title = titleIn(header);
    NSString *text = textIn(spotifyTitle);
    if (text.length && ![title.text isEqualToString:text]) {
        title.text = text;
        title.accessibilityLabel = text;
    }
    UIFont *font = SGRFont(UIFontTextStyleLargeTitle, UIFontWeightBold, UIContentSizeCategoryLarge);
    if (![title.font isEqual:font]) title.font = font;

    CGFloat height = ceil(font.lineHeight);
    CGRect frame = CGRectMake(leading, round(middle - height / 2), MAX(0, trailing - SGRGrid - leading), height);
    if (!CGRectEqualToRect(title.frame, frame)) title.frame = frame;
}

#pragma mark - the two headers

static BOOL isFace(UIView *view) {
    static Class faceClass;
    if (!faceClass) faceClass = NSClassFromString(@"_TtC29ListeningActivity_ElementsKit21AdaptiveFaceContainer");
    return faceClass && [view isKindOfClass:faceClass];
}

static NSArray<UIView *> *placeRoot(UIView *header) {
    UIView *spotifyTitle = SGRFindByIdentifier(header, @"YourLibraryHeader.title", &kHeaderTitleKey);
    vanish(spotifyTitle);
    static const void *keys[] = {&kRecentsKey, &kSearchKey, &kPlusKey};
    NSMutableArray<UIView *> *trailing = controlsIn(header, @[
        @"YourLibraryHeader.recents", @"YourLibraryHeader.search", @"YourLibraryHeader.plus",
    ], keys);
    __block UIView *face = nil;
    SGForEachView(header, ^(UIView *view) {
        if (!face && isFace(view) && view.bounds.size.width > 1) face = view;
    });
    if (face) [trailing addObject:face];

    CGFloat trailingEdge = trailing.count ? placeTrailing(header, trailing) : header.bounds.size.width - kRowInset;
    UIView *alignRef = trailing.firstObject ?: (face ?: spotifyTitle);
    CGRect rowFrame = SGFrameIn(alignRef, header);

    CGFloat leading = MAX(SGRSideMargin, CGRectGetMinX(SGFrameIn(spotifyTitle, header)));
    if (face) {
        CGRect faceFrame = SGFrameIn(face, header);
        // If the avatar is on the left side of the header, keep the title clear of its right edge.
        if (CGRectGetMidX(faceFrame) < CGRectGetMidX(header.bounds)) {
            leading = MAX(leading, CGRectGetMaxX(faceFrame) + SGRGrid);
        }
    }

    layoutTitle(header, spotifyTitle, leading, trailingEdge, CGRectGetMidY(rowFrame));
    for (UIView *control in trailing) watchRow(control.superview, header, placeRoot);
    return trailing;
}

static NSArray<UIView *> *placeFolder(UIView *header) {
    UIView *spotifyTitle = SGRFindByIdentifier(header, @"YourLibraryFolderHeader.title", &kFolderTitleKey);
    vanish(spotifyTitle);
    UIView *back = SGRFindByIdentifier(header, @"YourLibraryFolderHeader.back", &kBackKey);
    static const void *keys[] = {&kMenuKey, &kFolderPlusKey, &kPlayKey, &kPauseKey};
    NSMutableArray<UIView *> *placed = controlsIn(header, @[
        @"YourLibraryFolderHeader.contextMenu", @"YourLibraryFolderHeader.plus",
        @"YourLibraryFolderHeader.play", @"YourLibraryFolderHeader.pause",
    ], keys);
    if (!placed.count && !back) return placed;

    CGFloat trailingEdge = placed.count ? placeTrailing(header, placed) : header.bounds.size.width - kRowInset;
    if (back) [placed insertObject:back atIndex:0];
    CGRect rowFrame = SGFrameIn(placed.firstObject, header);
    CGFloat leading = back ? CGRectGetMaxX(rowFrame) + SGRGrid : SGRSideMargin;
    layoutTitle(header, spotifyTitle, leading, trailingEdge, CGRectGetMidY(rowFrame));
    for (UIView *control in placed) watchRow(control.superview, header, placeFolder);
    return placed;
}

static void layoutRoot(UIView *page) {
    UIView *header = childNamed(page, @"YourLibraryHeaderView");
    if (!header) return;
    [header layoutIfNeeded];
    SGRLibraryClearScrim(header);

    NSArray<UIView *> *trailing = placeRoot(header);
    styleLibraryFilterBar(header);
    if (!trailing.count) return;

    UIView *face = isFace(trailing.lastObject) ? trailing.lastObject : nil;
    static BOOL logged;
    if (!logged && header.window && face) {
        logged = YES;
        SGLog(@"redesign library: header %@, %lu controls at the trailing edge, avatar %@, chips %@",
              NSStringFromCGRect(header.frame), (unsigned long)trailing.count, face ? @"found" : @"not found",
              childNamed(header, @"YourLibraryHeaderContentFiltersView") ? @"Spotify's" : @"not found");
    }
}

static void layoutFolder(UIView *page) {
    UIView *header = childNamed(page, @"FolderHeaderView");
    if (!header) return;
    [header layoutIfNeeded];
    SGRLibraryClearScrim(header);

    NSArray<UIView *> *placed = placeFolder(header);
    styleLibraryFilterBar(header);
    if (!placed.count) return;

    UIView *back = SGRFindByIdentifier(header, @"YourLibraryFolderHeader.back", &kBackKey);
    NSUInteger trailing = placed.count - (back ? 1 : 0);
    static BOOL logged;
    if (!logged && header.window && trailing) {
        logged = YES;
        SGLog(@"redesign library: folder header %@, back %@, %lu controls at the trailing edge, chips %@",
              NSStringFromCGRect(header.frame), back ? @"found" : @"not found", (unsigned long)trailing,
              childNamed(header, @"YourLibraryHeaderContentFiltersView") ? @"Spotify's" : @"not found");
    }
}

%hook _TtC28YourLibrary_YourLibraryXImpl15YourLibraryView
- (void)layoutSubviews {
    %orig;
    layoutRoot((UIView *)self);
}
%end

%hook _TtC22YourLibrary_FolderImpl10FolderView
- (void)layoutSubviews {
    %orig;
    layoutFolder((UIView *)self);
}
%end

%ctor {
    if (!SGRedesignedUI()) return;
    %init;
    SGRequireClasses(@[
        @"_TtC28YourLibrary_YourLibraryXImpl15YourLibraryView",
        @"_TtC22YourLibrary_FolderImpl10FolderView",
        @"_TtC21YourLibrary_CommonKit35YourLibraryHeaderContentFiltersView",
        @"_TtC29ListeningActivity_ElementsKit21AdaptiveFaceContainer",
    ]);
}
