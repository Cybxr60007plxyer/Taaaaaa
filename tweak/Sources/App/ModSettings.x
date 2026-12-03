#import <objc/runtime.h>
#import <QuartzCore/QuartzCore.h>
#import <Metal/Metal.h>
#import <UIKit/UIKit.h>
#import "Core/SGCore.h"
#import "Settings/SGPage.h"
#import "Settings/SGPageStyle.h"
#import "Settings/SGModPage.h"
#import "Settings/SGGlowSwitch.h"
#import "Native/Home/Home.h"
#import "Shared/AdBlock/AdBlock.h"
#import "Shared/Player/PlayerSettings.h"
#import "Redesigned/Album/Album.h"
#import "Redesigned/Artist/Artist.h"
#import "Redesigned/Lyrics/Sing.h"
#import "Shared/Sing/SGSingModel.h"
#import "Shared/Flags/Flags.h"
#import "Shared/AudioEffects/AudioEffectsPage.h"
#import "Shared/LiveActivity/LiveActivity.h"
#import "Shared/HeadGestures/HeadGestures.h"
#import "Shared/Haptics/Haptics.h"
#import "Shared/Downloads/Downloads.h"
#import "Shared/ListeningStats/ListeningStats.h"
#import "Shared/LosslessSoulseek/LosslessSoulseek.h"
#import "App/About/About.h"
#import "Pages.h"
#import "Shared/AutoMix/AutoMix.h"

static const CGFloat kRowHeight = 56;
static const CGFloat kDrawerRowHeight = 48;
static char kInsetKey, kRowKey, kVisualizerLayerKey, kActivityDrawerRowKey;

#define SGKeyHideDiscordBanner @"spotifyglass.hide.discordBanner"

#define SGKeyVisualizerStyle @"spotifyglass.taurus.visualizer.style"
#define SGKeyVisualizerSensitivity @"spotifyglass.taurus.visualizer.sensitivity"
#define SGKeyVisualizerSmoothness @"spotifyglass.taurus.visualizer.smoothness"
#define SGVisDidChangeNotification @"com.spotifyglass.taurus.visualizer.didChange"

static NSString *SGCurrentVisualizerStyle(void) {
    NSString *style = [NSUserDefaults.standardUserDefaults stringForKey:SGKeyVisualizerStyle];
    return style.length > 0 ? style : @"Fluid Hills";
}

static void SGSetVisualizerStyle(NSString *style) {
    NSString *clean = style.length > 0 ? style : @"Fluid Hills";
    [NSUserDefaults.standardUserDefaults setObject:clean forKey:SGKeyVisualizerStyle];
    [NSNotificationCenter.defaultCenter postNotificationName:SGVisDidChangeNotification object:clean];
}

static float SGCurrentVisualizerSensitivity(void) {
    id val = [NSUserDefaults.standardUserDefaults objectForKey:SGKeyVisualizerSensitivity];
    return val ? [val floatValue] : 1.0f;
}

static void SGSetVisualizerSensitivity(float val) {
    float clamped = MAX(0.2f, MIN(2.5f, val));
    [NSUserDefaults.standardUserDefaults setFloat:clamped forKey:SGKeyVisualizerSensitivity];
    [NSNotificationCenter.defaultCenter postNotificationName:SGVisDidChangeNotification object:nil];
}

static float SGCurrentVisualizerSmoothness(void) {
    id val = [NSUserDefaults.standardUserDefaults objectForKey:SGKeyVisualizerSmoothness];
    return val ? [val floatValue] : 0.65f;
}

static void SGSetVisualizerSmoothness(float val) {
    float clamped = MAX(0.05f, MIN(0.98f, val));
    [NSUserDefaults.standardUserDefaults setFloat:clamped forKey:SGKeyVisualizerSmoothness];
    [NSNotificationCenter.defaultCenter postNotificationName:SGVisDidChangeNotification object:nil];
}

static NSString *sg_currentSidebarBadgeText(void) {
    NSString *text = [NSUserDefaults.standardUserDefaults stringForKey:SGKeySidebarBadgeText];
    return text.length ? text : @"Taurus 2";
}

static void sg_applyBadgeTextInView(UIView *view) {
    if (!view) return;
    NSString *badge = sg_currentSidebarBadgeText();
    if ([view isKindOfClass:UILabel.class]) {
        UILabel *label = (UILabel *)view;
        if ([label.text isEqualToString:@"Spotify Free"]) {
            label.text = badge;
        }
        if (label.attributedText && [label.attributedText.string isEqualToString:@"Spotify Free"]) {
            NSMutableAttributedString *updated = [label.attributedText mutableCopy];
            [updated.mutableString replaceOccurrencesOfString:@"Spotify Free"
                                                 withString:badge
                                                    options:0
                                                      range:NSMakeRange(0, updated.length)];
            label.attributedText = updated;
        }
    } else if ([view isKindOfClass:UIButton.class]) {
        UIButton *btn = (UIButton *)view;
        NSString *currentTitle = [btn titleForState:UIControlStateNormal];
        if ([currentTitle isEqualToString:@"Spotify Free"]) {
            [btn setTitle:badge forState:UIControlStateNormal];
        }
        NSAttributedString *attr = [btn attributedTitleForState:UIControlStateNormal];
        if (attr && [attr.string isEqualToString:@"Spotify Free"]) {
            NSMutableAttributedString *updated = [attr mutableCopy];
            [updated.mutableString replaceOccurrencesOfString:@"Spotify Free"
                                                 withString:badge
                                                    options:0
                                                      range:NSMakeRange(0, updated.length)];
            [btn setAttributedTitle:updated forState:UIControlStateNormal];
        }
    }
    for (UIView *sub in view.subviews) {
        sg_applyBadgeTextInView(sub);
    }
}

static void sg_refreshAllWindowsBadgeText(void) {
    for (UIWindowScene *scene in UIApplication.sharedApplication.connectedScenes) {
        if (![scene isKindOfClass:UIWindowScene.class]) continue;
        for (UIWindow *window in scene.windows) {
            sg_applyBadgeTextInView(window);
        }
    }
}

static void sg_styleRowIconView(UIView *view, UIColor *badgeColor) {
    if (!view) return;
    if ([view isKindOfClass:UIImageView.class] && badgeColor) {
        UIImageView *iv = (UIImageView *)view;
        iv.tintColor = UIColor.whiteColor;
        iv.backgroundColor = badgeColor;
        iv.layer.cornerRadius = 7.0;
        iv.clipsToBounds = YES;
    }
    for (UIView *sub in view.subviews) {
        sg_styleRowIconView(sub, badgeColor);
    }
}

static SGModRow *coloredPageRow(NSString *title, NSString *symbol, UIColor *badgeColor, UIViewController *(^page)(void)) {
    SGModRow *row = SGWithSymbol(SGPageRow(title, page), symbol);
    if (badgeColor) {
        row.color = badgeColor;
    }
    return row;
}

static const double kRainbowSpinSeconds = 4;

static UIColor *SGRainbowTextColor(CGFloat width, CGFloat height, double phase) {
    width = MAX(1, width);
    height = MAX(1, height);
    NSArray<UIColor *> *stops = SGGlowRainbowColors();
    NSUInteger count = stops.count;
    if (count < 2) return UIColor.whiteColor;
    NSMutableArray *colors = [NSMutableArray arrayWithCapacity:count];
    for (UIColor *stop in stops) [colors addObject:(id)stop.CGColor];
    CGFloat *locations = malloc(sizeof(CGFloat) * count);
    for (NSUInteger i = 0; i < count; i++) locations[i] = (CGFloat)i / (CGFloat)(count - 1);
    CGFloat offset = (CGFloat)phase * width;
    UIGraphicsImageRenderer *renderer = [[UIGraphicsImageRenderer alloc] initWithSize:CGSizeMake(width, height)];
    UIImage *image = [renderer imageWithActions:^(UIGraphicsImageRendererContext *context) {
        CGColorSpaceRef space = CGColorSpaceCreateDeviceRGB();
        CGGradientRef gradient = CGGradientCreateWithColors(space, (__bridge CFArrayRef)colors, locations);
        CGContextDrawLinearGradient(context.CGContext, gradient, CGPointMake(-offset, 0), CGPointMake(width - offset, 0), 0);
        CGContextDrawLinearGradient(context.CGContext, gradient, CGPointMake(width - offset, 0), CGPointMake(2 * width - offset, 0), 0);
        CGGradientRelease(gradient);
        CGColorSpaceRelease(space);
    }];
    free(locations);
    return [UIColor colorWithPatternImage:image];
}

#pragma mark - Visualizer & Shader Overlay + Style Picker

@interface SGTaurusVisualizerLayer : CALayer
@property (nonatomic, copy) NSString *styleName;
@property (nonatomic, assign) float sensitivity;
@property (nonatomic, assign) float smoothness;
@property (nonatomic, assign) CGFloat phase;
- (void)syncPreferences;
- (void)stepFrame:(CFTimeInterval)dt;
@end

@implementation SGTaurusVisualizerLayer {
    CGFloat _levels[16];
}

- (instancetype)init {
    if (!(self = [super init])) return nil;
    [self syncPreferences];
    for (int i = 0; i < 16; i++) {
        _levels[i] = 0.35 + 0.35 * sin(i * 0.6);
    }
    self.needsDisplayOnBoundsChange = YES;
    return self;
}

- (void)syncPreferences {
    _styleName = SGCurrentVisualizerStyle();
    _sensitivity = SGCurrentVisualizerSensitivity();
    _smoothness = SGCurrentVisualizerSmoothness();
    [self setNeedsDisplay];
}

- (void)stepFrame:(CFTimeInterval)dt {
    _styleName = SGCurrentVisualizerStyle();
    _sensitivity = SGCurrentVisualizerSensitivity();
    _smoothness = SGCurrentVisualizerSmoothness();
    _phase += dt * (1.45 + _sensitivity * 0.7);
    if (_phase > 10000.0) _phase = fmod(_phase, 2.0 * M_PI);

    CGFloat decay = MAX(0.05, MIN(0.92, _smoothness));
    for (int i = 0; i < 16; i++) {
        CGFloat wave = 0.5 + 0.5 * sin(_phase * (0.9 + i * 0.19) + i * 0.6);
        CGFloat target = MIN(1.0, wave * (0.55 + 0.55 * _sensitivity));
        _levels[i] = _levels[i] * decay + target * (1.0 - decay);
    }
    [self setNeedsDisplay];
}

- (void)drawInContext:(CGContextRef)ctx {
    CGRect b = self.bounds;
    if (CGRectIsEmpty(b)) return;
    CGContextSetShouldAntialias(ctx, true);

    UIColor *accent = SGGreen() ?: [UIColor systemGreenColor];
    CGFloat r = 0, g = 0, bl = 0, a = 0;
    [accent getRed:&r green:&g blue:&bl alpha:&a];
    if (r + g + bl < 0.05) {
        r = 0.12; g = 0.84; bl = 0.38;
    }

    if ([_styleName isEqualToString:@"Bars Shader"]) {
        int bars = 16;
        CGFloat gap = 4.0;
        CGFloat barW = MAX(4.0, (b.size.width - gap * (bars + 1)) / bars);
        for (int i = 0; i < bars; i++) {
            CGFloat h = MAX(10.0, (b.size.height * 0.72) * _levels[i]);
            CGFloat x = gap + i * (barW + gap);
            CGFloat y = b.size.height - h - 8.0;
            UIBezierPath *pill = [UIBezierPath bezierPathWithRoundedRect:CGRectMake(x, y, barW, h) cornerRadius:barW * 0.5];
            CGContextSetFillColorWithColor(ctx, [UIColor colorWithRed:r green:g blue:bl alpha:0.78].CGColor);
            CGContextAddPath(ctx, pill.CGPath);
            CGContextFillPath(ctx);
        }
    } else if ([_styleName isEqualToString:@"Halo Shader"]) {
        CGPoint center = CGPointMake(CGRectGetMidX(b), CGRectGetMidY(b));
        CGFloat baseRadius = MIN(b.size.width, b.size.height) * 0.20;
        for (int ring = 0; ring < 3; ring++) {
            CGFloat pulse = _levels[(ring * 4) % 16] * 16.0;
            CGFloat rad = baseRadius + ring * 15.0 + pulse;
            CGRect circleRect = CGRectMake(center.x - rad, center.y - rad, rad * 2.0, rad * 2.0);
            CGContextSetStrokeColorWithColor(ctx, [UIColor colorWithRed:r green:g blue:bl alpha:0.78 - ring * 0.18].CGColor);
            CGContextSetLineWidth(ctx, 3.2 - ring * 0.6);
            CGContextStrokeEllipseInRect(ctx, circleRect);
        }
    } else if ([_styleName isEqualToString:@"Spectrum Wave"]) {
        CGContextBeginPath(ctx);
        CGFloat baseY = b.size.height * 0.72;
        CGContextMoveToPoint(ctx, 0, b.size.height);
        for (int i = 0; i <= 15; i++) {
            CGFloat x = (b.size.width / 15.0) * i;
            CGFloat y = baseY - (_levels[i] * b.size.height * 0.42);
            CGContextAddLineToPoint(ctx, x, y);
        }
        CGContextAddLineToPoint(ctx, b.size.width, b.size.height);
        CGContextClosePath(ctx);
        CGContextSetFillColorWithColor(ctx, [UIColor colorWithRed:r green:g blue:bl alpha:0.55].CGColor);
        CGContextFillPath(ctx);
    } else {
        CGContextBeginPath(ctx);
        CGFloat midY = b.size.height * 0.76;
        CGContextMoveToPoint(ctx, 0, b.size.height);
        int steps = 28;
        for (int i = 0; i <= steps; i++) {
            CGFloat frac = (CGFloat)i / (CGFloat)steps;
            CGFloat x = frac * b.size.width;
            CGFloat amp = _levels[i % 16] * 26.0;
            CGFloat y = midY - amp * sin(frac * M_PI * 2.0 + _phase);
            CGContextAddLineToPoint(ctx, x, y);
        }
        CGContextAddLineToPoint(ctx, b.size.width, b.size.height);
        CGContextClosePath(ctx);
        CGContextSetFillColorWithColor(ctx, [UIColor colorWithRed:r green:g blue:bl alpha:0.58].CGColor);
        CGContextFillPath(ctx);
    }
}
@end

@interface SGVisualizerStylePickerController : UITableViewController
@end

@implementation SGVisualizerStylePickerController {
    NSArray<NSString *> *_styles;
}

- (instancetype)init {
    if (!(self = [super initWithStyle:UITableViewStyleInsetGrouped])) return nil;
    self.title = @"Visualizer style";
    _styles = @[ @"Fluid Hills", @"Bars Shader", @"Halo Shader", @"Spectrum Wave" ];
    return self;
}

- (void)viewDidLoad {
    [super viewDidLoad];
    self.overrideUserInterfaceStyle = UIUserInterfaceStyleDark;
    self.tableView.backgroundColor = SGPageBackground();
}

- (NSInteger)numberOfSectionsInTableView:(UITableView *)tableView {
    return 2;
}

- (NSInteger)tableView:(UITableView *)tableView numberOfRowsInSection:(NSInteger)section {
    return section == 0 ? (NSInteger)_styles.count : 2;
}

- (NSString *)tableView:(UITableView *)tableView titleForHeaderInSection:(NSInteger)section {
    return section == 0 ? @"Visualizer & shader style" : @"Shader response";
}

- (NSString *)tableView:(UITableView *)tableView titleForFooterInSection:(NSInteger)section {
    if (section == 0) {
        return @"Bars and Halo shaders use lightweight CoreAnimation layers so they stay responsive.";
    }
    return @"Adjust reactivity and smoothing for the active visualizer shader.";
}

- (UITableViewCell *)tableView:(UITableView *)tableView cellForRowAtIndexPath:(NSIndexPath *)indexPath {
    UITableViewCell *cell = [tableView dequeueReusableCellWithIdentifier:@"SGVisStyleCell"];
    if (!cell) {
        cell = [[UITableViewCell alloc] initWithStyle:UITableViewCellStyleValue1 reuseIdentifier:@"SGVisStyleCell"];
    }
    cell.backgroundColor = UIColor.secondarySystemGroupedBackgroundColor;
    cell.textLabel.textColor = UIColor.whiteColor;
    cell.detailTextLabel.textColor = UIColor.secondaryLabelColor;
    cell.accessoryView = nil;

    if (indexPath.section == 0) {
        NSString *style = _styles[indexPath.row];
        cell.textLabel.text = style;
        BOOL selected = [SGCurrentVisualizerStyle() isEqualToString:style];
        cell.accessoryType = selected ? UITableViewCellAccessoryCheckmark : UITableViewCellAccessoryNone;
        cell.tintColor = SGGreen() ?: UIColor.systemGreenColor;
    } else if (indexPath.row == 0) {
        cell.textLabel.text = @"Sensitivity";
        cell.accessoryType = UITableViewCellAccessoryNone;
        UISlider *slider = [[UISlider alloc] initWithFrame:CGRectMake(0, 0, 120, 28)];
        slider.minimumValue = 0.2f;
        slider.maximumValue = 2.5f;
        slider.value = SGCurrentVisualizerSensitivity();
        slider.tintColor = SGGreen() ?: UIColor.systemGreenColor;
        [slider addTarget:self action:@selector(sensitivityChanged:) forControlEvents:UIControlEventValueChanged];
        cell.accessoryView = slider;
        cell.detailTextLabel.text = [NSString stringWithFormat:@"%.1fx", SGCurrentVisualizerSensitivity()];
    } else {
        cell.textLabel.text = @"Smoothness";
        cell.accessoryType = UITableViewCellAccessoryNone;
        UISlider *slider = [[UISlider alloc] initWithFrame:CGRectMake(0, 0, 120, 28)];
        slider.minimumValue = 0.05f;
        slider.maximumValue = 0.98f;
        slider.value = SGCurrentVisualizerSmoothness();
        slider.tintColor = SGGreen() ?: UIColor.systemGreenColor;
        [slider addTarget:self action:@selector(smoothnessChanged:) forControlEvents:UIControlEventValueChanged];
        cell.accessoryView = slider;
        cell.detailTextLabel.text = [NSString stringWithFormat:@"%d%%", (int)llround(SGCurrentVisualizerSmoothness() * 100.0)];
    }
    return cell;
}

- (void)tableView:(UITableView *)tableView didSelectRowAtIndexPath:(NSIndexPath *)indexPath {
    [tableView deselectRowAtIndexPath:indexPath animated:YES];
    if (indexPath.section == 0) {
        SGSetVisualizerStyle(_styles[indexPath.row]);
        [tableView reloadSections:[NSIndexSet indexSetWithIndex:0] withRowAnimation:UITableViewRowAnimationNone];
    }
}

- (void)sensitivityChanged:(UISlider *)sender {
    SGSetVisualizerSensitivity(sender.value);
    [self.tableView reloadRowsAtIndexPaths:@[[NSIndexPath indexPathForRow:0 inSection:1]] withRowAnimation:UITableViewRowAnimationNone];
}

- (void)smoothnessChanged:(UISlider *)sender {
    SGSetVisualizerSmoothness(sender.value);
    [self.tableView reloadRowsAtIndexPaths:@[[NSIndexPath indexPathForRow:1 inSection:1]] withRowAnimation:UITableViewRowAnimationNone];
}
@end

static NSHashTable<SGTaurusVisualizerLayer *> *sg_activeVisLayers;

@interface SGTaurusVisDriver : NSObject
+ (instancetype)shared;
- (void)tick:(CADisplayLink *)link;
@end

@implementation SGTaurusVisDriver {
    CADisplayLink *_link;
    CFTimeInterval _last;
}

+ (instancetype)shared {
    static SGTaurusVisDriver *d;
    static dispatch_once_t once;
    dispatch_once(&once, ^{ d = [SGTaurusVisDriver new]; });
    return d;
}

- (instancetype)init {
    if (!(self = [super init])) return nil;
    _link = [CADisplayLink displayLinkWithTarget:self selector:@selector(tick:)];
    _link.preferredFrameRateRange = CAFrameRateRangeMake(24, 30, 30);
    [_link addToRunLoop:NSRunLoop.mainRunLoop forMode:NSRunLoopCommonModes];
    return self;
}

- (void)tick:(CADisplayLink *)link {
    CFTimeInterval dt = _last > 0 ? MIN(link.timestamp - _last, 0.1) : (1.0 / 30.0);
    _last = link.timestamp;
    for (SGTaurusVisualizerLayer *layer in sg_activeVisLayers.allObjects) {
        if (layer.superlayer) {
            [layer stepFrame:dt];
        } else {
            [sg_activeVisLayers removeObject:layer];
        }
    }
}
@end

static void sg_attachVisualizerToView(UIView *view) {
    if (!view || view.bounds.size.width < 120 || view.bounds.size.height < 60) return;
    [SGTaurusVisDriver shared];
    if (!sg_activeVisLayers) {
        sg_activeVisLayers = [NSHashTable weakObjectsHashTable];
    }
    SGTaurusVisualizerLayer *existing = objc_getAssociatedObject(view, &kVisualizerLayerKey);
    if (existing && existing.superlayer == view.layer) {
        existing.frame = view.bounds;
        [sg_activeVisLayers addObject:existing];
        return;
    }
    SGTaurusVisualizerLayer *layer = [SGTaurusVisualizerLayer layer];
    layer.frame = view.bounds;
    layer.contentsScale = UIScreen.mainScreen.scale;
    [view.layer insertSublayer:layer atIndex:0];
    objc_setAssociatedObject(view, &kVisualizerLayerKey, layer, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    [sg_activeVisLayers addObject:layer];
}

#pragma mark - Taurus Settings Page (New Main UI + Visualizer)

@interface SGTaurusSettingsPage : SGModPage
- (instancetype)initWithSections:(NSArray<SGModSection *> *)sections;
@end

@implementation SGTaurusSettingsPage {
    UIView *_masthead;
    UILabel *_mastheadTitle, *_mastheadByline, *_compactTitle;
    BOOL _compactTitleVisible;
    CADisplayLink *_rainbowLink;
    CFTimeInterval _rainbowLast;
    double _rainbowPhase;
}

- (instancetype)initWithSections:(NSArray<SGModSection *> *)sections {
    return [super initWithTitle:@"taurus" intro:nil sections:sections footer:@"Contributor: @Pulse-Ice (EeveeImmersive)\nBug fixes: @darkit"];
}

- (void)viewDidLoad {
    [super viewDidLoad];
    UIBarButtonItem *backBtn = [[UIBarButtonItem alloc] initWithImage:[UIImage systemImageNamed:@"chevron.left"]
                                                                style:UIBarButtonItemStylePlain
                                                               target:self
                                                               action:@selector(sg_exitPage)];
    backBtn.tintColor = UIColor.whiteColor;
    self.navigationItem.leftBarButtonItem = backBtn;

    _masthead = [[UIView alloc] initWithFrame:CGRectMake(0, 0, self.tableView.bounds.size.width, 132)];
    _masthead.backgroundColor = UIColor.blackColor;
    _masthead.clipsToBounds = YES;
    _masthead.overrideUserInterfaceStyle = UIUserInterfaceStyleDark;
    _mastheadTitle = [UILabel new];
    _mastheadTitle.text = @"taurus";
    _mastheadTitle.font = [UIFont systemFontOfSize:36 weight:UIFontWeightBold];
    _mastheadTitle.textAlignment = NSTextAlignmentRight;
    [_mastheadTitle sizeToFit];
    _mastheadTitle.textColor = SGRainbowTextColor(_mastheadTitle.bounds.size.width, _mastheadTitle.bounds.size.height, 0);
    _mastheadByline = [UILabel new];
    _mastheadByline.font = [UIFont systemFontOfSize:15 weight:UIFontWeightMedium];
    _mastheadByline.textColor = [UIColor colorWithWhite:1 alpha:0.82];
    _mastheadByline.textAlignment = NSTextAlignmentRight;
    [_masthead addSubview:_mastheadTitle];
    [_masthead addSubview:_mastheadByline];
    sg_attachVisualizerToView(_masthead);
    self.tableView.tableHeaderView = _masthead;

    _compactTitle = [UILabel new];
    _compactTitle.text = @"taurus";
    _compactTitle.font = [UIFont systemFontOfSize:17 weight:UIFontWeightSemibold];
    [_compactTitle sizeToFit];
    _compactTitle.textColor = SGRainbowTextColor(_compactTitle.bounds.size.width, _compactTitle.bounds.size.height, 0);
    _compactTitle.alpha = 0;
    _compactTitle.isAccessibilityElement = YES;
    _compactTitle.accessibilityElementsHidden = YES;
    self.navigationItem.titleView = _compactTitle;

    [NSNotificationCenter.defaultCenter addObserver:self
                                             selector:@selector(sg_visualizerUpdated:)
                                                 name:SGVisDidChangeNotification
                                               object:nil];
    [NSNotificationCenter.defaultCenter addObserver:self
                                             selector:@selector(sg_badgeUpdated:)
                                                 name:SGSidebarBadgeTextDidChangeNotification
                                               object:nil];
}

- (void)sg_exitPage {
    if (self.navigationController && self.navigationController.viewControllers.firstObject != self) {
        [self.navigationController popViewControllerAnimated:YES];
    } else if (self.presentingViewController) {
        [self dismissViewControllerAnimated:YES completion:nil];
    }
}

- (void)dealloc {
    [NSNotificationCenter.defaultCenter removeObserver:self];
}

- (void)sg_visualizerUpdated:(NSNotification *)note {
    SGTaurusVisualizerLayer *layer = objc_getAssociatedObject(_masthead ?: self.view, &kVisualizerLayerKey);
    if (layer) {
        [layer syncPreferences];
    }
}

- (void)sg_badgeUpdated:(NSNotification *)note {
    sg_refreshAllWindowsBadgeText();
}

- (void)viewWillAppear:(BOOL)animated {
    [super viewWillAppear:animated];
    NSArray<NSString *> *bylines = @[
        @"by Arnaupq, Samj and Natasha",
        @"by natasha, samj, and arnaupq.",
        @"by natasha, arnaupq, and samj.",
        @"by samj, natasha, and arnaupq.",
        @"by samj, arnaupq, and natasha.",
        @"by arnaupq, natasha, and samj.",
        @"by arnaupq, samj, and natasha.",
    ];
    _mastheadByline.text = bylines[arc4random_uniform((uint32_t)bylines.count)];
    [self startRainbow];
}

- (void)viewDidDisappear:(BOOL)animated {
    [super viewDidDisappear:animated];
    [self stopRainbow];
}

- (void)startRainbow {
    if (_rainbowLink) return;
    _rainbowLink = [CADisplayLink displayLinkWithTarget:self selector:@selector(rainbowTick:)];
    _rainbowLink.preferredFrameRateRange = CAFrameRateRangeMake(24, 30, 30);
    [_rainbowLink addToRunLoop:NSRunLoop.mainRunLoop forMode:NSRunLoopCommonModes];
}

- (void)stopRainbow {
    [_rainbowLink invalidate];
    _rainbowLink = nil;
    _rainbowLast = 0;
}

- (void)rainbowTick:(CADisplayLink *)link {
    CFTimeInterval step = _rainbowLast > 0 ? MIN(link.timestamp - _rainbowLast, 0.1) : 0;
    _rainbowLast = link.timestamp;
    _rainbowPhase += step / kRainbowSpinSeconds;
    _rainbowPhase -= floor(_rainbowPhase);
    [self applyRainbow];
}

- (void)applyRainbow {
    CGSize compact = _compactTitle.bounds.size;
    if (_compactTitleVisible) {
        if (compact.width >= 1) _compactTitle.textColor = SGRainbowTextColor(compact.width, compact.height, _rainbowPhase);
        return;
    }
    CGSize title = _mastheadTitle.bounds.size;
    if (title.width >= 1) _mastheadTitle.textColor = SGRainbowTextColor(title.width, title.height, _rainbowPhase);
}

- (void)viewDidLayoutSubviews {
    [super viewDidLayoutSubviews];
    CGFloat width = self.tableView.bounds.size.width;
    if (width > 0) {
        BOOL sizeChanged = _masthead.bounds.size.width != width || _masthead.bounds.size.height != 132;
        _masthead.frame = CGRectMake(0, 0, width, 132);
        if (sizeChanged || self.tableView.tableHeaderView != _masthead) self.tableView.tableHeaderView = _masthead;
        _masthead.backgroundColor = UIColor.blackColor;
        _masthead.clipsToBounds = YES;
        _mastheadByline.textColor = UIColor.whiteColor;
        CGSize title = _mastheadTitle.bounds.size;
        _mastheadTitle.frame = CGRectMake(MAX(16, width - 16 - title.width), 24 + (48 - title.height) / 2, title.width, title.height);
        _mastheadByline.frame = CGRectMake(16, 72, MAX(0, width - 32), 24);
        sg_attachVisualizerToView(_masthead);
        SGTaurusVisualizerLayer *layer = objc_getAssociatedObject(_masthead, &kVisualizerLayerKey);
        if (layer) {
            layer.frame = _masthead.bounds;
            [layer stepFrame:1.0 / 30.0];
        }
    }
    for (UIView *cell in self.tableView.visibleCells) {
        sg_styleRowIconView(cell, nil);
    }
    sg_applyBadgeTextInView(self.view);
    [self updateCompactTitleForScrollView:self.tableView];
}

- (void)scrollViewDidScroll:(UIScrollView *)scrollView {
    [self updateCompactTitleForScrollView:scrollView];
}

- (void)updateCompactTitleForScrollView:(UIScrollView *)scrollView {
    CGFloat scrolled = scrollView.contentOffset.y + scrollView.adjustedContentInset.top;
    BOOL show = scrolled >= CGRectGetHeight(_masthead.bounds);
    if (show == _compactTitleVisible) return;
    _compactTitleVisible = show;
    if (show) {
        _compactTitle.accessibilityElementsHidden = NO;
        [UIView animateWithDuration:0.18 animations:^{ self->_compactTitle.alpha = 1; }];
    } else {
        _compactTitle.accessibilityElementsHidden = YES;
        [UIView animateWithDuration:0.18 animations:^{ self->_compactTitle.alpha = 0; }];
    }
}

@end

static UIViewController *miscSettingsPage(void) {
    SGModRow *hideSigning = SGHideRow(@"Hide the lock screen alert", @"Hide the notice that this build cannot be opened from the lock screen", SGKeyHideSigningWarning);
    SGModRow *hideDiscord = SGHideRow(@"Hide the Discord banner", @"Hide the row here that advertises the Discord server", SGKeyHideDiscordBanner);
    SGModSection *banners = SGSection(nil, @[
        SGWithSymbol(hideSigning, @"lock.slash"),
        SGWithSymbol(hideDiscord, @"bubble.left.and.bubble.right"),
    ]);
    return [[SGModPage alloc] initWithTitle:@"Misc" intro:SGRestartNote sections:@[banners] footer:nil];
}

static UIViewController *modSettingsPage(void) {
    SGCheckForUpdate();
    NSMutableArray<SGModSection *> *sections = [NSMutableArray array];

    UIColor *purple = [UIColor colorWithRed:0.46 green:0.25 blue:0.95 alpha:1];
    UIColor *blue = [UIColor colorWithRed:0.12 green:0.48 blue:0.96 alpha:1];
    UIColor *orange = [UIColor colorWithRed:0.88 green:0.36 blue:0.10 alpha:1];
    UIColor *red = [UIColor colorWithRed:0.86 green:0.16 blue:0.26 alpha:1];
    UIColor *amber = [UIColor colorWithRed:0.74 green:0.45 blue:0.08 alpha:1];
    UIColor *green = [UIColor colorWithRed:0.10 green:0.65 blue:0.32 alpha:1];
    UIColor *teal = [UIColor colorWithRed:0.09 green:0.56 blue:0.62 alpha:1];
    UIColor *magenta = [UIColor colorWithRed:0.76 green:0.16 blue:0.46 alpha:1];
    UIColor *gold = [UIColor colorWithRed:0.72 green:0.52 blue:0.06 alpha:1];
    UIColor *indigo = [UIColor colorWithRed:0.20 green:0.36 blue:0.92 alpha:1];
    UIColor *brown = [UIColor colorWithRed:0.56 green:0.28 blue:0.10 alpha:1];

    SGModRow *redesignedUI = SGOptionRow(@"Redesigned UI", nil, SGKeyRedesign);
    redesignedUI.symbol = @"sparkles";
    redesignedUI.glows = YES;
    redesignedUI.color = purple;
    redesignedUI.info = SGRedesignedUIInfo;
    redesignedUI.changed = ^(BOOL on) {
        SGSetRedesignedUI(on);
    };

    NSMutableArray<SGModRow *> *topUiRows = [NSMutableArray array];
    if (SGRedesignAvailable()) {
        [topUiRows addObject:redesignedUI];
    }
    [topUiRows addObjectsFromArray:@[
        coloredPageRow(@"Appearance", @"paintpalette", purple, ^UIViewController *{ return SGAppearanceSettingsPage(); }),
        coloredPageRow(@"Tab bar", @"dock.rectangle", blue, ^UIViewController *{ return SGNavbarPage(); }),
    ]];
    [sections addObject:SGNotedSection(nil, topUiRows, @"Changes apply after you restart Spotify.")];

    SGModRow *visualizerStyle = coloredPageRow(@"Visualizer style", @"sparkles", teal, ^UIViewController *{
        return [[SGVisualizerStylePickerController alloc] init];
    });
    visualizerStyle.value = ^NSString *{ return SGCurrentVisualizerStyle(); };
    visualizerStyle.refreshOn = SGVisDidChangeNotification;

    NSMutableArray<SGModRow *> *mainPages = [NSMutableArray arrayWithArray:@[
        coloredPageRow(@"Home", @"house", orange, ^UIViewController *{ return SGHomeSettingsPage(); }),
        coloredPageRow(@"Player", @"play.circle", red, ^UIViewController *{ return SGPlayerSettingsPage(); }),
        visualizerStyle,
        coloredPageRow(@"Lyrics", @"quote.bubble", amber, ^UIViewController *{ return SGLyricsSettingsPage(); }),
    ]];
    if (SGRedesignedUIStored()) {
        [mainPages addObject:coloredPageRow(@"Albums", @"square.stack", green, ^UIViewController *{ return SGRAlbumSettingsPage(); })];
        [mainPages addObject:coloredPageRow(@"Artists", @"person.2", teal, ^UIViewController *{ return SGRArtistSettingsPage(); })];
    }
    [sections addObject:SGSection(nil, mainPages)];

    SGModRow *downloads = coloredPageRow(@"Downloads", @"arrow.down.circle", orange, ^UIViewController *{ return SGDownloadsSettingsPage(); });
    downloads.value = ^NSString *{ return SGDownloadsRowSummary(); };
    downloads.refreshOn = SGDownloadsDidChangeNotification;

    SGModRow *audioEffects = coloredPageRow(@"Audio effects", @"slider.vertical.3", red, ^UIViewController *{ return SGDSPSettingsPage(); });
    audioEffects.value = ^NSString *{ return SGDSPSummary(); };

    SGModRow *autoMix = coloredPageRow(@"AutoMix", @"waveform.path", magenta, ^UIViewController *{ return SGAutoMixSettingsPage(); });
    autoMix.value = ^NSString *{ return SGFlag(SGKeyAutoMix, NO) ? SGAutoMixStatus() : @"Off"; };
    autoMix.refreshOn = SGAutoMixStatusDidChangeNotification;

    SGModRow *losslessSoulseek = coloredPageRow(@"Lossless & Soulseek", @"waveform.path.ecg", indigo, ^UIViewController *{ return SGLosslessSoulseekPage(); });
    losslessSoulseek.value = ^NSString *{ return [[SGLosslessSoulseekManager sharedManager] menuSummaryText]; };
    losslessSoulseek.refreshOn = SGLosslessSoulseekDidUpdateNotification;

    SGModRow *ambient = coloredPageRow(@"Ambient", @"sparkles.tv", purple, ^UIViewController *{
        return [[SGModPage alloc] initWithTitle:@"Ambient" intro:nil sections:@[] footer:nil];
    });

    NSMutableArray<SGModRow *> *mediaRows = [NSMutableArray arrayWithArray:@[
        downloads,
        audioEffects,
        autoMix,
    ]];
    if (@available(iOS 17.0, *)) {
        SGModRow *liveActivity = coloredPageRow(@"Live Activity", @"platter.filled.top.iphone", gold, ^UIViewController *{ return SGLiveActivitySettingsPage(); });
        liveActivity.value = ^NSString *{ return SGLiveActivitySummary(); };
        [mediaRows addObject:liveActivity];
    }
    [mediaRows addObjectsFromArray:@[
        coloredPageRow(@"AirPods gestures", @"airpods.pro", teal, ^UIViewController *{ return SGHeadGesturesSettingsPage(); }),
        coloredPageRow(@"Listening stats", @"chart.bar", indigo, ^UIViewController *{ return SGListeningStatsPage(); }),
    ]];
    if (SGRedesignedUIStored()) {
        SGModRow *karaoke = coloredPageRow(@"Karaoke", @"music.mic", purple, ^UIViewController *{ return SGRKaraokeSettingsPage(); });
        karaoke.value = ^NSString *{ return SGRKaraokeSummary(); };
        karaoke.refreshOn = SGSingModelDidChangeNotification;
        [mediaRows addObject:karaoke];
    }
    [mediaRows addObject:ambient];
    [mediaRows addObject:losslessSoulseek];
    [sections addObject:SGSection(nil, mediaRows)];

    [sections addObject:SGSection(nil, @[
        coloredPageRow(@"Lock screen", @"lock.iphone", blue, ^UIViewController *{ return SGLockScreenSettingsPage(); }),
        coloredPageRow(@"Vibrations", @"iphone.radiowaves.left.and.right", green, ^UIViewController *{ return SGVibrationsSettingsPage(); }),
        coloredPageRow(@"Privacy & clutter", @"hand.raised", blue, ^UIViewController *{ return SGAdsSettingsPage(); }),
    ])];

    [sections addObject:SGSection(nil, @[
        coloredPageRow(@"Labs", @"testtube.2", green, ^UIViewController *{ return SGLabsPage(); }),
        coloredPageRow(@"All flags", @"flag", brown, ^UIViewController *{ return SGAllFlagsPage(); }),
        coloredPageRow(@"Misc", @"ellipsis.circle", teal, ^UIViewController *{ return miscSettingsPage(); }),
    ])];

    NSMutableArray<SGModRow *> *bottomRows = [NSMutableArray array];
    SGModRow *update = SGActionRow(@"Taurus update available", @"Tap to view the latest release", ^{
        NSString *url = SGUpdateNewestRelease().url;
        if (url.length) SGOpenURL(url);
    });
    update.symbol = @"arrow.down.circle.fill";
    update.color = SGGreen();
    update.visible = ^BOOL { return SGUpdateVersion() != nil; };
    update.refreshOn = SGUpdateCheckedNotification;
    [bottomRows addObject:update];

    SGModRow *discord = SGLinkRow(@"Join the Discord", @"Release pings, help and previews", SGDiscordURL);
    discord.image = SGDiscordIcon();
    discord.color = SGDiscordColor();
    discord.visible = ^BOOL { return !SGFlag(SGKeyHideDiscordBanner, NO); };
    [bottomRows addObject:discord];

    SGModRow *mod = coloredPageRow(@"Mod", @"info.circle", blue, ^UIViewController *{ return SGAboutPage(); });
    mod.value = ^NSString *{ return @(SG_VERSION); };
    [bottomRows addObject:mod];

    SGModRow *signing = SGSigningWarningRow();
    if (signing) {
        signing.visible = ^BOOL { return !SGFlag(SGKeyHideSigningWarning, NO); };
        [bottomRows addObject:signing];
    }
    [sections addObject:SGSection(nil, bottomRows)];

    return [[SGTaurusSettingsPage alloc] initWithSections:sections];
}

#pragma mark - row in the settings list

@interface SGModSettingsRow : UIControl
@property (nonatomic) BOOL drawer;
@end

@implementation SGModSettingsRow {
    UIImageView *_icon;
    UILabel *_title;
    UIImageView *_chevron;
}

- (instancetype)initWithFrame:(CGRect)frame {
    if (!(self = [super initWithFrame:frame])) return nil;
    _icon = SGSymbolView(@"slider.horizontal.3", 20, UIImageSymbolWeightRegular, 24);
    _title = [UILabel new];
    _title.text = @"taurus settings";
    _title.textColor = UIColor.whiteColor;
    _chevron = SGSymbolView(@"chevron.right", 11, UIImageSymbolWeightSemibold, 12);
    for (UIView *v in @[_icon, _title, _chevron]) [self addSubview:v];
    [self addTarget:self action:@selector(open) forControlEvents:UIControlEventTouchUpInside];
    return self;
}

- (void)layoutSubviews {
    [super layoutSubviews];
    _title.font = SGTitleFont();
    CGFloat width = self.bounds.size.width, height = self.bounds.size.height, lead = self.drawer ? 4 : 0;
    _icon.frame = CGRectMake(12 + lead, (height - 24) / 2, 24, 24);
    _title.frame = CGRectMake(48 + lead, 0, MAX(0, width - 96), height);
    _chevron.frame = CGRectMake(width - 24, (height - 12) / 2, 12, 12);
    _chevron.hidden = self.drawer;
}

- (void)setHighlighted:(BOOL)highlighted {
    [super setHighlighted:highlighted];
    self.alpha = highlighted ? 0.5 : 1;
}

static UINavigationController *navigationIn(UIViewController *page) {
    if ([page isKindOfClass:UINavigationController.class]) return (UINavigationController *)page;
    for (UIViewController *child in page.childViewControllers) {
        UINavigationController *found = navigationIn(child);
        if (found) return found;
    }
    return nil;
}

- (void)open {
    UIViewController *owner = nil;
    for (UIResponder *r = self; r && !owner; r = r.nextResponder) {
        if ([r isKindOfClass:UIViewController.class]) owner = (UIViewController *)r;
    }
    UIViewController *presenting = self.drawer ? owner.presentingViewController : nil;
    if (presenting) {
        [presenting dismissViewControllerAnimated:YES completion:^{
            SGShowPage(navigationIn(presenting).topViewController ?: presenting, modSettingsPage());
        }];
        return;
    }
    SGShowPage(owner, modSettingsPage());
}
@end

void SGOpenModSettings(UIView *source) {
    UIViewController *owner = nil;
    for (UIResponder *r = source; r && !owner; r = r.nextResponder) {
        if ([r isKindOfClass:UIViewController.class]) owner = (UIViewController *)r;
    }
    UINavigationController *nav = nil;
    for (UIViewController *page = owner; page && !nav; page = page.parentViewController) nav = navigationIn(page);
    SGShowPage(nav.topViewController ?: SGTopController(), modSettingsPage());
}

static UIView *sg_findScrollableListInView(UIView *view) {
    if (!view) return nil;
    if ([view isKindOfClass:UICollectionView.class] || [view isKindOfClass:UITableView.class]) {
        return view;
    }
    for (UIView *sub in view.subviews) {
        UIView *found = sg_findScrollableListInView(sub);
        if (found) return found;
    }
    return nil;
}

static BOOL sg_collectActivityBoundsInContainer(UIView *view, UIView *container, BOOL *hasActivityOut, BOOL *hasOnOut, CGFloat *maxBottomOut) {
    if (!view || !container || view.hidden || view.alpha <= 0.01) return NO;
    if ([view isKindOfClass:SGModSettingsRow.class]) return NO;

    if ([view isKindOfClass:UILabel.class]) {
        NSString *txt = ((UILabel *)view).text;
        if ([txt isEqualToString:@"Activity"] || [txt isEqualToString:@"On"]) {
            CGRect inContainer = [view convertRect:view.bounds toView:container];
            if (maxBottomOut) {
                *maxBottomOut = MAX(*maxBottomOut, CGRectGetMaxY(inContainer));
            }
            if ([txt isEqualToString:@"Activity"] && hasActivityOut) *hasActivityOut = YES;
            if ([txt isEqualToString:@"On"] && hasOnOut) *hasOnOut = YES;
            return YES;
        }
    }

    BOOL found = NO;
    for (UIView *sub in view.subviews) {
        if ([sub isKindOfClass:SGModSettingsRow.class]) continue;
        if (sg_collectActivityBoundsInContainer(sub, container, hasActivityOut, hasOnOut, maxBottomOut)) {
            found = YES;
        }
    }
    return found;
}

static void sg_placeActivityDrawerRowInContainer(UIView *container) {
    if (!container || [container isKindOfClass:SGModSettingsRow.class] || [container isKindOfClass:UIScrollView.class]) return;
    if (container.bounds.size.width < 140 || container.bounds.size.height < 60 || container.bounds.size.height > 260) {
        SGModSettingsRow *stale = objc_getAssociatedObject(container, &kActivityDrawerRowKey);
        if (stale) {
            [stale removeFromSuperview];
            objc_setAssociatedObject(container, &kActivityDrawerRowKey, nil, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
        }
        return;
    }

    BOOL hasActivity = NO;
    BOOL hasOn = NO;
    CGFloat maxBottom = 0;
    sg_collectActivityBoundsInContainer(container, container, &hasActivity, &hasOn, &maxBottom);

    SGModSettingsRow *row = objc_getAssociatedObject(container, &kActivityDrawerRowKey);
    if (!(hasActivity && hasOn) || maxBottom <= 0) {
        if (row) {
            [row removeFromSuperview];
            objc_setAssociatedObject(container, &kActivityDrawerRowKey, nil, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
        }
        return;
    }

    if (!row) {
        row = [[SGModSettingsRow alloc] initWithFrame:CGRectZero];
        row.drawer = YES;
        objc_setAssociatedObject(container, &kActivityDrawerRowKey, row, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
        [container addSubview:row];
    }
    row.drawer = YES;
    row.hidden = NO;

    CGFloat desiredY = maxBottom + 8.0;
    CGFloat yPos = MIN(desiredY, MAX(0.0, container.bounds.size.height - kDrawerRowHeight));
    row.frame = CGRectMake(0, yPos, container.bounds.size.width, kDrawerRowHeight);
    [row setNeedsLayout];
    [row layoutIfNeeded];
}

static void placeRow(UIScrollView *list, SGModSettingsRow *row) {
    SGAdoptFonts(list, row);
    CGFloat bottom = list.contentSize.height;
    row.hidden = bottom <= 0;
    row.frame = CGRectMake(0, bottom, list.bounds.size.width, kRowHeight);

    NSValue *applied = objc_getAssociatedObject(list, &kInsetKey);
    if (!applied) {
        UIEdgeInsets inset = list.contentInset;
        inset.bottom += kRowHeight;
        list.contentInset = inset;
        objc_setAssociatedObject(list, &kInsetKey, [NSValue valueWithUIEdgeInsets:inset], OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    }
}

static UIViewController *settingsListIn(UIViewController *page, Class kind) {
    if ([page isKindOfClass:kind]) return page;
    for (UIViewController *child in page.childViewControllers) {
        UIViewController *found = settingsListIn(child, kind);
        if (found) return found;
    }
    return nil;
}

static BOOL isSettingsRoot(UIViewController *list) {
    for (UIViewController *page in list.navigationController.viewControllers) {
        UIViewController *found = settingsListIn(page, list.class);
        if (found) return found == list;
    }
    return YES;
}

%hook _TtC21Settings_PlatformImpl26SettingsListViewController
- (void)viewDidLayoutSubviews {
    %orig;
    UIViewController *vc = (UIViewController *)self;
    sg_applyBadgeTextInView(vc.view);
    UIView *foundList = sg_findScrollableListInView(vc.view);
    if (![foundList isKindOfClass:UIScrollView.class]) return;
    UIScrollView *list = (UIScrollView *)foundList;
    BOOL root = isSettingsRoot(vc);
    SGModSettingsRow *row = objc_getAssociatedObject(list, &kRowKey);
    if (!root) {
        [row removeFromSuperview];
        objc_setAssociatedObject(list, &kRowKey, nil, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
        return;
    }
    if (!row) {
        row = [[SGModSettingsRow alloc] initWithFrame:CGRectZero];
        row.drawer = NO;
        objc_setAssociatedObject(list, &kRowKey, row, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
        [list addSubview:row];
    }
    placeRow(list, row);
}
%end

%hook UIView
- (void)layoutSubviews {
    %orig;
    if ([self isKindOfClass:SGModSettingsRow.class]) return;
    sg_placeActivityDrawerRowInContainer(self);
}
%end

%hook UIViewController
- (void)viewDidLayoutSubviews {
    %orig;
    UIView *v = self.viewIfLoaded;
    if (v) {
        sg_applyBadgeTextInView(v);
    }
}
%end

%ctor {
    %init;
    [NSNotificationCenter.defaultCenter addObserverForName:SGSidebarBadgeTextDidChangeNotification
                                                    object:nil
                                                     queue:NSOperationQueue.mainQueue
                                                usingBlock:^(NSNotification *note) {
        sg_refreshAllWindowsBadgeText();
    }];
}