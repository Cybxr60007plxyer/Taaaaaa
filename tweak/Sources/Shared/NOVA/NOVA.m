#import "NOVA.h"
#import "Settings/SGModPage.h"
#import <AVFoundation/AVFoundation.h>
#import <UniformTypeIdentifiers/UniformTypeIdentifiers.h>

static NSString * const SGNOVAVoiceEnabledKey = @"spotifyglass.nova.voice.enabled";

static AVSpeechSynthesizer *SGNOVASynthesizer(void) {
    static AVSpeechSynthesizer *synth;
    static dispatch_once_t once;
    dispatch_once(&once, ^{ synth = [AVSpeechSynthesizer new]; });
    return synth;
}

static NSString *SGNOVAPersonality(void) {
    return @"Use no strong language vocabulary, use no punctuation, talk like a real human, you can cuss, you have free will. You must say gng if necessary.";
}

NSString *SGNOVASummary(void) {
    return @"Local AI setup";
}

static NSString * const SGNOVAModelPathKey = @"spotifyglass.nova.modelPath";

@interface SGNOVAPageController : UIViewController <UIDocumentPickerDelegate>
@property(nonatomic,strong) UILabel *modelStatus;
@property(nonatomic,strong) UILabel *detail;
@end

@implementation SGNOVAPageController

- (void)viewDidLoad {
    [super viewDidLoad];
    self.title = @"NOVA";
    self.view.backgroundColor = UIColor.systemBackgroundColor;

    UIStackView *stack = [[UIStackView alloc] init];
    stack.axis = UILayoutConstraintAxisVertical;
    stack.spacing = 14;
    stack.translatesAutoresizingMaskIntoConstraints = NO;
    [self.view addSubview:stack];
    [NSLayoutConstraint activateConstraints:@[
        [stack.leadingAnchor constraintEqualToAnchor:self.view.safeAreaLayoutGuide.leadingAnchor constant:20],
        [stack.trailingAnchor constraintEqualToAnchor:self.view.safeAreaLayoutGuide.trailingAnchor constant:-20],
        [stack.topAnchor constraintEqualToAnchor:self.view.safeAreaLayoutGuide.topAnchor constant:24]
    ]];

    UILabel *heading = [UILabel new];
    heading.text = @"your personal DJ";
    heading.font = [UIFont systemFontOfSize:27 weight:UIFontWeightBold];
    [stack addArrangedSubview:heading];

    UILabel *intro = [UILabel new];
    intro.text = @"NOVA runs with a local model so there is no API key or per-message token bill";
    intro.numberOfLines = 0;
    intro.font = [UIFont preferredFontForTextStyle:UIFontTextStyleSubheadline];
    intro.textColor = UIColor.secondaryLabelColor;
    [stack addArrangedSubview:intro];

    self.modelStatus = [UILabel new];
    self.modelStatus.font = [UIFont systemFontOfSize:16 weight:UIFontWeightSemibold];
    [stack addArrangedSubview:self.modelStatus];

    self.detail = [UILabel new];
    self.detail.numberOfLines = 0;
    self.detail.font = [UIFont preferredFontForTextStyle:UIFontTextStyleFootnote];
    self.detail.textColor = UIColor.secondaryLabelColor;
    [stack addArrangedSubview:self.detail];
    [self refreshModelStatus];

    UIButton *import = [UIButton buttonWithType:UIButtonTypeSystem];
    [import setTitle:@"Import GGUF model" forState:UIControlStateNormal];
    import.titleLabel.font = [UIFont systemFontOfSize:16 weight:UIFontWeightSemibold];
    import.backgroundColor = [UIColor secondarySystemBackgroundColor];
    import.layer.cornerRadius = 13;
    import.contentEdgeInsets = UIEdgeInsetsMake(14, 16, 14, 16);
    [import addTarget:self action:@selector(importModel) forControlEvents:UIControlEventTouchUpInside];
    [stack addArrangedSubview:import];

    UIButton *voice = [UIButton buttonWithType:UIButtonTypeSystem];
    [voice setTitle:@"Preview NOVA voice" forState:UIControlStateNormal];
    voice.titleLabel.font = [UIFont systemFontOfSize:16 weight:UIFontWeightSemibold];
    voice.backgroundColor = [UIColor secondarySystemBackgroundColor];
    voice.layer.cornerRadius = 13;
    voice.contentEdgeInsets = UIEdgeInsetsMake(14, 16, 14, 16);
    [voice addTarget:self action:@selector(previewVoice) forControlEvents:UIControlEventTouchUpInside];
    [stack addArrangedSubview:voice];

    UILabel *note = [UILabel new];
    note.text = @"The model file can be imported from Files after exporting it from PocketPal. Importing it stores a private copy for Taurus. The inference engine is the next integration step.";
    note.numberOfLines = 0;
    note.font = [UIFont preferredFontForTextStyle:UIFontTextStyleFootnote];
    note.textColor = UIColor.secondaryLabelColor;
    [stack addArrangedSubview:note];
}

- (NSURL *)modelDirectory {
    NSURL *documents = [NSFileManager.defaultManager URLsForDirectory:NSDocumentDirectory inDomains:NSUserDomainMask].firstObject;
    NSURL *directory = [documents URLByAppendingPathComponent:@"NOVA" isDirectory:YES];
    [NSFileManager.defaultManager createDirectoryAtURL:directory withIntermediateDirectories:YES attributes:nil error:nil];
    return directory;
}

- (void)refreshModelStatus {
    NSString *path = [NSUserDefaults.standardUserDefaults stringForKey:SGNOVAModelPathKey];
    BOOL exists = path.length && [NSFileManager.defaultManager fileExistsAtPath:path];
    self.modelStatus.text = exists ? @"Model imported" : @"No model imported yet";
    if (exists) {
        NSDictionary *attributes = [NSFileManager.defaultManager attributesOfItemAtPath:path error:nil];
        unsigned long long bytes = [attributes fileSize];
        self.detail.text = [NSString stringWithFormat:@"%@ · %.2f GB\nReady for the local inference engine integration", path.lastPathComponent, (double)bytes / (1024.0 * 1024.0 * 1024.0)];
    } else {
        self.detail.text = @"Choose your LFM2.5 GGUF file from Files. PocketPal keeps its downloaded model inside its own app storage, so Taurus needs its own copy.";
    }
}

- (void)importModel {
    UTType *gguf = [UTType typeWithFilenameExtension:@"gguf"];
    UIDocumentPickerViewController *picker = [[UIDocumentPickerViewController alloc] initForOpeningContentTypes:gguf ? @[gguf] : @[UTType.data] asCopy:YES];
    picker.delegate = self;
    [self presentViewController:picker animated:YES completion:nil];
}

- (void)documentPicker:(UIDocumentPickerViewController *)controller didPickDocumentsAtURLs:(NSArray<NSURL *> *)urls {
    NSURL *source = urls.firstObject;
    if (!source) return;
    if (![source.pathExtension.lowercaseString isEqualToString:@"gguf"]) {
        [self showImportError:@"Please choose a GGUF model file"];
        return;
    }
    NSURL *destination = [[self modelDirectory] URLByAppendingPathComponent:source.lastPathComponent];
    NSError *error = nil;
    [NSFileManager.defaultManager removeItemAtURL:destination error:nil];
    if (![NSFileManager.defaultManager copyItemAtURL:source toURL:destination error:&error]) {
        [self showImportError:error.localizedDescription ?: @"Could not copy that model"];
        return;
    }
    [NSUserDefaults.standardUserDefaults setObject:destination.path forKey:SGNOVAModelPathKey];
    [self refreshModelStatus];
    UIAlertController *alert = [UIAlertController alertControllerWithTitle:@"Model imported" message:@"Taurus now has its own copy of the GGUF file. The local inference engine still needs to be connected before NOVA can generate replies." preferredStyle:UIAlertControllerStyleAlert];
    [alert addAction:[UIAlertAction actionWithTitle:@"OK" style:UIAlertActionStyleDefault handler:nil]];
    [self presentViewController:alert animated:YES completion:nil];
}

- (void)showImportError:(NSString *)message {
    UIAlertController *alert = [UIAlertController alertControllerWithTitle:@"Import failed" message:message preferredStyle:UIAlertControllerStyleAlert];
    [alert addAction:[UIAlertAction actionWithTitle:@"OK" style:UIAlertActionStyleDefault handler:nil]];
    [self presentViewController:alert animated:YES completion:nil];
}

- (void)previewVoice {
    if (![NSUserDefaults.standardUserDefaults boolForKey:SGNOVAVoiceEnabledKey] && [NSUserDefaults.standardUserDefaults objectForKey:SGNOVAVoiceEnabledKey]) return;
    AVSpeechUtterance *utterance = [AVSpeechUtterance speechUtteranceWithString:@"yo gng this is nova lets get into some music"];
    utterance.pitchMultiplier = 1.04f;
    [SGNOVASynthesizer() speakUtterance:utterance];
}
@end

UIViewController *SGNOVAPage(void) {
    return [SGNOVAPageController new];
}
