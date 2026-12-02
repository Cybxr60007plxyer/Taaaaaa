#import "Shared/LosslessSoulseek/LosslessSoulseek.h"
#import "Shared/Player/PlayerState.h"
#import "Shared/Player/SGLastTrack.h"

@interface SGLosslessSoulseekPageController : UIViewController <UITableViewDataSource, UITableViewDelegate, UITextFieldDelegate>
@property (nonatomic, assign) SGLosslessSoulseekTab activeTab;
@property (nonatomic, strong) UISegmentedControl *segmentedControl;
@property (nonatomic, strong) UITextField *searchField;
@property (nonatomic, strong) UITableView *tableView;
@property (nonatomic, strong) NSArray<NSDictionary<NSString *, id> *> *searchResults;
@end

@implementation SGLosslessSoulseekPageController

- (void)viewDidLoad {
    [super viewDidLoad];
    self.title = @"Lossless & Soulseek";
    self.view.backgroundColor = UIColor.blackColor;
    self.overrideUserInterfaceStyle = UIUserInterfaceStyleDark;

    self.navigationItem.rightBarButtonItems = @[
        [[UIBarButtonItem alloc] initWithTitle:@"Account"
                                         style:UIBarButtonItemStylePlain
                                        target:self
                                        action:@selector(openAccountTapped)],
        [[UIBarButtonItem alloc] initWithTitle:@"Downloads"
                                         style:UIBarButtonItemStylePlain
                                        target:self
                                        action:@selector(openDownloadsTapped)]
    ];

    self.segmentedControl = [[UISegmentedControl alloc] initWithItems:@[@"Search", @"Rules", @"Transfers"]];
    self.segmentedControl.selectedSegmentIndex = self.activeTab;
    [self.segmentedControl addTarget:self action:@selector(tabChanged:) forControlEvents:UIControlEventValueChanged];
    self.segmentedControl.translatesAutoresizingMaskIntoConstraints = NO;
    [self.view addSubview:self.segmentedControl];

    self.searchField = [UITextField new];
    self.searchField.placeholder = @"Track title (blank = playing track)";
    self.searchField.returnKeyType = UIReturnKeySearch;
    self.searchField.delegate = self;
    self.searchField.textColor = UIColor.whiteColor;
    self.searchField.backgroundColor = [UIColor colorWithWhite:1.0 alpha:0.08];
    self.searchField.layer.cornerRadius = 10.0;
    self.searchField.leftView = [[UIView alloc] initWithFrame:CGRectMake(0, 0, 12, 36)];
    self.searchField.leftViewMode = UITextFieldViewModeAlways;
    self.searchField.translatesAutoresizingMaskIntoConstraints = NO;
    [self.view addSubview:self.searchField];

    self.tableView = [[UITableView alloc] initWithFrame:CGRectZero style:UITableViewStyleInsetGrouped];
    self.tableView.backgroundColor = UIColor.blackColor;
    self.tableView.dataSource = self;
    self.tableView.delegate = self;
    self.tableView.translatesAutoresizingMaskIntoConstraints = NO;
    [self.view addSubview:self.tableView];

    UILayoutGuide *safe = self.view.safeAreaLayoutGuide;
    [NSLayoutConstraint activateConstraints:@[
        [self.segmentedControl.topAnchor constraintEqualToAnchor:safe.topAnchor constant:10],
        [self.segmentedControl.leadingAnchor constraintEqualToAnchor:safe.leadingAnchor constant:16],
        [self.segmentedControl.trailingAnchor constraintEqualToAnchor:safe.trailingAnchor constant:-16],

        [self.searchField.topAnchor constraintEqualToAnchor:self.segmentedControl.bottomAnchor constant:10],
        [self.searchField.leadingAnchor constraintEqualToAnchor:safe.leadingAnchor constant:16],
        [self.searchField.trailingAnchor constraintEqualToAnchor:safe.trailingAnchor constant:-16],
        [self.searchField.heightAnchor constraintEqualToConstant:38],

        [self.tableView.topAnchor constraintEqualToAnchor:self.searchField.bottomAnchor constant:8],
        [self.tableView.leadingAnchor constraintEqualToAnchor:self.view.leadingAnchor],
        [self.tableView.trailingAnchor constraintEqualToAnchor:self.view.trailingAnchor],
        [self.tableView.bottomAnchor constraintEqualToAnchor:self.view.bottomAnchor]
    ]];

    self.searchResults = [[SGLosslessSoulseekManager sharedManager] searchCandidatesForQuery:@""];
    [self updateSearchBarVisibility];

    [NSNotificationCenter.defaultCenter addObserver:self
                                             selector:@selector(handleManagerUpdate:)
                                                 name:SGLosslessSoulseekDidUpdateNotification
                                               object:nil];
}

- (void)dealloc {
    [NSNotificationCenter.defaultCenter removeObserver:self];
}

- (void)handleManagerUpdate:(NSNotification *)note {
    #pragma unused(note)
    dispatch_async(dispatch_get_main_queue(), ^{
        [self.tableView reloadData];
    });
}

- (void)updateSearchBarVisibility {
    BOOL showSearch = (self.activeTab == SGLosslessSoulseekTabSearch);
    self.searchField.hidden = !showSearch;
}

- (void)tabChanged:(UISegmentedControl *)sender {
    self.activeTab = (SGLosslessSoulseekTab)sender.selectedSegmentIndex;
    [self updateSearchBarVisibility];
    if (self.activeTab == SGLosslessSoulseekTabSearch) {
        self.searchResults = [[SGLosslessSoulseekManager sharedManager] searchCandidatesForQuery:self.searchField.text ?: @""];
    } else if (self.activeTab == SGLosslessSoulseekTabTransfers) {
        [[SGLosslessSoulseekManager sharedManager] refreshLocalLosslessFiles];
    }
    [self.tableView reloadData];
}

- (BOOL)textFieldShouldReturn:(UITextField *)textField {
    [textField resignFirstResponder];
    self.searchResults = [[SGLosslessSoulseekManager sharedManager] searchCandidatesForQuery:textField.text ?: @""];
    [self.tableView reloadData];
    return YES;
}

- (void)openAccountTapped {
    [[SGLosslessSoulseekManager sharedManager] openSoulseekAccountPage];
}

- (void)openDownloadsTapped {
    [[SGLosslessSoulseekManager sharedManager] openSavedDownloadsPage];
}

- (void)downloadCurrentPlayingTrack {
    SPTPlayerState *state = SGPlayerState();
    NSString *title = state.track.trackTitle;
    NSString *artist = state.track.artistName;
    double duration = state.duration;
    if (!title.length) {
        UIAlertController *alert = [UIAlertController alertControllerWithTitle:@"No Playing Track"
                                                                     message:@"Play a track in Spotify first or enter a title in Search."
                                                              preferredStyle:UIAlertControllerStyleAlert];
        [alert addAction:[UIAlertAction actionWithTitle:@"OK" style:UIAlertActionStyleDefault handler:nil]];
        [self presentViewController:alert animated:YES completion:nil];
        return;
    }

    SGShownTrack *shown = SGShownTrackNow();
    NSString *uri = shown.current ? shown.uri : SGURIString(state.track.URI);
    NSString *album = shown.current ? shown.album : nil;

    void (^launchWithCover)(UIImage *) = ^(UIImage *cover) {
        [[SGLosslessSoulseekManager sharedManager] startDownloadForTitle:title
                                                                artist:artist
                                                                 album:album
                                                                   uri:uri
                                                              duration:duration
                                                              coverImg:cover];
        self.segmentedControl.selectedSegmentIndex = SGLosslessSoulseekTabTransfers;
        [self tabChanged:self.segmentedControl];
    };

    if (shown.current) {
        SGShownTrackArtwork(shown, launchWithCover);
    } else {
        launchWithCover(nil);
    }
}

#pragma mark - UITableViewDataSource

- (NSInteger)numberOfSectionsInTableView:(UITableView *)tableView {
    #pragma unused(tableView)
    if (self.activeTab == SGLosslessSoulseekTabSearch) return 2;
    if (self.activeTab == SGLosslessSoulseekTabRules) return 2;
    return 2;
}

- (NSString *)tableView:(UITableView *)tableView titleForHeaderInSection:(NSInteger)section {
    #pragma unused(tableView)
    if (self.activeTab == SGLosslessSoulseekTabSearch) {
        return section == 0 ? @"Quick Download" : @"Soulseek Candidates";
    }
    if (self.activeTab == SGLosslessSoulseekTabRules) {
        return section == 0 ? @"Format & Swap Rules" : @"Account & Folder";
    }
    return section == 0 ? @"Active & Recent Transfers" : @"Documents/Lossless Files";
}

- (NSInteger)tableView:(UITableView *)tableView numberOfRowsInSection:(NSInteger)section {
    #pragma unused(tableView)
    SGLosslessSoulseekManager *mgr = [SGLosslessSoulseekManager sharedManager];
    if (self.activeTab == SGLosslessSoulseekTabSearch) {
        return section == 0 ? 1 : (NSInteger)self.searchResults.count;
    }
    if (self.activeTab == SGLosslessSoulseekTabRules) {
        return section == 0 ? 4 : 2;
    }
    return section == 0 ? MAX(1, (NSInteger)mgr.transfers.count) : MAX(1, (NSInteger)mgr.localLosslessFiles.count);
}

- (UITableViewCell *)tableView:(UITableView *)tableView cellForRowAtIndexPath:(NSIndexPath *)indexPath {
    UITableViewCell *cell = [tableView dequeueReusableCellWithIdentifier:@"SGLosslessCell"];
    if (!cell) {
        cell = [[UITableViewCell alloc] initWithStyle:UITableViewCellStyleSubtitle reuseIdentifier:@"SGLosslessCell"];
    }
    cell.backgroundColor = [UIColor colorWithWhite:1.0 alpha:0.05];
    cell.textLabel.textColor = UIColor.whiteColor;
    cell.detailTextLabel.textColor = UIColor.lightGrayColor;
    cell.accessoryView = nil;
    cell.accessoryType = UITableViewCellAccessoryNone;

    SGLosslessSoulseekManager *mgr = [SGLosslessSoulseekManager sharedManager];

    if (self.activeTab == SGLosslessSoulseekTabSearch) {
        if (indexPath.section == 0) {
            SPTPlayerState *state = SGPlayerState();
            NSString *playing = state.track.trackTitle.length ? [NSString stringWithFormat:@"%@ — %@", state.track.trackTitle, state.track.artistName ?: @""] : @"No song playing";
            cell.textLabel.text = @"Download Playing Track from Soulseek";
            cell.detailTextLabel.text = playing;
            cell.accessoryType = UITableViewCellAccessoryDisclosureIndicator;
            return cell;
        }
        NSDictionary *item = self.searchResults[indexPath.row];
        cell.textLabel.text = [NSString stringWithFormat:@"%@ (%@)", item[@"title"], item[@"format"]];
        cell.detailTextLabel.text = [NSString stringWithFormat:@"%@ · %@ · %@", item[@"specs"], item[@"peer"], item[@"speed"]];
        cell.accessoryType = UITableViewCellAccessoryDisclosureIndicator;
        return cell;
    }

    if (self.activeTab == SGLosslessSoulseekTabRules) {
        if (indexPath.section == 0) {
            if (indexPath.row == 0) {
                cell.textLabel.text = @"Prefer FLAC";
                cell.detailTextLabel.text = mgr.preferFLAC ? @"Enabled" : @"Disabled";
                UISwitch *sw = [UISwitch new];
                sw.on = mgr.preferFLAC;
                [sw addTarget:self action:@selector(togglePreferFLAC:) forControlEvents:UIControlEventValueChanged];
                cell.accessoryView = sw;
            } else if (indexPath.row == 1) {
                cell.textLabel.text = @"Prefer ALAC";
                cell.detailTextLabel.text = mgr.preferALAC ? @"Enabled" : @"Disabled";
                UISwitch *sw = [UISwitch new];
                sw.on = mgr.preferALAC;
                [sw addTarget:self action:@selector(togglePreferALAC:) forControlEvents:UIControlEventValueChanged];
                cell.accessoryView = sw;
            } else if (indexPath.row == 2) {
                cell.textLabel.text = @"Auto-Link to Spotify Track";
                cell.detailTextLabel.text = mgr.autoSwapWhenDownloaded ? @"Plays lossless on completion" : @"Store only";
                UISwitch *sw = [UISwitch new];
                sw.on = mgr.autoSwapWhenDownloaded;
                [sw addTarget:self action:@selector(toggleAutoSwap:) forControlEvents:UIControlEventValueChanged];
                cell.accessoryView = sw;
            } else {
                cell.textLabel.text = @"Minimum Bit Depth";
                cell.detailTextLabel.text = [NSString stringWithFormat:@"%ld-bit (tap to toggle 16/24)", (long)mgr.minimumBitDepth];
                cell.accessoryType = UITableViewCellAccessoryDisclosureIndicator;
            }
            return cell;
        }

        if (indexPath.row == 0) {
            cell.textLabel.text = @"Soulseek Account";
            cell.detailTextLabel.text = @"Configure username & password";
            cell.accessoryType = UITableViewCellAccessoryDisclosureIndicator;
        } else {
            cell.textLabel.text = @"Lossless Folder";
            cell.detailTextLabel.text = mgr.losslessFolderPath;
        }
        return cell;
    }

    if (indexPath.section == 0) {
        if (mgr.transfers.count == 0) {
            cell.textLabel.text = @"No active or recent transfers";
            cell.detailTextLabel.text = @"Use Search or the ⋯ menu to download a track";
            return cell;
        }
        SGLosslessSoulseekTransfer *t = mgr.transfers[indexPath.row];
        cell.textLabel.text = t.title;
        cell.detailTextLabel.text = [NSString stringWithFormat:@"%@ · %@", t.format, t.statusText ?: @""];
        return cell;
    }

    if (mgr.localLosslessFiles.count == 0) {
        cell.textLabel.text = @"No lossless files yet";
        cell.detailTextLabel.text = mgr.losslessFolderPath;
        return cell;
    }
    NSDictionary *f = mgr.localLosslessFiles[indexPath.row];
    cell.textLabel.text = f[@"title"];
    cell.detailTextLabel.text = [NSString stringWithFormat:@"%@ · %@ · %@", f[@"ext"], f[@"sizeText"], f[@"fileName"]];
    cell.accessoryType = UITableViewCellAccessoryDisclosureIndicator;
    return cell;
}

- (void)togglePreferFLAC:(UISwitch *)sender {
    [SGLosslessSoulseekManager sharedManager].preferFLAC = sender.on;
}

- (void)togglePreferALAC:(UISwitch *)sender {
    [SGLosslessSoulseekManager sharedManager].preferALAC = sender.on;
}

- (void)toggleAutoSwap:(UISwitch *)sender {
    [SGLosslessSoulseekManager sharedManager].autoSwapWhenDownloaded = sender.on;
}

#pragma mark - UITableViewDelegate

- (void)tableView:(UITableView *)tableView didSelectRowAtIndexPath:(NSIndexPath *)indexPath {
    [tableView deselectRowAtIndexPath:indexPath animated:YES];
    SGLosslessSoulseekManager *mgr = [SGLosslessSoulseekManager sharedManager];

    if (self.activeTab == SGLosslessSoulseekTabSearch) {
        if (indexPath.section == 0) {
            [self downloadCurrentPlayingTrack];
            return;
        }
        NSDictionary *item = self.searchResults[indexPath.row];
        NSString *queryTitle = self.searchField.text.length > 0 ? self.searchField.text : (item[@"title"] ?: @"");
        [mgr startDownloadForTitle:queryTitle
                            artist:item[@"artist"] ?: @""
                             album:nil
                               uri:nil
                          duration:[item[@"duration"] doubleValue]
                          coverImg:nil];
        self.segmentedControl.selectedSegmentIndex = SGLosslessSoulseekTabTransfers;
        [self tabChanged:self.segmentedControl];
        return;
    }

    if (self.activeTab == SGLosslessSoulseekTabRules) {
        if (indexPath.section == 0 && indexPath.row == 3) {
            mgr.minimumBitDepth = (mgr.minimumBitDepth == 24) ? 16 : 24;
            [tableView reloadData];
        } else if (indexPath.section == 1 && indexPath.row == 0) {
            [mgr openSoulseekAccountPage];
        }
        return;
    }

    if (indexPath.section == 1 && mgr.localLosslessFiles.count > 0) {
        [mgr openSavedDownloadsPage];
    }
}

@end

UIViewController *SGLosslessSoulseekPage(void) {
    return [SGLosslessSoulseekPageController new];
}