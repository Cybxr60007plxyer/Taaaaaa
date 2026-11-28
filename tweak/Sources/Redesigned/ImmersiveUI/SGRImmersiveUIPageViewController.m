#import "Redesigned/ImmersiveUI/SGRImmersiveUIPageViewController.h"
#import "Shared/ImmersiveUI/SGRImmersiveUIConfig.h"

@interface SGRImmersiveUIPageViewController ()
@property (nonatomic, strong) UIScrollView *scrollView;
@property (nonatomic, strong) UIView *previewCanvas;
@property (nonatomic, strong) UISegmentedControl *modePill;
@property (nonatomic, strong) UILabel *statusBadgeLabel;
@property (nonatomic, strong) UIView *dockPill;
@property (nonatomic, strong) UIView *miniPlayerBar;
@property (nonatomic, strong) UISwitch *masterSwitch;
@property (nonatomic, strong) UISwitch *queueTintSwitch;
@property (nonatomic, strong) UISwitch *lastFMSwitch;
@property (nonatomic, strong) UISwitch *artistPillSwitch;
@property (nonatomic, strong) UISwitch *dockSwitch;
@end

@implementation SGRImmersiveUIPageViewController

- (void)viewDidLoad {
    [super viewDidLoad];
    self.title = @"Immersive UI";
    self.view.backgroundColor = [UIColor colorWithRed:0.05 green:0.05 blue:0.06 alpha:1.0];

    [self buildUI];
    [self syncFromConfig];
    [self applyPreviewState];
}

- (void)buildUI {
    self.scrollView = [UIScrollView new];
    self.scrollView.translatesAutoresizingMaskIntoConstraints = NO;
    self.scrollView.alwaysBounceVertical = YES;
    [self.view addSubview:self.scrollView];

    UIView *content = [UIView new];
    content.translatesAutoresizingMaskIntoConstraints = NO;
    [self.scrollView addSubview:content];

    [NSLayoutConstraint activateConstraints:@[
        [self.scrollView.topAnchor constraintEqualToAnchor:self.view.safeAreaLayoutGuide.topAnchor],
        [self.scrollView.leadingAnchor constraintEqualToAnchor:self.view.leadingAnchor],
        [self.scrollView.trailingAnchor constraintEqualToAnchor:self.view.trailingAnchor],
        [self.scrollView.bottomAnchor constraintEqualToAnchor:self.view.bottomAnchor],

        [content.topAnchor constraintEqualToAnchor:self.scrollView.contentLayoutGuide.topAnchor],
        [content.leadingAnchor constraintEqualToAnchor:self.scrollView.contentLayoutGuide.leadingAnchor],
        [content.trailingAnchor constraintEqualToAnchor:self.scrollView.contentLayoutGuide.trailingAnchor],
        [content.bottomAnchor constraintEqualToAnchor:self.scrollView.contentLayoutGuide.bottomAnchor],
        [content.widthAnchor constraintEqualToAnchor:self.scrollView.frameLayoutGuide.widthAnchor]
    ]];

    // Static Layout Preview Card (Queue + Last.fm + Pill + Floating Dock)
    self.previewCanvas = [UIView new];
    self.previewCanvas.translatesAutoresizingMaskIntoConstraints = NO;
    self.previewCanvas.layer.cornerRadius = 22.0;
    self.previewCanvas.layer.cornerCurve = kCACornerCurveContinuous;
    self.previewCanvas.layer.masksToBounds = YES;
    [content addSubview:self.previewCanvas];

    self.modePill = [[UISegmentedControl alloc] initWithItems:@[@"Music", @"Library"]];
    self.modePill.translatesAutoresizingMaskIntoConstraints = NO;
    self.modePill.selectedSegmentIndex = 0;
    [self.modePill addTarget:self action:@selector(modePillChanged:) forControlEvents:UIControlEventValueChanged];
    [self.previewCanvas addSubview:self.modePill];

    UIButton *starButton = [UIButton buttonWithType:UIButtonTypeSystem];
    starButton.translatesAutoresizingMaskIntoConstraints = NO;
    [starButton setImage:[UIImage systemImageNamed:@"star"] forState:UIControlStateNormal];
    starButton.tintColor = UIColor.whiteColor;
    [self.previewCanvas addSubview:starButton];

    UILabel *queueHeader = [UILabel new];
    queueHeader.translatesAutoresizingMaskIntoConstraints = NO;
    queueHeader.text = @"Continue Playing";
    queueHeader.font = [UIFont systemFontOfSize:15 weight:UIFontWeightBold];
    queueHeader.textColor = UIColor.whiteColor;
    [self.previewCanvas addSubview:queueHeader];

    UILabel *sampleTrack = [UILabel new];
    sampleTrack.translatesAutoresizingMaskIntoConstraints = NO;
    sampleTrack.text = @"Space Song · Beach House";
    sampleTrack.font = [UIFont systemFontOfSize:13 weight:UIFontWeightMedium];
    sampleTrack.textColor = [UIColor colorWithWhite:1.0 alpha:0.85];
    [self.previewCanvas addSubview:sampleTrack];

    self.statusBadgeLabel = [UILabel new];
    self.statusBadgeLabel.translatesAutoresizingMaskIntoConstraints = NO;
    self.statusBadgeLabel.font = [UIFont systemFontOfSize:12 weight:UIFontWeightSemibold];
    self.statusBadgeLabel.textColor = [UIColor colorWithWhite:1.0 alpha:0.9];
    [self.previewCanvas addSubview:self.statusBadgeLabel];

    self.miniPlayerBar = [UIView new];
    self.miniPlayerBar.translatesAutoresizingMaskIntoConstraints = NO;
    self.miniPlayerBar.backgroundColor = [UIColor colorWithWhite:0.08 alpha:0.78];
    self.miniPlayerBar.layer.cornerRadius = 16.0;
    self.miniPlayerBar.layer.cornerCurve = kCACornerCurveContinuous;
    [self.previewCanvas addSubview:self.miniPlayerBar];

    UILabel *miniTitle = [UILabel new];
    miniTitle.translatesAutoresizingMaskIntoConstraints = NO;
    miniTitle.text = @"Give Life Back to Music";
    miniTitle.font = [UIFont systemFontOfSize:12 weight:UIFontWeightSemibold];
    miniTitle.textColor = UIColor.whiteColor;
    [self.miniPlayerBar addSubview:miniTitle];

    self.dockPill = [UIView new];
    self.dockPill.translatesAutoresizingMaskIntoConstraints = NO;
    self.dockPill.backgroundColor = [UIColor colorWithWhite:1.0 alpha:0.18];
    self.dockPill.layer.cornerRadius = 18.0;
    self.dockPill.layer.cornerCurve = kCACornerCurveContinuous;
    [self.previewCanvas addSubview:self.dockPill];

    UILabel *dockText = [UILabel new];
    dockText.translatesAutoresizingMaskIntoConstraints = NO;
    dockText.text = @"<   ···      ⌂   ◫   ⌕";
    dockText.font = [UIFont systemFontOfSize:12 weight:UIFontWeightSemibold];
    dockText.textColor = UIColor.whiteColor;
    [self.dockPill addSubview:dockText];

    [NSLayoutConstraint activateConstraints:@[
        [self.previewCanvas.topAnchor constraintEqualToAnchor:content.topAnchor constant:16],
        [self.previewCanvas.leadingAnchor constraintEqualToAnchor:content.leadingAnchor constant:16],
        [self.previewCanvas.trailingAnchor constraintEqualToAnchor:content.trailingAnchor constant:-16],
        [self.previewCanvas.heightAnchor constraintEqualToConstant:230],

        [self.modePill.topAnchor constraintEqualToAnchor:self.previewCanvas.topAnchor constant:14],
        [self.modePill.leadingAnchor constraintEqualToAnchor:self.previewCanvas.leadingAnchor constant:14],

        [starButton.centerYAnchor constraintEqualToAnchor:self.modePill.centerYAnchor],
        [starButton.trailingAnchor constraintEqualToAnchor:self.previewCanvas.trailingAnchor constant:-14],

        [queueHeader.topAnchor constraintEqualToAnchor:self.modePill.bottomAnchor constant:14],
        [queueHeader.leadingAnchor constraintEqualToAnchor:self.previewCanvas.leadingAnchor constant:14],

        [sampleTrack.topAnchor constraintEqualToAnchor:queueHeader.bottomAnchor constant:4],
        [sampleTrack.leadingAnchor constraintEqualToAnchor:self.previewCanvas.leadingAnchor constant:14],

        [self.statusBadgeLabel.topAnchor constraintEqualToAnchor:sampleTrack.bottomAnchor constant:8],
        [self.statusBadgeLabel.leadingAnchor constraintEqualToAnchor:self.previewCanvas.leadingAnchor constant:14],

        [self.miniPlayerBar.leadingAnchor constraintEqualToAnchor:self.previewCanvas.leadingAnchor constant:12],
        [self.miniPlayerBar.trailingAnchor constraintEqualToAnchor:self.previewCanvas.trailingAnchor constant:-12],
        [self.miniPlayerBar.bottomAnchor constraintEqualToAnchor:self.dockPill.topAnchor constant:-8],
        [self.miniPlayerBar.heightAnchor constraintEqualToConstant:36],

        [miniTitle.centerYAnchor constraintEqualToAnchor:self.miniPlayerBar.centerYAnchor],
        [miniTitle.leadingAnchor constraintEqualToAnchor:self.miniPlayerBar.leadingAnchor constant:12],

        [self.dockPill.leadingAnchor constraintEqualToAnchor:self.previewCanvas.leadingAnchor constant:12],
        [self.dockPill.trailingAnchor constraintEqualToAnchor:self.previewCanvas.trailingAnchor constant:-12],
        [self.dockPill.bottomAnchor constraintEqualToAnchor:self.previewCanvas.bottomAnchor constant:-12],
        [self.dockPill.heightAnchor constraintEqualToConstant:36],

        [dockText.centerXAnchor constraintEqualToAnchor:self.dockPill.centerXAnchor],
        [dockText.centerYAnchor constraintEqualToAnchor:self.dockPill.centerYAnchor]
    ]];

    // Switches Card
    UIView *card = [UIView new];
    card.translatesAutoresizingMaskIntoConstraints = NO;
    card.backgroundColor = [UIColor colorWithWhite:1.0 alpha:0.06];
    card.layer.cornerRadius = 18.0;
    card.layer.cornerCurve = kCACornerCurveContinuous;
    [content addSubview:card];

    self.masterSwitch = [UISwitch new];
    self.queueTintSwitch = [UISwitch new];
    self.lastFMSwitch = [UISwitch new];
    self.artistPillSwitch = [UISwitch new];
    self.dockSwitch = [UISwitch new];

    UIView *r1 = [self makeRowWithTitle:@"Enable Immersive UI" subtitle:@"Master toggle for these layout changes" toggle:self.masterSwitch];
    UIView *r2 = [self makeRowWithTitle:@"Immersive Queue Tint" subtitle:@"Full-bleed color backdrop across queue" toggle:self.queueTintSwitch];
    UIView *r3 = [self makeRowWithTitle:@"Last.fm & Capture Status" subtitle:@"Show Lossless, Last.fm & System Capture" toggle:self.lastFMSwitch];
    UIView *r4 = [self makeRowWithTitle:@"Artist Music / Library Pill" subtitle:@"Segmented switcher + favorite star" toggle:self.artistPillSwitch];
    UIView *r5 = [self makeRowWithTitle:@"Floating Dock & Mini-Player" subtitle:@"Rounded bottom controls above floating bar" toggle:self.dockSwitch];

    UIStackView *stack = [[UIStackView alloc] initWithArrangedSubviews:@[r1, r2, r3, r4, r5]];
    stack.axis = UILayoutConstraintAxisVertical;
    stack.spacing = 12.0;
    stack.translatesAutoresizingMaskIntoConstraints = NO;
    [card addSubview:stack];

    [NSLayoutConstraint activateConstraints:@[
        [card.topAnchor constraintEqualToAnchor:self.previewCanvas.bottomAnchor constant:16],
        [card.leadingAnchor constraintEqualToAnchor:content.leadingAnchor constant:16],
        [card.trailingAnchor constraintEqualToAnchor:content.trailingAnchor constant:-16],
        [card.bottomAnchor constraintEqualToAnchor:content.bottomAnchor constant:-28],

        [stack.topAnchor constraintEqualToAnchor:card.topAnchor constant:14],
        [stack.leadingAnchor constraintEqualToAnchor:card.leadingAnchor constant:14],
        [stack.trailingAnchor constraintEqualToAnchor:card.trailingAnchor constant:-14],
        [stack.bottomAnchor constraintEqualToAnchor:card.bottomAnchor constant:-14]
    ]];
}

- (UIView *)makeRowWithTitle:(NSString *)title subtitle:(NSString *)subtitle toggle:(UISwitch *)toggle {
    UIView *row = [UIView new];
    row.translatesAutoresizingMaskIntoConstraints = NO;

    UILabel *t = [UILabel new];
    t.translatesAutoresizingMaskIntoConstraints = NO;
    t.text = title;
    t.font = [UIFont systemFontOfSize:15 weight:UIFontWeightSemibold];
    t.textColor = UIColor.whiteColor;

    UILabel *s = [UILabel new];
    s.translatesAutoresizingMaskIntoConstraints = NO;
    s.text = subtitle;
    s.font = [UIFont systemFontOfSize:12 weight:UIFontWeightRegular];
    s.textColor = [UIColor colorWithWhite:1.0 alpha:0.6];

    toggle.translatesAutoresizingMaskIntoConstraints = NO;
    [toggle addTarget:self action:@selector(switchChanged:) forControlEvents:UIControlEventValueChanged];

    [row addSubview:t];
    [row addSubview:s];
    [row addSubview:toggle];

    [NSLayoutConstraint activateConstraints:@[
        [t.topAnchor constraintEqualToAnchor:row.topAnchor],
        [t.leadingAnchor constraintEqualToAnchor:row.leadingAnchor],
        [t.trailingAnchor constraintLessThanOrEqualToAnchor:toggle.leadingAnchor constant:-10],

        [s.topAnchor constraintEqualToAnchor:t.bottomAnchor constant:2],
        [s.leadingAnchor constraintEqualToAnchor:row.leadingAnchor],
        [s.trailingAnchor constraintLessThanOrEqualToAnchor:toggle.leadingAnchor constant:-10],
        [s.bottomAnchor constraintEqualToAnchor:row.bottomAnchor],

        [toggle.centerYAnchor constraintEqualToAnchor:row.centerYAnchor],
        [toggle.trailingAnchor constraintEqualToAnchor:row.trailingAnchor]
    ]];
    return row;
}

- (void)syncFromConfig {
    SGRImmersiveUIConfig *c = [SGRImmersiveUIConfig sharedConfig];
    self.masterSwitch.on = c.isEnabled;
    self.queueTintSwitch.on = c.immersiveQueueTint;
    self.lastFMSwitch.on = c.showLastFMAndCaptureStatus;
    self.artistPillSwitch.on = c.artistMusicLibraryPill;
    self.dockSwitch.on = c.floatingGlassDock;
}

- (void)applyPreviewState {
    SGRImmersiveUIConfig *c = [SGRImmersiveUIConfig sharedConfig];
    BOOL on = c.isEnabled;

    self.queueTintSwitch.enabled = on;
    self.lastFMSwitch.enabled = on;
    self.artistPillSwitch.enabled = on;
    self.dockSwitch.enabled = on;

    self.previewCanvas.backgroundColor = (on && c.immersiveQueueTint)
        ? c.surfaceColor
        : [UIColor colorWithWhite:1.0 alpha:0.06];

    self.statusBadgeLabel.text = (on && c.showLastFMAndCaptureStatus)
        ? @"Lossless · Last.fm · System Capture"
        : @"";
    self.statusBadgeLabel.hidden = !(on && c.showLastFMAndCaptureStatus);

    self.modePill.hidden = !(on && c.artistMusicLibraryPill);
    self.miniPlayerBar.hidden = !(on && c.floatingGlassDock);
    self.dockPill.hidden = !(on && c.floatingGlassDock);
}

- (void)switchChanged:(UISwitch *)sender {
    SGRImmersiveUIConfig *c = [SGRImmersiveUIConfig sharedConfig];
    if (sender == self.masterSwitch) c.enabled = sender.isOn;
    else if (sender == self.queueTintSwitch) c.immersiveQueueTint = sender.isOn;
    else if (sender == self.lastFMSwitch) c.showLastFMAndCaptureStatus = sender.isOn;
    else if (sender == self.artistPillSwitch) c.artistMusicLibraryPill = sender.isOn;
    else if (sender == self.dockSwitch) c.floatingGlassDock = sender.isOn;
    [self applyPreviewState];
}

- (void)modePillChanged:(UISegmentedControl *)sender {
    (void)sender;
}

@end
