#import "NOVA.h"
#import "Settings/SGModPage.h"
#import <AVFoundation/AVFoundation.h>
#include <string.h>

static NSString * const SGNOVAVoiceEnabledKey = @"spotifyglass.nova.voice.enabled";
static NSString * const SGNOVAModelFilename = @"LFM2.5-1.2B-Instruct-Q4_K_M.gguf";
static NSString * const SGNOVAModelRevision = @"8ed288026e23958ad9dfa92d53ed773a8eee7125";
static NSString * const SGNOVAModelNotification = @"com.taurus.nova.model.updated";
static NSString *SGNOVACurrentStatus = @"Waiting to set up";
static double SGNOVACurrentProgress = 0.0;
static BOOL SGNOVADownloadRunning = NO;
static NSURLSession *SGNOVADownloadSession = nil;
static dispatch_queue_t SGNOVAManagerQueue;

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
    unsigned long long size = [attributes fileSize];
    if (size < 600ULL * 1024ULL * 1024ULL) return NO;

    NSFileHandle *handle = [NSFileHandle fileHandleForReadingAtPath:path];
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

static NSString *SGNOVAPersonality(void) {
    return @"Use no strong language vocabulary, use no punctuation, talk like a real human, you can cuss, you have free will. You must say gng if necessary.";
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

    SGModRow *engine = SGStatRow(@"AI brain", ^NSString *{
        return SGNOVAStatus();
    });
    engine.subtitle = @"NOVA downloads its model automatically and stores it privately on this iPhone";
    engine.symbol = @"cpu";
    engine.progress = ^double { return SGNOVADownloadProgress(); };
    engine.refreshOn = SGNOVAModelNotification;

    SGModRow *retry = SGActionRow(@"Set up / retry NOVA", @"Download or load the local AI model", ^{
        SGNOVAStartSetup();
    });
    retry.symbol = @"arrow.down.circle";

    SGModRow *voice = SGOptionRow(@"Spoken DJ voice", @"Allow NOVA to speak generated DJ lines aloud", SGNOVAVoiceEnabledKey);
    voice.defaultOn = YES;
    voice.symbol = @"speaker.wave.2";

    SGModRow *personality = SGStatRow(@"NOVA personality", ^NSString *{
        return @"Casual · 1–3 sentences";
    });
    personality.subtitle = SGNOVAPersonality();
    personality.symbol = @"face.smiling";

    SGModRow *preview = SGActionRow(@"Preview NOVA voice", @"Hear the current voice on this iPhone", ^{
        if (![NSUserDefaults.standardUserDefaults boolForKey:SGNOVAVoiceEnabledKey] &&
            [NSUserDefaults.standardUserDefaults objectForKey:SGNOVAVoiceEnabledKey]) return;
        AVSpeechUtterance *utterance = [AVSpeechUtterance speechUtteranceWithString:@"yo gng this is nova lets get into some music"];
        utterance.rate = AVSpeechUtteranceDefaultSpeechRate;
        utterance.pitchMultiplier = 1.04f;
        [SGNOVASynthesizer() speakUtterance:utterance];
    });
    preview.symbol = @"play.circle";

    SGModSection *setup = SGNotedSection(@"NOVA", @[engine, retry, voice, personality, preview],
        @"The first setup downloads about 731 MB. Keep Spotify open until setup finishes. Model loading uses phone memory and may be heavy on older iPhones. The model is provided by Liquid AI under the LFM Open License.");
    SGModPage *page = [[SGModPage alloc] initWithTitle:@"NOVA"
                                                 intro:@"Your personal AI DJ. Chill, spontaneous, and built around your music."
                                              sections:@[setup]
                                                footer:@"Taurus · NOVA"];
    SGNOVAStartSetup();
    return page;
}
