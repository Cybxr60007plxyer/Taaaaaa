#import "SGFeedbackPage.h"
#import <MessageUI/MessageUI.h>
#import "Core/SGCore.h"
#import "Redesigned/Kit/SGRKit.h"

static NSString *const kSGFeedbackRecipientEmail = @"isnotspotify@gmail.com";

@interface SGFeedbackPage () <UITextViewDelegate, MFMailComposeViewControllerDelegate>
@end

@implementation SGFeedbackPage {
    UISegmentedControl *_modeSwitch;
    UITextField *_titleField;
    UITextView *_detailsView;
    UILabel *_placeholderLabel;
    UISwitch *_includeDeviceSwitch;
    NSArray<NSString *> *_areas;
    NSMutableArray<UIButton *> *_areaButtons;
    NSInteger _selectedArea;
    UIButton *_submitButton;
    UILabel *_statusLabel;
}

- (void)viewDidLoad {
    [super viewDidLoad];
    self.view.backgroundColor = SGRNeutralField();
    self.overrideUserInterfaceStyle = UIUserInterfaceStyleDark;

    _areas = @[ @"Player", @"Home", @"Lyrics", @"UI / Glass", @"Other" ];
    _areaButtons = [NSMutableArray array];
    _selectedArea = 0;

    [self buildHeader];
    [self buildForm];
}

- (void)buildHeader {
    UILabel *title = [UILabel new];
    title.text = @"Report / Suggest";
    title.font = SGRFont(UIFontTextStyleTitle2, UIFontWeightBold, UIContentSizeCategoryExtraLarge);
    title.textColor = SGRPrimary();
    title.translatesAutoresizingMaskIntoConstraints = NO;
    [self.view addSubview:title];

    SGRGlyphButton *closeBtn = [SGRGlyphButton buttonWithSymbol:@"xmark" pointSize:16 title:@"Close"];
    closeBtn.translatesAutoresizingMaskIntoConstraints = NO;
    __weak typeof(self) weakSelf = self;
    closeBtn.onTap = ^{
        [weakSelf dismissViewControllerAnimated:YES completion:nil];
    };
    [self.view addSubview:closeBtn];

    [NSLayoutConstraint activateConstraints:@[
        [title.topAnchor constraintEqualToAnchor:self.view.safeAreaLayoutGuide.topAnchor constant:16],
        [title.leadingAnchor constraintEqualToAnchor:self.view.leadingAnchor constant:SGRSideMargin],
        [closeBtn.centerYAnchor constraintEqualToAnchor:title.centerYAnchor],
        [closeBtn.trailingAnchor constraintEqualToAnchor:self.view.trailingAnchor constant:-SGRSideMargin],
    ]];
}

- (void)buildForm {
    _modeSwitch = [[UISegmentedControl alloc] initWithItems:@[ @"Bug", @"Suggestion" ]];
    _modeSwitch.selectedSegmentIndex = 0;
    _modeSwitch.translatesAutoresizingMaskIntoConstraints = NO;
    [_modeSwitch addTarget:self action:@selector(modeChanged) forControlEvents:UIControlEventValueChanged];
    [self.view addSubview:_modeSwitch];

    UIView *card = [UIView new];
    card.backgroundColor = SGRElevated(SGRNeutralField());
    card.layer.cornerRadius = SGRRadiusCard;
    card.layer.cornerCurve = kCACornerCurveContinuous;
    card.translatesAutoresizingMaskIntoConstraints = NO;
    [self.view addSubview:card];

    _titleField = [UITextField new];
    _titleField.placeholder = @"Short summary";
    _titleField.textColor = SGRPrimary();
    _titleField.font = SGRFont(UIFontTextStyleHeadline, UIFontWeightSemibold, UIContentSizeCategoryLarge);
    _titleField.translatesAutoresizingMaskIntoConstraints = NO;
    [card addSubview:_titleField];

    UIView *line = [UIView new];
    line.backgroundColor = SGRHairline();
    line.translatesAutoresizingMaskIntoConstraints = NO;
    [card addSubview:line];

    _detailsView = [UITextView new];
    _detailsView.backgroundColor = UIColor.clearColor;
    _detailsView.textColor = SGRPrimary();
    _detailsView.font = SGRFont(UIFontTextStyleBody, UIFontWeightRegular, UIContentSizeCategoryLarge);
    _detailsView.delegate = self;
    _detailsView.translatesAutoresizingMaskIntoConstraints = NO;
    [card addSubview:_detailsView];

    _placeholderLabel = [UILabel new];
    _placeholderLabel.text = @"What happened or what do you want added";
    _placeholderLabel.textColor = SGRTertiary();
    _placeholderLabel.font = _detailsView.font;
    _placeholderLabel.translatesAutoresizingMaskIntoConstraints = NO;
    [_detailsView addSubview:_placeholderLabel];

    UIScrollView *chipScroll = [UIScrollView new];
    chipScroll.showsHorizontalScrollIndicator = NO;
    chipScroll.translatesAutoresizingMaskIntoConstraints = NO;
    [self.view addSubview:chipScroll];

    UIStackView *chipStack = [UIStackView new];
    chipStack.axis = UILayoutConstraintAxisHorizontal;
    chipStack.spacing = 8;
    chipStack.translatesAutoresizingMaskIntoConstraints = NO;
    [chipScroll addSubview:chipStack];

    for (NSUInteger i = 0; i < _areas.count; i++) {
        UIButton *chip = [UIButton buttonWithType:UIButtonTypeSystem];
        chip.tag = (NSInteger)i;
        [chip setTitle:_areas[i] forState:UIControlStateNormal];
        chip.titleLabel.font = SGRFont(UIFontTextStyleSubheadline, UIFontWeightSemibold, UIContentSizeCategoryLarge);
        chip.layer.cornerRadius = 15;
        chip.layer.cornerCurve = kCACornerCurveContinuous;
        chip.contentEdgeInsets = UIEdgeInsetsMake(7, 14, 7, 14);
        [chip addTarget:self action:@selector(areaTapped:) forControlEvents:UIControlEventTouchUpInside];
        [chipStack addArrangedSubview:chip];
        [_areaButtons addObject:chip];
    }
    [self refreshChips];

    UILabel *deviceLabel = [UILabel new];
    deviceLabel.text = @"Attach iOS & app version";
    deviceLabel.textColor = SGRSecondary();
    deviceLabel.font = SGRFont(UIFontTextStyleSubheadline, UIFontWeightRegular, UIContentSizeCategoryLarge);
    deviceLabel.translatesAutoresizingMaskIntoConstraints = NO;
    [self.view addSubview:deviceLabel];

    _includeDeviceSwitch = [UISwitch new];
    _includeDeviceSwitch.on = YES;
    _includeDeviceSwitch.onTintColor = SGRAccent();
    _includeDeviceSwitch.translatesAutoresizingMaskIntoConstraints = NO;
    [self.view addSubview:_includeDeviceSwitch];

    _submitButton = [UIButton buttonWithType:UIButtonTypeSystem];
    [_submitButton setTitle:@"Send to Email" forState:UIControlStateNormal];
    [_submitButton setTitleColor:UIColor.blackColor forState:UIControlStateNormal];
    _submitButton.titleLabel.font = SGRFont(UIFontTextStyleHeadline, UIFontWeightBold, UIContentSizeCategoryLarge);
    _submitButton.backgroundColor = SGRAccent();
    _submitButton.layer.cornerRadius = SGRActionHeight / 2;
    _submitButton.layer.cornerCurve = kCACornerCurveContinuous;
    _submitButton.translatesAutoresizingMaskIntoConstraints = NO;
    [_submitButton addTarget:self action:@selector(submitTapped) forControlEvents:UIControlEventTouchUpInside];
    [self.view addSubview:_submitButton];

    _statusLabel = [UILabel new];
    _statusLabel.textColor = SGRAccent();
    _statusLabel.font = SGRFont(UIFontTextStyleFootnote, UIFontWeightMedium, UIContentSizeCategoryLarge);
    _statusLabel.textAlignment = NSTextAlignmentCenter;
    _statusLabel.translatesAutoresizingMaskIntoConstraints = NO;
    [self.view addSubview:_statusLabel];

    [NSLayoutConstraint activateConstraints:@[
        [_modeSwitch.topAnchor constraintEqualToAnchor:self.view.safeAreaLayoutGuide.topAnchor constant:64],
        [_modeSwitch.leadingAnchor constraintEqualToAnchor:self.view.leadingAnchor constant:SGRSideMargin],
        [_modeSwitch.trailingAnchor constraintEqualToAnchor:self.view.trailingAnchor constant:-SGRSideMargin],

        [card.topAnchor constraintEqualToAnchor:_modeSwitch.bottomAnchor constant:16],
        [card.leadingAnchor constraintEqualToAnchor:self.view.leadingAnchor constant:SGRSideMargin],
        [card.trailingAnchor constraintEqualToAnchor:self.view.trailingAnchor constant:-SGRSideMargin],
        [card.heightAnchor constraintEqualToConstant:190],

        [_titleField.topAnchor constraintEqualToAnchor:card.topAnchor constant:12],
        [_titleField.leadingAnchor constraintEqualToAnchor:card.leadingAnchor constant:14],
        [_titleField.trailingAnchor constraintEqualToAnchor:card.trailingAnchor constant:-14],

        [line.topAnchor constraintEqualToAnchor:_titleField.bottomAnchor constant:10],
        [line.leadingAnchor constraintEqualToAnchor:card.leadingAnchor constant:14],
        [line.trailingAnchor constraintEqualToAnchor:card.trailingAnchor constant:-14],
        [line.heightAnchor constraintEqualToConstant:1],

        [_detailsView.topAnchor constraintEqualToAnchor:line.bottomAnchor constant:8],
        [_detailsView.leadingAnchor constraintEqualToAnchor:card.leadingAnchor constant:10],
        [_detailsView.trailingAnchor constraintEqualToAnchor:card.trailingAnchor constant:-10],
        [_detailsView.bottomAnchor constraintEqualToAnchor:card.bottomAnchor constant:-10],

        [_placeholderLabel.topAnchor constraintEqualToAnchor:_detailsView.topAnchor constant:8],
        [_placeholderLabel.leadingAnchor constraintEqualToAnchor:_detailsView.leadingAnchor constant:5],

        [chipScroll.topAnchor constraintEqualToAnchor:card.bottomAnchor constant:14],
        [chipScroll.leadingAnchor constraintEqualToAnchor:self.view.leadingAnchor constant:SGRSideMargin],
        [chipScroll.trailingAnchor constraintEqualToAnchor:self.view.trailingAnchor constant:-SGRSideMargin],
        [chipScroll.heightAnchor constraintEqualToConstant:34],

        [chipStack.topAnchor constraintEqualToAnchor:chipScroll.topAnchor],
        [chipStack.bottomAnchor constraintEqualToAnchor:chipScroll.bottomAnchor],
        [chipStack.leadingAnchor constraintEqualToAnchor:chipScroll.leadingAnchor],
        [chipStack.trailingAnchor constraintEqualToAnchor:chipScroll.trailingAnchor],
        [chipStack.heightAnchor constraintEqualToAnchor:chipScroll.heightAnchor],

        [deviceLabel.topAnchor constraintEqualToAnchor:chipScroll.bottomAnchor constant:18],
        [deviceLabel.leadingAnchor constraintEqualToAnchor:self.view.leadingAnchor constant:SGRSideMargin],
        [_includeDeviceSwitch.centerYAnchor constraintEqualToAnchor:deviceLabel.centerYAnchor],
        [_includeDeviceSwitch.trailingAnchor constraintEqualToAnchor:self.view.trailingAnchor constant:-SGRSideMargin],

        [_submitButton.topAnchor constraintEqualToAnchor:deviceLabel.bottomAnchor constant:24],
        [_submitButton.leadingAnchor constraintEqualToAnchor:self.view.leadingAnchor constant:SGRSideMargin],
        [_submitButton.trailingAnchor constraintEqualToAnchor:self.view.trailingAnchor constant:-SGRSideMargin],
        [_submitButton.heightAnchor constraintEqualToConstant:SGRActionHeight],

        [_statusLabel.topAnchor constraintEqualToAnchor:_submitButton.bottomAnchor constant:10],
        [_statusLabel.leadingAnchor constraintEqualToAnchor:self.view.leadingAnchor constant:SGRSideMargin],
        [_statusLabel.trailingAnchor constraintEqualToAnchor:self.view.trailingAnchor constant:-SGRSideMargin],
    ]];
}

- (void)modeChanged {
    BOOL isBug = (_modeSwitch.selectedSegmentIndex == 0);
    _titleField.placeholder = isBug ? @"Bug title" : @"Feature idea";
    _placeholderLabel.text = isBug ? @"Steps to reproduce and what broke" : @"How it should work and where";
}

- (void)areaTapped:(UIButton *)sender {
    _selectedArea = sender.tag;
    [self refreshChips];
}

- (void)refreshChips {
    for (UIButton *chip in _areaButtons) {
        BOOL active = (chip.tag == _selectedArea);
        chip.backgroundColor = active ? SGRPrimary() : SGRSolidGlassFill();
        [chip setTitleColor:(active ? UIColor.blackColor : SGRPrimary()) forState:UIControlStateNormal];
    }
}

- (void)textViewDidChange:(UITextView *)textView {
    _placeholderLabel.hidden = (textView.text.length > 0);
}

- (void)submitTapped {
    NSString *type = (_modeSwitch.selectedSegmentIndex == 0) ? @"BUG" : @"SUGGESTION";
    NSString *area = _areas[(NSUInteger)_selectedArea];
    NSString *summary = _titleField.text.length ? _titleField.text : @"Untitled";
    NSString *bodyText = _detailsView.text.length ? _detailsView.text : @"No extra details";

    NSString *subject = [NSString stringWithFormat:@"[Taurus %@] (%@) %@", type, area, summary];
    NSMutableString *report = [NSMutableString stringWithFormat:@"Type: %@\nArea: %@\nSummary: %@\n\n%@", type, area, summary, bodyText];
    if (_includeDeviceSwitch.isOn) {
        NSString *appVer = NSBundle.mainBundle.infoDictionary[@"CFBundleShortVersionString"] ?: @"?";
        NSString *iosVer = UIDevice.currentDevice.systemVersion ?: @"?";
        NSString *model = UIDevice.currentDevice.model ?: @"?";
        [report appendFormat:@"\n\nDevice: %@ | iOS %@ | Spotify %@", model, iosVer, appVer];
    }

    UIPasteboard.generalPasteboard.string = report;

    if ([MFMailComposeViewController canSendMail]) {
        MFMailComposeViewController *mail = [MFMailComposeViewController new];
        mail.mailComposeDelegate = self;
        [mail setToRecipients:@[ kSGFeedbackRecipientEmail ]];
        [mail setSubject:subject];
        [mail setMessageBody:report isHTML:NO];
        [self presentViewController:mail animated:YES completion:nil];
        _statusLabel.text = @"Opening Mail compose...";
        return;
    }

    NSString *encodedSubject = [subject stringByAddingPercentEncodingWithAllowedCharacters:NSCharacterSet.URLQueryAllowedCharacterSet] ?: @"";
    NSString *encodedBody = [report stringByAddingPercentEncodingWithAllowedCharacters:NSCharacterSet.URLQueryAllowedCharacterSet] ?: @"";
    NSURL *mailtoURL = [NSURL URLWithString:[NSString stringWithFormat:@"mailto:%@?subject=%@&body=%@", kSGFeedbackRecipientEmail, encodedSubject, encodedBody]];
    if (mailtoURL && [UIApplication.sharedApplication canOpenURL:mailtoURL]) {
        [UIApplication.sharedApplication openURL:mailtoURL options:@{} completionHandler:nil];
        _statusLabel.text = @"Copied & opened mail app";
    } else {
        _statusLabel.text = @"Copied report (no mail app configured)";
    }
}

- (void)mailComposeController:(MFMailComposeViewController *)controller didFinishWithResult:(MFMailComposeResult)result error:(NSError *)error {
    [controller dismissViewControllerAnimated:YES completion:nil];
    if (error) {
        _statusLabel.text = @"Mail error (report copied to clipboard)";
    } else if (result == MFMailComposeResultSent) {
        _statusLabel.text = @"Sent to isnotspotify@gmail.com";
    } else if (result == MFMailComposeResultSaved) {
        _statusLabel.text = @"Saved to mail drafts (report copied)";
    } else {
        _statusLabel.text = @"Report copied to clipboard";
    }
}

@end