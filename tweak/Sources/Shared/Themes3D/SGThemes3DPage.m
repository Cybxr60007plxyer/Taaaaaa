#import "SGThemes3DPage.h"
#import "SGTheme3DOverlay.h"

static NSString *const kSG3DThemeEnabledKey = @"com.spotifyglass.taurus.theme3d.enabled";
static NSString *const kSG3DThemeSelectedKey = @"com.spotifyglass.taurus.theme3d.selected";

@interface SGThemes3DPageViewController () <UITableViewDataSource, UITableViewDelegate>
@property (nonatomic, strong) UITableView *tableView;
@property (nonatomic, strong) NSArray<NSString *> *themes;
@property (nonatomic, assign) BOOL themeEnabled;
@property (nonatomic, copy) NSString *selectedTheme;
@end

@implementation SGThemes3DPageViewController

- (void)viewDidLoad {
    [super viewDidLoad];
    self.title = @"3D Themes";
    self.view.backgroundColor = [UIColor blackColor];
    self.themes = [SGTheme3DOverlay availableThemeNames];
    NSUserDefaults *defaults = [NSUserDefaults standardUserDefaults];
    self.themeEnabled = [defaults boolForKey:kSG3DThemeEnabledKey];
    self.selectedTheme = [defaults stringForKey:kSG3DThemeSelectedKey] ?: @"Christmas";

    self.tableView = [[UITableView alloc] initWithFrame:self.view.bounds style:UITableViewStyleInsetGrouped];
    self.tableView.autoresizingMask = UIViewAutoresizingFlexibleWidth | UIViewAutoresizingFlexibleHeight;
    self.tableView.backgroundColor = [UIColor blackColor];
    self.tableView.dataSource = self;
    self.tableView.delegate = self;
    [self.view addSubview:self.tableView];
}

- (void)toggleChanged:(UISwitch *)sender {
    self.themeEnabled = sender.isOn;
    [[NSUserDefaults standardUserDefaults] setBool:self.themeEnabled forKey:kSG3DThemeEnabledKey];
    [SGThemes3DMenu attachOverlayToKeyWindow];
    [self.tableView reloadData];
}

- (NSInteger)numberOfSectionsInTableView:(UITableView *)tableView {
    return 2;
}

- (NSString *)tableView:(UITableView *)tableView titleForHeaderInSection:(NSInteger)section {
    return section == 0 ? @"Animation" : @"Themes";
}

- (NSInteger)tableView:(UITableView *)tableView numberOfRowsInSection:(NSInteger)section {
    return section == 0 ? 1 : (NSInteger)self.themes.count;
}

- (UITableViewCell *)tableView:(UITableView *)tableView cellForRowAtIndexPath:(NSIndexPath *)indexPath {
    UITableViewCell *cell = [tableView dequeueReusableCellWithIdentifier:@"cell"];
    if (!cell) {
        cell = [[UITableViewCell alloc] initWithStyle:UITableViewCellStyleValue1 reuseIdentifier:@"cell"];
        cell.backgroundColor = [UIColor colorWithWhite:0.11 alpha:1.0];
        cell.textLabel.textColor = [UIColor whiteColor];
        cell.detailTextLabel.textColor = [UIColor lightGrayColor];
    }

    if (indexPath.section == 0) {
        cell.textLabel.text = @"Enable 3D Themes";
        cell.detailTextLabel.text = nil;
        cell.accessoryType = UITableViewCellAccessoryNone;
        UISwitch *toggle = [[UISwitch alloc] init];
        toggle.on = self.themeEnabled;
        [toggle addTarget:self action:@selector(toggleChanged:) forControlEvents:UIControlEventValueChanged];
        cell.accessoryView = toggle;
        cell.selectionStyle = UITableViewCellSelectionStyleNone;
    } else {
        NSString *name = self.themes[(NSUInteger)indexPath.row];
        cell.textLabel.text = name;
        cell.accessoryView = nil;
        cell.selectionStyle = UITableViewCellSelectionStyleDefault;
        BOOL isPicked = [name isEqualToString:self.selectedTheme];
        cell.accessoryType = isPicked ? UITableViewCellAccessoryCheckmark : UITableViewCellAccessoryNone;
        cell.detailTextLabel.text = isPicked ? @"Active" : nil;
    }
    return cell;
}

- (void)tableView:(UITableView *)tableView didSelectRowAtIndexPath:(NSIndexPath *)indexPath {
    [tableView deselectRowAtIndexPath:indexPath animated:YES];
    if (indexPath.section != 1) return;
    self.selectedTheme = self.themes[(NSUInteger)indexPath.row];
    [[NSUserDefaults standardUserDefaults] setObject:self.selectedTheme forKey:kSG3DThemeSelectedKey];
    if (!self.themeEnabled) {
        self.themeEnabled = YES;
        [[NSUserDefaults standardUserDefaults] setBool:YES forKey:kSG3DThemeEnabledKey];
    }
    [SGThemes3DMenu attachOverlayToKeyWindow];
    [self.tableView reloadData];
}

@end

@implementation SGThemes3DMenu

+ (UIViewController *)makePageViewController {
    return [[SGThemes3DPageViewController alloc] init];
}

+ (UIWindow *)findBestTargetWindow {
    UIWindow *fallbackWindow = nil;
    for (UIScene *scene in [UIApplication sharedApplication].connectedScenes) {
        if (![scene isKindOfClass:[UIWindowScene class]]) continue;
        UIWindowScene *windowScene = (UIWindowScene *)scene;
        BOOL isForegroundActive = (windowScene.activationState == UISceneActivationStateForegroundActive);
        for (UIWindow *win in windowScene.windows) {
            if (!win || win.isHidden || win.alpha <= 0.01) continue;
            if (isForegroundActive && win.isKeyWindow) {
                return win;
            }
            if (!fallbackWindow) {
                fallbackWindow = win;
            }
        }
    }
    return fallbackWindow;
}

+ (void)attachOverlayToKeyWindow {
    NSUserDefaults *defaults = [NSUserDefaults standardUserDefaults];
    BOOL enabled = [defaults boolForKey:kSG3DThemeEnabledKey];
    NSString *themeName = [defaults stringForKey:kSG3DThemeSelectedKey] ?: @"Christmas";

    UIWindow *targetWindow = [self findBestTargetWindow];
    if (!targetWindow) return;

    [SGTheme3DOverlay applyThemeNamed:themeName toView:targetWindow enabled:enabled];
}

@end
