#import "Sources/Shared/LosslessSoulseek/LosslessSoulseek.h"

@interface SGLosslessSoulseekViewController : UIViewController <UITableViewDataSource, UITableViewDelegate, UISearchBarDelegate>
@property (nonatomic, assign) SGLosslessSoulseekTab currentTab;
@property (nonatomic, strong) UIView *heroCard;
@property (nonatomic, strong) UILabel *heroBadgeLabel;
@property (nonatomic, strong) UILabel *heroTitleLabel;
@property (nonatomic, strong) UILabel *heroSubtitleLabel;
@property (nonatomic, strong) UISwitch *heroToggle;
@property (nonatomic, strong) UISegmentedControl *tabControl;
@property (nonatomic, strong) UISearchBar *searchBar;
@property (nonatomic, strong) UIStackView *filterStack;
@property (nonatomic, strong) UITableView *tableView;
@end

@implementation SGLosslessSoulseekViewController

- (void)viewDidLoad {
    [super viewDidLoad];
    self.title = @"Lossless & Soulseek";
    self.view.backgroundColor = [UIColor colorWithRed:0.05 green:0.05 blue:0.07 alpha:1.0];

    [self setupHeroCard];
    [self setupTabControl];
    [self setupSearchAndFilters];
    [self setupTableView];
    [self layoutChrome];
    [self reloadAll];

    [[NSNotificationCenter defaultCenter] addObserver:self
                                             selector:@selector(reloadAll)
                                                 name:SGLosslessSoulseekDidUpdateNotification
                                               object:nil];
}

- (void)dealloc {
    [[NSNotificationCenter defaultCenter] removeObserver:self];
}

- (void)setupHeroCard {
    self.heroCard = [UIView new];
    self.heroCard.backgroundColor = [UIColor colorWithRed:0.11 green:0.11 blue:0.15 alpha:1.0];
    self.heroCard.layer.cornerRadius = 18.0;
    self.heroCard.layer.borderWidth = 1.0;
    self.heroCard.layer.borderColor = [UIColor colorWithRed:0.25 green:0.82 blue:0.55 alpha:0.35].CGColor;

    self.heroBadgeLabel = [UILabel new];
    self.heroBadgeLabel.font = [UIFont monospacedSystemFontOfSize:11 weight:UIFontWeightBold];
    self.heroBadgeLabel.textColor = [UIColor colorWithRed:0.20 green:0.88 blue:0.54 alpha:1.0];

    self.heroTitleLabel = [UILabel new];
    self.heroTitleLabel.font = [UIFont systemFontOfSize:19 weight:UIFontWeightBold];
    self.heroTitleLabel.textColor = UIColor.whiteColor;
    self.heroTitleLabel.text = @"Lossless & Soulseek Deck";

    self.heroSubtitleLabel = [UILabel new];
    self.heroSubtitleLabel.font = [UIFont systemFontOfSize:12 weight:UIFontWeightRegular];
    self.heroSubtitleLabel.textColor = [UIColor colorWithWhite:0.72 alpha:1.0];
    self.heroSubtitleLabel.numberOfLines = 2;

    self.heroToggle = [UISwitch new];
    self.heroToggle.onTintColor = [UIColor colorWithRed:0.16 green:0.82 blue:0.48 alpha:1.0];
    [self.heroToggle addTarget:self action:@selector(masterToggled:) forControlEvents:UIControlEventValueChanged];

    for (UIView *v in @[self.heroBadgeLabel, self.heroTitleLabel, self.heroSubtitleLabel, self.heroToggle]) {
        v.translatesAutoresizingMaskIntoConstraints = NO;
        [self.heroCard addSubview:v];
    }
    self.heroCard.translatesAutoresizingMaskIntoConstraints = NO;
    [self.view addSubview:self.heroCard];
}

- (void)setupTabControl {
    self.tabControl = [[UISegmentedControl alloc] initWithItems:@[@"Soulseek", @"Lossless", @"Transfers"]];
    self.tabControl.selectedSegmentIndex = 0;
    self.tabControl.selectedSegmentTintColor = [UIColor colorWithRed:0.18 green:0.52 blue:0.95 alpha:1.0];
    [self.tabControl setTitleTextAttributes:@{NSForegroundColorAttributeName: UIColor.whiteColor} forState:UIControlStateNormal];
    [self.tabControl setTitleTextAttributes:@{NSForegroundColorAttributeName: UIColor.whiteColor} forState:UIControlStateSelected];
    [self.tabControl addTarget:self action:@selector(tabChanged:) forControlEvents:UIControlEventValueChanged];
    self.tabControl.translatesAutoresizingMaskIntoConstraints = NO;
    [self.view addSubview:self.tabControl];
}

- (void)setupSearchAndFilters {
    self.searchBar = [UISearchBar new];
    self.searchBar.placeholder = @"Search FLAC, albums, or peer crates...";
    self.searchBar.searchBarStyle = UISearchBarStyleMinimal;
    self.searchBar.barStyle = UIBarStyleBlack;
    self.searchBar.delegate = self;
    self.searchBar.translatesAutoresizingMaskIntoConstraints = NO;
    [self.view addSubview:self.searchBar];

    self.filterStack = [UIStackView new];
    self.filterStack.axis = UILayoutConstraintAxisHorizontal;
    self.filterStack.distribution = UIStackViewDistributionFillEqually;
    self.filterStack.spacing = 8.0;
    self.filterStack.translatesAutoresizingMaskIntoConstraints = NO;

    NSArray<NSString *> *filters = @[@"ALL", @"FLAC", @"24-BIT", @"FAST"];
    for (NSString *f in filters) {
        UIButton *btn = [UIButton buttonWithType:UIButtonTypeSystem];
        [btn setTitle:f forState:UIControlStateNormal];
        btn.titleLabel.font = [UIFont monospacedSystemFontOfSize:11 weight:UIFontWeightSemibold];
        btn.layer.cornerRadius = 10.0;
        btn.backgroundColor = [UIColor colorWithWhite:1.0 alpha:0.08];
        [btn setTitleColor:[UIColor colorWithWhite:0.85 alpha:1.0] forState:UIControlStateNormal];
        [btn addTarget:self action:@selector(filterTapped:) forControlEvents:UIControlEventTouchUpInside];
        [self.filterStack addArrangedSubview:btn];
    }
    [self.view addSubview:self.filterStack];
}

- (void)setupTableView {
    self.tableView = [[UITableView alloc] initWithFrame:CGRectZero style:UITableViewStyleInsetGrouped];
    self.tableView.backgroundColor = UIColor.clearColor;
    self.tableView.dataSource = self;
    self.tableView.delegate = self;
    self.tableView.translatesAutoresizingMaskIntoConstraints = NO;
    [self.view addSubview:self.tableView];
}

- (void)layoutChrome {
    UILayoutGuide *safe = self.view.safeAreaLayoutGuide;
    [NSLayoutConstraint activateConstraints:@[
        [self.heroCard.topAnchor constraintEqualToAnchor:safe.topAnchor constant:10],
        [self.heroCard.leadingAnchor constraintEqualToAnchor:self.view.leadingAnchor constant:16],
        [self.heroCard.trailingAnchor constraintEqualToAnchor:self.view.trailingAnchor constant:-16],

        [self.heroBadgeLabel.topAnchor constraintEqualToAnchor:self.heroCard.topAnchor constant:14],
        [self.heroBadgeLabel.leadingAnchor constraintEqualToAnchor:self.heroCard.leadingAnchor constant:16],

        [self.heroToggle.centerYAnchor constraintEqualToAnchor:self.heroTitleLabel.centerYAnchor],
        [self.heroToggle.trailingAnchor constraintEqualToAnchor:self.heroCard.trailingAnchor constant:-16],

        [self.heroTitleLabel.topAnchor constraintEqualToAnchor:self.heroBadgeLabel.bottomAnchor constant:4],
        [self.heroTitleLabel.leadingAnchor constraintEqualToAnchor:self.heroCard.leadingAnchor constant:16],
        [self.heroTitleLabel.trailingAnchor constraintLessThanOrEqualToAnchor:self.heroToggle.leadingAnchor constant:-10],

        [self.heroSubtitleLabel.topAnchor constraintEqualToAnchor:self.heroTitleLabel.bottomAnchor constant:4],
        [self.heroSubtitleLabel.leadingAnchor constraintEqualToAnchor:self.heroCard.leadingAnchor constant:16],
        [self.heroSubtitleLabel.trailingAnchor constraintEqualToAnchor:self.heroCard.trailingAnchor constant:-16],
        [self.heroSubtitleLabel.bottomAnchor constraintEqualToAnchor:self.heroCard.bottomAnchor constant:-14],

        [self.tabControl.topAnchor constraintEqualToAnchor:self.heroCard.bottomAnchor constant:12],
        [self.tabControl.leadingAnchor constraintEqualToAnchor:self.view.leadingAnchor constant:16],
        [self.tabControl.trailingAnchor constraintEqualToAnchor:self.view.trailingAnchor constant:-16],

        [self.searchBar.topAnchor constraintEqualToAnchor:self.tabControl.bottomAnchor constant:8],
        [self.searchBar.leadingAnchor constraintEqualToAnchor:self.view.leadingAnchor constant:10],
        [self.searchBar.trailingAnchor constraintEqualToAnchor:self.view.trailingAnchor constant:-10],

        [self.filterStack.topAnchor constraintEqualToAnchor:self.searchBar.bottomAnchor constant:4],
        [self.filterStack.leadingAnchor constraintEqualToAnchor:self.view.leadingAnchor constant:16],
        [self.filterStack.trailingAnchor constraintEqualToAnchor:self.view.trailingAnchor constant:-16],
        [self.filterStack.heightAnchor constraintEqualToConstant:30],

        [self.tableView.topAnchor constraintEqualToAnchor:self.filterStack.bottomAnchor constant:8],
        [self.tableView.leadingAnchor constraintEqualToAnchor:self.view.leadingAnchor],
        [self.tableView.trailingAnchor constraintEqualToAnchor:self.view.trailingAnchor],
        [self.tableView.bottomAnchor constraintEqualToAnchor:self.view.bottomAnchor],
    ]];
}

- (void)masterToggled:(UISwitch *)sender {
    [[SGLosslessSoulseekManager sharedManager] setEnabled:sender.on];
}

- (void)tabChanged:(UISegmentedControl *)sender {
    self.currentTab = (SGLosslessSoulseekTab)sender.selectedSegmentIndex;
    BOOL isSearch = (self.currentTab == SGLosslessSoulseekTabSearch);
    self.searchBar.hidden = !isSearch;
    self.filterStack.hidden = !isSearch;
    [self.tableView reloadData];
}

- (void)filterTapped:(UIButton *)sender {
    NSString *title = [sender titleForState:UIControlStateNormal];
    [[SGLosslessSoulseekManager sharedManager] setActiveFilter:title];
}

- (void)searchBarSearchButtonClicked:(UISearchBar *)searchBar {
    [searchBar resignFirstResponder];
    [[SGLosslessSoulseekManager sharedManager] searchTracksWithQuery:searchBar.text];
}

- (void)reloadAll {
    SGLosslessSoulseekManager *mgr = [SGLosslessSoulseekManager sharedManager];
    self.heroToggle.on = [mgr isEnabled];
    self.heroBadgeLabel.text = [mgr activeFormatBadge];
    self.heroSubtitleLabel.text = [mgr activeStreamDetail];

    NSString *activeFilter = [mgr activeFilter];
    for (UIView *sub in self.filterStack.arrangedSubviews) {
        if ([sub isKindOfClass:UIButton.class]) {
            UIButton *b = (UIButton *)sub;
            BOOL sel = [[b titleForState:UIControlStateNormal] isEqualToString:activeFilter];
            b.backgroundColor = sel ? [UIColor colorWithRed:0.18 green:0.52 blue:0.95 alpha:0.35] : [UIColor colorWithWhite:1.0 alpha:0.08];
            [b setTitleColor:(sel ? UIColor.whiteColor : [UIColor colorWithWhite:0.75 alpha:1.0]) forState:UIControlStateNormal];
        }
    }
    [self.tableView reloadData];
}

#pragma mark - Table DataSource & Delegate

- (NSInteger)numberOfSectionsInTableView:(UITableView *)tableView {
    if (self.currentTab == SGLosslessSoulseekTabLossless) return 2;
    return 1;
}

- (NSString *)tableView:(UITableView *)tableView titleForHeaderInSection:(NSInteger)section {
    if (self.currentTab == SGLosslessSoulseekTabSearch) return @"Peer Search Results";
    if (self.currentTab == SGLosslessSoulseekTabTransfers) return @"Active & Recent Transfers";
    return section == 0 ? @"Lossless Playback Engine" : @"Soulseek Node & Library";
}

- (NSInteger)tableView:(UITableView *)tableView numberOfRowsInSection:(NSInteger)section {
    SGLosslessSoulseekManager *mgr = [SGLosslessSoulseekManager sharedManager];
    if (self.currentTab == SGLosslessSoulseekTabSearch) return (NSInteger)mgr.searchResults.count;
    if (self.currentTab == SGLosslessSoulseekTabTransfers) return (NSInteger)mgr.transfers.count;
    return section == 0 ? 3 : 3;
}

- (UITableViewCell *)tableView:(UITableView *)tableView cellForRowAtIndexPath:(NSIndexPath *)indexPath {
    UITableViewCell *cell = [tableView dequeueReusableCellWithIdentifier:@"Cell"];
    if (!cell) {
        cell = [[UITableViewCell alloc] initWithStyle:UITableViewCellStyleSubtitle reuseIdentifier:@"Cell"];
    }
    cell.backgroundColor = [UIColor colorWithRed:0.10 green:0.10 blue:0.13 alpha:1.0];
    cell.textLabel.textColor = UIColor.whiteColor;
    cell.detailTextLabel.textColor = [UIColor colorWithWhite:0.68 alpha:1.0];
    cell.accessoryView = nil;
    cell.accessoryType = UITableViewCellAccessoryNone;

    SGLosslessSoulseekManager *mgr = [SGLosslessSoulseekManager sharedManager];

    if (self.currentTab == SGLosslessSoulseekTabSearch) {
        SGSoulseekResultItem *item = mgr.searchResults[(NSUInteger)indexPath.row];
        cell.textLabel.text = item.title;
        cell.detailTextLabel.text = [NSString stringWithFormat:@"%@ · %@ · %@ · %@ (%ld KB/s)",
                                     item.artist, item.format, item.qualityLabel, item.sizeLabel, (long)item.speedKBps];
        cell.accessoryType = UITableViewCellAccessoryDisclosureIndicator;
        return cell;
    }

    if (self.currentTab == SGLosslessSoulseekTabTransfers) {
        SGSoulseekTransferItem *t = mgr.transfers[(NSUInteger)indexPath.row];
        cell.textLabel.text = t.title;
        cell.detailTextLabel.text = t.detailText;
        UIProgressView *pv = [[UIProgressView alloc] initWithProgressViewStyle:UIProgressViewStyleDefault];
        pv.progress = t.progress;
        pv.tintColor = (t.state == SGSoulseekTransferCompleted)
            ? [UIColor colorWithRed:0.16 green:0.82 blue:0.48 alpha:1.0]
            : [UIColor colorWithRed:0.18 green:0.52 blue:0.95 alpha:1.0];
        pv.frame = CGRectMake(0, 0, 76, 10);
        cell.accessoryView = pv;
        return cell;
    }

    if (indexPath.section == 0) {
        if (indexPath.row == 0) {
            cell.textLabel.text = @"Auto-swap local lossless";
            cell.detailTextLabel.text = @"Use matching FLAC/ALAC files when available";
            UISwitch *sw = [UISwitch new];
            sw.on = [mgr isAutoSwapEnabled];
            sw.onTintColor = [UIColor colorWithRed:0.16 green:0.82 blue:0.48 alpha:1.0];
            [sw addTarget:self action:@selector(autoSwapToggled:) forControlEvents:UIControlEventValueChanged];
            cell.accessoryView = sw;
        } else if (indexPath.row == 1) {
            cell.textLabel.text = @"Prefer FLAC over ALAC";
            cell.detailTextLabel.text = @"Prioritize FLAC containers when both exist";
            UISwitch *sw = [UISwitch new];
            sw.on = [mgr prefersFLAC];
            sw.onTintColor = [UIColor colorWithRed:0.16 green:0.82 blue:0.48 alpha:1.0];
            [sw addTarget:self action:@selector(preferFLACToggled:) forControlEvents:UIControlEventValueChanged];
            cell.accessoryView = sw;
        } else {
            cell.textLabel.text = @"Lossless folder & scan";
            cell.detailTextLabel.text = [NSString stringWithFormat:@"%lu files · %@", (unsigned long)mgr.localLosslessCount, mgr.losslessFolderPath];
            cell.accessoryType = UITableViewCellAccessoryDisclosureIndicator;
        }
    } else {
        if (indexPath.row == 0) {
            cell.textLabel.text = @"Soulseek relay endpoint";
            cell.detailTextLabel.text = [mgr endpointURLString];
            cell.accessoryType = UITableViewCellAccessoryDisclosureIndicator;
        } else if (indexPath.row == 1) {
            cell.textLabel.text = @"Rescan lossless directory";
            cell.detailTextLabel.text = @"Refresh local FLAC/ALAC count";
            cell.accessoryType = UITableViewCellAccessoryDisclosureIndicator;
        } else {
            cell.textLabel.text = @"Open active transfers";
            cell.detailTextLabel.text = [NSString stringWithFormat:@"%lu queued/finished", (unsigned long)mgr.transfers.count];
            cell.accessoryType = UITableViewCellAccessoryDisclosureIndicator;
        }
    }
    return cell;
}

- (void)autoSwapToggled:(UISwitch *)sender {
    [[SGLosslessSoulseekManager sharedManager] setAutoSwapEnabled:sender.on];
}

- (void)preferFLACToggled:(UISwitch *)sender {
    [[SGLosslessSoulseekManager sharedManager] setPrefersFLAC:sender.on];
}

- (void)tableView:(UITableView *)tableView didSelectRowAtIndexPath:(NSIndexPath *)indexPath {
    [tableView deselectRowAtIndexPath:indexPath animated:YES];
    SGLosslessSoulseekManager *mgr = [SGLosslessSoulseekManager sharedManager];

    if (self.currentTab == SGLosslessSoulseekTabSearch) {
        SGSoulseekResultItem *item = mgr.searchResults[(NSUInteger)indexPath.row];
        [mgr queueTransferForResult:item];
        self.tabControl.selectedSegmentIndex = SGLosslessSoulseekTabTransfers;
        [self tabChanged:self.tabControl];
        return;
    }

    if (self.currentTab == SGLosslessSoulseekTabTransfers) {
        SGSoulseekTransferItem *t = mgr.transfers[(NSUInteger)indexPath.row];
        if (t.state == SGSoulseekTransferFailed) {
            [mgr retryTransferWithID:t.identifier];
        } else {
            [mgr cancelOrRemoveTransferWithID:t.identifier];
        }
        return;
    }

    if (indexPath.section == 0 && indexPath.row == 2) {
        [mgr refreshLocalLosslessLibrary];
    } else if (indexPath.section == 1 && indexPath.row == 0) {
        UIAlertController *alert = [UIAlertController alertControllerWithTitle:@"Soulseek Endpoint"
                                                                       message:@"Enter peer relay address"
                                                                preferredStyle:UIAlertControllerStyleAlert];
        [alert addTextFieldWithConfigurationHandler:^(UITextField *tf) {
            tf.text = [mgr endpointURLString];
        }];
        [alert addAction:[UIAlertAction actionWithTitle:@"Cancel" style:UIAlertActionStyleCancel handler:nil]];
        [alert addAction:[UIAlertAction actionWithTitle:@"Save" style:UIAlertActionStyleDefault handler:^(UIAlertAction *a) {
            [mgr setEndpointURLString:alert.textFields.firstObject.text];
        }]];
        [self presentViewController:alert animated:YES completion:nil];
    } else if (indexPath.section == 1 && indexPath.row == 1) {
        [mgr refreshLocalLosslessLibrary];
    } else if (indexPath.section == 1 && indexPath.row == 2) {
        self.tabControl.selectedSegmentIndex = SGLosslessSoulseekTabTransfers;
        [self tabChanged:self.tabControl];
    }
}

@end

UIViewController *SGLosslessSoulseekPage(void) {
    return [SGLosslessSoulseekViewController new];
}