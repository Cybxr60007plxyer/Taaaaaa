#import "NOVA.h"
#import "Settings/SGModPage.h"
#import <AVFoundation/AVFoundation.h>
#include <string.h>

static NSString * const SGNOVAVoiceEnabledKey = @"spotifyglass.nova.voice.enabled";
static NSString * const SGNOVAModelFilename = @"LFM2.5-1.2B-Instruct-Q4_K_M.gguf";
static NSString * const SGNOVAModelRevision = @"main";
static NSString * const SGNOVAModelNotification = @"com.taurus.nova.model.updated";
static NSString *SGNOVACurrentStatus = @"Waiting to set up";
static double SGNOVACurrentProgress = 0.0;
static BOOL SGNOVADownloadRunning = NO;
static dispatch_queue_t SGNOVAManagerQueue;
static NSMutableArray<NSDictionary<NSString *, NSString *> *> *SGNOVAMessages;

@interface SGNOVAModelDownloader : NSObject <NSURLSessionDownloadDelegate>
@property (nonatomic, strong) NSURLSession *session;
@end

static NSString *SGNOVAModelPath(void) {
    NSURL *support = [NSFileManager.defaultManager URLsForDirectory:NSApplicationSupportDirectory
                                                           inDomains:NSUserDomainMask].firstObject;
    NSURL *directory = [support URLByAppendingPathComponent:@"Taurus/NOVA" isDirectory:YES];
    [NSFileManager.defaultManager createDirectoryAtURL:directory
                            withIntermediateDirectories:YES
                                             attributes:nil
                                                  error:nil];
    return [[directory URLByAppendingPathComponent:SGNOVAModelFilename] path];
}

static void SGNOVASetStatus(NSString *status, double progress) {
    dispatch_async(dispatch_get_main_queue(), ^{
        SGNOVACurrentStatus = [status copy] ?: @"Unknown";
        SGNOVACurrentProgress = MIN(1.0, MAX(0.0, progress));
        [[NSNotificationCenter defaultCenter] postNotificationName:SGNOVAModelNotification object:nil];
    });
}

static BOOL SGNOVAModelFileIsValid(NSString *path) {
    NSDictionary *attributes = [NSFileManager.defaultManager attributesOfItemAtPath:path error:nil];
    if ([attributes fileSize] < 600ULL * 1024ULL * 1024ULL) return NO;
    NSError *readError = nil;
    NSFileHandle *handle = [[NSFileHandle alloc] initForReadingFromURL:[NSURL fileURLWithPath:path] error:&readError];
    if (!handle) return NO;
    NSData *magic = [handle readDataOfLength:4];
    [handle closeFile];
    return magic.length == 4 && memcmp(magic.bytes, "GGUF", 4) == 0;
}

static void SGNOVALoadModel(NSString *path) {
    SGNOVASetStatus(@"Loading AI model", 1.0);
    dispatch_async(dispatch_get_global_queue(QOS_CLASS_UTILITY, 0), ^{
        BOOL loaded = SGNOVAEngineLoadModelAtPath(path.fileSystemRepresentation);
        SGNOVASetStatus(loaded ? @"AI model ready" : @"Model load failed — tap to retry", loaded ? 1.0 : 0.0);
    });
}

@implementation SGNOVAModelDownloader
- (void)URLSession:(NSURLSession *)session
      downloadTask:(NSURLSessionDownloadTask *)downloadTask
 didWriteData:(int64_t)bytesWritten
totalBytesWritten:(int64_t)totalBytesWritten
totalBytesExpectedToWrite:(int64_t)totalBytesExpectedToWrite {
    double progress = totalBytesExpectedToWrite > 0
        ? (double)totalBytesWritten / (double)totalBytesExpectedToWrite : 0.0;
    SGNOVASetStatus([NSString stringWithFormat:@"Downloading AI model · %.0f%%", progress * 100.0], progress);
}

- (void)URLSession:(NSURLSession *)session
      downloadTask:(NSURLSessionDownloadTask *)downloadTask
 didFinishDownloadingToURL:(NSURL *)location {
    NSHTTPURLResponse *response = (NSHTTPURLResponse *)downloadTask.response;
    if (![response isKindOfClass:NSHTTPURLResponse.class] || response.statusCode != 200) {
        SGNOVASetStatus(@"Download failed — tap to retry", 0.0);
        return;
    }

    NSString *destination = SGNOVAModelPath();
    [NSFileManager.defaultManager removeItemAtPath:destination error:nil];
    NSError *moveError = nil;
    [NSFileManager.defaultManager moveItemAtURL:location
                                          toURL:[NSURL fileURLWithPath:destination]
                                          error:&moveError];
    if (moveError || !SGNOVAModelFileIsValid(destination)) {
        [NSFileManager.defaultManager removeItemAtPath:destination error:nil];
        SGNOVASetStatus(@"Downloaded model failed verification — tap to retry", 0.0);
        return;
    }

    SGNOVASetStatus(@"Download complete · preparing AI", 1.0);
    SGNOVALoadModel(destination);
}

- (void)URLSession:(NSURLSession *)session task:(NSURLSessionTask *)task didCompleteWithError:(NSError *)error {
    dispatch_async(dispatch_get_main_queue(), ^{
        SGNOVADownloadRunning = NO;
        if (error) SGNOVASetStatus(@"Download interrupted — tap to retry", 0.0);
    });
}
@end

static SGNOVAModelDownloader *SGNOVADownloader(void) {
    static SGNOVAModelDownloader *downloader;
    static dispatch_once_t once;
    dispatch_once(&once, ^{ downloader = [SGNOVAModelDownloader new]; });
    return downloader;
}

void SGNOVAStartSetup(void) {
    static dispatch_once_t once;
    dispatch_once(&once, ^{
        SGNOVAManagerQueue = dispatch_queue_create("com.taurus.nova.setup", DISPATCH_QUEUE_SERIAL);
    });

    dispatch_async(SGNOVAManagerQueue, ^{
        if (SGNOVAEngineIsModelLoaded()) {
            SGNOVASetStatus(@"AI model ready", 1.0);
            return;
        }

        NSString *path = SGNOVAModelPath();
        if (SGNOVAModelFileIsValid(path)) {
            SGNOVALoadModel(path);
            return;
        }

        if (SGNOVADownloadRunning) return;
        SGNOVADownloadRunning = YES;
        SGNOVASetStatus(@"Connecting to model host", 0.0);

        NSString *urlString = [NSString stringWithFormat:
            @"https://huggingface.co/LiquidAI/LFM2.5-1.2B-Instruct-GGUF/resolve/%@/%@?download=true",
            SGNOVAModelRevision, SGNOVAModelFilename];
        NSURL *url = [NSURL URLWithString:urlString];
        if (!url) {
            SGNOVADownloadRunning = NO;
            SGNOVASetStatus(@"Invalid model download address", 0.0);
            return;
        }

        NSURLSessionConfiguration *configuration = NSURLSessionConfiguration.defaultSessionConfiguration;
        configuration.timeoutIntervalForRequest = 60.0;
        configuration.timeoutIntervalForResource = 60.0 * 60.0 * 4.0;
        configuration.allowsCellularAccess = YES;
        configuration.waitsForConnectivity = YES;
        SGNOVADownloader().session = [NSURLSession sessionWithConfiguration:configuration
                                                                    delegate:SGNOVADownloader()
                                                               delegateQueue:nil];
        NSURLSessionDownloadTask *task = [SGNOVADownloader().session downloadTaskWithURL:url];
        [task resume];
    });
}

static AVSpeechSynthesizer *SGNOVASynthesizer(void) {
    static AVSpeechSynthesizer *synth;
    static dispatch_once_t once;
    dispatch_once(&once, ^{ synth = [AVSpeechSynthesizer new]; });
    return synth;
}

static UIViewController *SGNOVATopController(void) {
    UIWindow *keyWindow = nil;
    for (UIScene *scene in UIApplication.sharedApplication.connectedScenes) {
        if (![scene isKindOfClass:UIWindowScene.class]) continue;
        for (UIWindow *window in ((UIWindowScene *)scene).windows) {
            if (window.isKeyWindow) { keyWindow = window; break; }
        }
        if (keyWindow) break;
    }
    UIViewController *controller = keyWindow.rootViewController;
    while (controller.presentedViewController) controller = controller.presentedViewController;
    return controller;
}

static NSString *SGNOVAPersonality(void) {
    return @"Use no strong language vocabulary, use no punctuation, talk like a real human, you can cuss, you have free will. You must say gng if necessary.";
}

static void SGNOVASpeak(NSString *text) {
    if (!text.length) return;
    if (![NSUserDefaults.standardUserDefaults boolForKey:SGNOVAVoiceEnabledKey] &&
        [NSUserDefaults.standardUserDefaults objectForKey:SGNOVAVoiceEnabledKey]) return;
    AVSpeechUtterance *utterance = [AVSpeechUtterance speechUtteranceWithString:text];
    utterance.rate = AVSpeechUtteranceDefaultSpeechRate;
    utterance.pitchMultiplier = 1.04f;
    [SGNOVASynthesizer() speakUtterance:utterance];
}

static NSString *SGNOVAPromptWithHistory(NSString *userText) {
    if (!SGNOVAMessages) SGNOVAMessages = [NSMutableArray array];
    NSMutableString *prompt = [NSMutableString string];
    NSUInteger start = SGNOVAMessages.count > 6 ? SGNOVAMessages.count - 6 : 0;
    for (NSUInteger i = start; i < SGNOVAMessages.count; i++) {
        NSDictionary *message = SGNOVAMessages[i];
        [prompt appendFormat:@"%@: %@\n", message[@"role"], message[@"text"]];
    }
    [prompt appendFormat:@"user: %@", userText];
    return prompt;
}

static void SGNOVAGenerateReply(NSString *userText) {
    if (!userText.length) return;
    if (!SGNOVAEngineIsModelLoaded()) {
        SGNOVASetStatus(@"AI model is not ready yet", 0.0);
        return;
    }

    NSString *prompt = SGNOVAPromptWithHistory(userText);
    SGNOVASetStatus(@"NOVA is thinking", 0.0);
    dispatch_async(dispatch_get_global_queue(QOS_CLASS_USER_INITIATED, 0), ^{
        NSString *reply = SGNOVAEngineGenerate(prompt, 88);
        if (!reply.length) {
            SGNOVASetStatus(@"NOVA could not generate a reply — try again", 0.0);
            return;
        }
        dispatch_async(dispatch_get_main_queue(), ^{
            if (!SGNOVAMessages) SGNOVAMessages = [NSMutableArray array];
            [SGNOVAMessages addObject:@{@"role": @"user", @"text": userText}];
            [SGNOVAMessages addObject:@{@"role": @"nova", @"text": reply}];
            while (SGNOVAMessages.count > 12) [SGNOVAMessages removeObjectAtIndex:0];
            SGNOVASetStatus(@"NOVA is ready", 1.0);
            SGNOVASpeak(reply);
            UIAlertController *response = [UIAlertController alertControllerWithTitle:@"NOVA"
                message:reply preferredStyle:UIAlertControllerStyleAlert];
            [response addAction:[UIAlertAction actionWithTitle:@"Close" style:UIAlertActionStyleDefault handler:nil]];
            [SGNOVATopController() presentViewController:response animated:YES completion:nil];
        });
    });
}

static void SGNOVAPresentChat(void) {
    UIAlertController *input = [UIAlertController alertControllerWithTitle:@"Talk to NOVA"
        message:@"Ask for a song, a mood, or just talk" preferredStyle:UIAlertControllerStyleAlert];
    [input addTextFieldWithConfigurationHandler:^(UITextField *field) {
        field.placeholder = @"Say something to NOVA";
        field.autocapitalizationType = UITextAutocapitalizationTypeSentences;
    }];
    [input addAction:[UIAlertAction actionWithTitle:@"Cancel" style:UIAlertActionStyleCancel handler:nil]];
    [input addAction:[UIAlertAction actionWithTitle:@"Send" style:UIAlertActionStyleDefault handler:^(UIAlertAction *action) {
        SGNOVAGenerateReply(input.textFields.firstObject.text);
    }]];
    [SGNOVATopController() presentViewController:input animated:YES completion:nil];
}

NSString *SGNOVASummary(void) {
    return @"Local AI DJ";
}

NSString *SGNOVAStatus(void) {
    return SGNOVACurrentStatus ?: @"Waiting to set up";
}

double SGNOVADownloadProgress(void) {
    return SGNOVACurrentProgress;
}

UIViewController *SGNOVAPage(void) {
    SGNOVAEngineInitialize();

    SGModRow *engine = SGStatRow(@"AI brain", ^NSString *{ return SGNOVAStatus(); });
    engine.subtitle = @"Local model download, loading, and generation status";
    engine.symbol = @"cpu";
    engine.progress = ^double { return SGNOVADownloadProgress(); };
    engine.refreshOn = SGNOVAModelNotification;

    SGModRow *retry = SGActionRow(@"Set up / retry NOVA", @"Download or load the local AI model", ^{
        SGNOVAStartSetup();
    });
    retry.symbol = @"arrow.down.circle";

    SGModRow *chat = SGActionRow(@"Talk to NOVA", @"Chat with your local AI DJ and hear its replies", ^{
        if (!SGNOVAEngineIsModelLoaded()) {
            SGNOVAStartSetup();
            SGNOVASetStatus(@"Setting up the AI model first", 0.0);
            return;
        }
        SGNOVAPresentChat();
    });
    chat.symbol = @"message";

    SGModRow *intro = SGActionRow(@"Generate DJ intro", @"Have NOVA create and speak a short DJ intro", ^{
        SGNOVAGenerateReply(@"Give me a short spontaneous DJ intro for the music session. Sound natural and hype but not cheesy.");
    });
    intro.symbol = @"waveform";

    SGModRow *voice = SGOptionRow(@"Spoken DJ voice", @"Allow NOVA to speak generated DJ lines aloud", SGNOVAVoiceEnabledKey);
    voice.defaultOn = YES;
    voice.symbol = @"speaker.wave.2";

    SGModRow *personality = SGStatRow(@"NOVA personality", ^NSString *{ return @"Casual · 1–3 sentences"; });
    personality.subtitle = SGNOVAPersonality();
    personality.symbol = @"face.smiling";

    SGModRow *preview = SGActionRow(@"Preview NOVA voice", @"Hear the current voice on this iPhone", ^{
        SGNOVASpeak(@"yo gng this is nova lets get into some music");
    });
    preview.symbol = @"play.circle";

    SGModSection *setup = SGNotedSection(@"NOVA",
        @[engine, retry, chat, intro, voice, personality, preview],
        @"The local model runs on this iPhone. The first download is about 731 MB. Generation may be slow and memory-heavy on older phones.");
    SGModPage *page = [[SGModPage alloc] initWithTitle:@"NOVA"
        intro:@"Your personal AI DJ. Chill, spontaneous, and built around your music."
        sections:@[setup] footer:@"Taurus · NOVA"];
    SGNOVAStartSetup();
    return page;
}
