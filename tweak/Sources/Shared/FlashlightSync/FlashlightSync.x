
#import <UIKit/UIKit.h>
#import <AVFoundation/AVFoundation.h>
#import <AudioToolbox/AudioToolbox.h>
#import <mach/mach_time.h>
#import <stdatomic.h>
#import <math.h>
#import <string.h>

#import "FlashlightSync.h"
#import "Settings/SGModPage.h"
#import "Shared/Audio/SGAudioPipeline.h"

NSNotificationName const SGFlashlightSyncDidChangeNotification =
    @"spotifyglass.flashlight.didChange";

enum {
    SGFlashSourceSpotify = 0,
    SGFlashSourceMicrophone = 1,
    SGFlashSourceBoth = 2,
    SGFlashMonoFrames = 4096
};

static atomic_bool sg_flashEnabled = false;
static atomic_bool sg_flashActive = true;
static atomic_int sg_flashSource = SGFlashSourceBoth;
static atomic_uint sg_flashGeneration = 0;
static atomic_uint_fast64_t sg_lastSpotifyAudio = 0;
static atomic_uint_fast64_t sg_flashSampleRateBits = 0;
static atomic_uint_fast64_t sg_flashLayout = 0;

static _Atomic(float) sg_flashSensitivity = 1.0f;
static _Atomic(float) sg_flashIntensity = 0.8f;

static SGMusicAnalyzer sg_spotifyAnalyzer;
static SGMusicAnalyzer sg_microphoneAnalyzer;

static float sg_flashMono[SGFlashMonoFrames];
static double sg_flashTicksPerSecond = 1.0;

static AVCaptureDevice *sg_flashDevice;
static AVAudioEngine *sg_micEngine;
static dispatch_source_t sg_micWatchdog;

static BOOL sg_micPermissionPending;
static BOOL sg_micPermissionDenied;
static BOOL sg_savedAudioSession;

static NSString *sg_savedCategory;
static NSString *sg_savedMode;
static AVAudioSessionCategoryOptions sg_savedOptions;

static NSString *sg_flashStatus = @"Off";

#pragma mark - Atomic helpers

static void SGFlashStoreDouble(atomic_uint_fast64_t *slot,
                               double value) {
    uint64_t bits = 0;
    memcpy(&bits, &value, sizeof(bits));
    atomic_store(slot, bits);
}

static double SGFlashLoadDouble(atomic_uint_fast64_t *slot) {
    uint64_t bits = atomic_load(slot);
    double value = 0;
    memcpy(&value, &bits, sizeof(value));
    return value;
}

static void SGFlashSetStatus(NSString *status) {
    if (!NSThread.isMainThread) {
        dispatch_async(dispatch_get_main_queue(), ^{
            SGFlashSetStatus(status);
        });
        return;
    }

    if ([sg_flashStatus isEqualToString:status]) return;

    sg_flashStatus = [status copy];

    [NSNotificationCenter.defaultCenter
        postNotificationName:SGFlashlightSyncDidChangeNotification
        object:nil];
}

NSString *SGFlashlightSyncStatus(void) {
    return sg_flashStatus ?: @"Unavailable";
}

BOOL SGFlashlightSyncSpotifyEnabled(void) {
    return atomic_load(&sg_flashEnabled) &&
           atomic_load(&sg_flashActive) &&
           atomic_load(&sg_flashSource) != SGFlashSourceMicrophone;
}

#pragma mark - Torch

static AVCaptureDevice *SGFlashGetDevice(void) {
    if (sg_flashDevice) return sg_flashDevice;

    sg_flashDevice =
        [AVCaptureDevice defaultDeviceWithMediaType:AVMediaTypeVideo];

    return sg_flashDevice;
}

static void SGFlashTorchOff(void) {
    AVCaptureDevice *device = SGFlashGetDevice();

    if (!device || !device.hasTorch) return;

    NSError *error = nil;

    if (![device lockForConfiguration:&error]) return;

    if (device.torchMode != AVCaptureTorchModeOff) {
        device.torchMode = AVCaptureTorchModeOff;
    }

    [device unlockForConfiguration];
}

static void SGFlashPulse(float intensity) {
    if (!NSThread.isMainThread) {
        dispatch_async(dispatch_get_main_queue(), ^{
            SGFlashPulse(intensity);
        });
        return;
    }

    if (!atomic_load(&sg_flashEnabled) ||
        !atomic_load(&sg_flashActive)) return;

    AVCaptureDevice *device = SGFlashGetDevice();

    if (!device || !device.hasTorch) {
        SGFlashSetStatus(@"Rear flashlight unavailable");
        return;
    }

    float maximum = atomic_load(&sg_flashIntensity);

    float level = MAX(0.10f,
                      MIN(1.0f, maximum * MAX(0.30f, intensity)));

    NSError *error = nil;

    if (![device lockForConfiguration:&error]) {
        SGFlashSetStatus(@"Flashlight configuration failed");
        return;
    }

    BOOL success =
        [device setTorchModeOnWithLevel:level error:&error];

    [device unlockForConfiguration];

    if (!success) {
        SGFlashSetStatus(@"Flashlight unavailable");
        return;
    }

    unsigned generation =
        atomic_fetch_add(&sg_flashGeneration, 1) + 1;

    dispatch_after(
        dispatch_time(DISPATCH_TIME_NOW,
                      (int64_t)(0.095 * NSEC_PER_SEC)),
        dispatch_get_main_queue(), ^{
            if (generation != atomic_load(&sg_flashGeneration))
                return;

            SGFlashTorchOff();
        });
}

void SGFlashlightSyncTestPulse(void) {
    SGFlashPulse(1.0f);
}

#pragma mark - Music event routing

static void SGFlashReceiveEvent(const SGMusicEvent *event,
                                BOOL spotifySource) {
    if (!event) return;

    if (event->kind != SGMusicEventKick &&
        event->kind != SGMusicEventSnare) return;

    if (!atomic_load(&sg_flashEnabled) ||
        !atomic_load(&sg_flashActive)) return;

    int source = atomic_load(&sg_flashSource);

    if (spotifySource) {
        if (source == SGFlashSourceMicrophone) return;
    } else {
        if (source == SGFlashSourceSpotify) return;

        if (source == SGFlashSourceBoth) {
            uint64_t last = atomic_load(&sg_lastSpotifyAudio);
            uint64_t now = mach_absolute_time();

            if (last &&
                (double)(now - last) / sg_flashTicksPerSecond < 1.2) {
                return;
            }
        }
    }

    float sensitivity = atomic_load(&sg_flashSensitivity);

    if (event->intensity < 0.08f / MAX(0.2f, sensitivity))
        return;

    float intensity = event->intensity;

    dispatch_async(dispatch_get_main_queue(), ^{
        SGFlashPulse(intensity);
    });
}

static void SGSpotifyEmit(const SGMusicEvent *event,
                          void *context) {
    SGFlashReceiveEvent(event, YES);
}

static void SGMicrophoneEmit(const SGMusicEvent *event,
                             void *context) {
    SGFlashReceiveEvent(event, NO);
}

#pragma mark - Spotify audio pipeline

static inline float SGFlashReadSample(const void *data,
                                      UInt32 index,
                                      UInt32 bytes,
                                      BOOL isFloat,
                                      UInt32 fraction) {
    if (bytes == 4) {
        if (isFloat) return ((const float *)data)[index];

        int32_t value = ((const int32_t *)data)[index];

        return fraction
            ? (float)((double)value / (double)(1u << fraction))
            : (float)(value / 2147483648.0);
    }

    return ((const int16_t *)data)[index] / 32768.0f;
}

static void SGFlashPrepare(AudioUnit unit) {
    AudioStreamBasicDescription format = {0};
    UInt32 size = sizeof(format);

    OSStatus status = AudioUnitGetProperty(
        unit,
        kAudioUnitProperty_StreamFormat,
        kAudioUnitScope_Output,
        0,
        &format,
        &size
    );

    if (status != noErr ||
        format.mFormatID != kAudioFormatLinearPCM ||
        format.mSampleRate <= 0) {
        atomic_store(&sg_flashLayout, 0);
        return;
    }

    UInt32 bytes = format.mBitsPerChannel / 8;

    if ((bytes != 2 && bytes != 4) ||
        format.mChannelsPerFrame < 1) {
        atomic_store(&sg_flashLayout, 0);
        return;
    }

    SGFlashStoreDouble(&sg_flashSampleRateBits,
                       format.mSampleRate);

    uint64_t layout =
        (uint64_t)format.mFormatFlags |
        ((uint64_t)(format.mChannelsPerFrame & 0xffff) << 32) |
        ((uint64_t)bytes << 48);

    atomic_store(&sg_flashLayout, layout);
    atomic_fetch_add(&sg_flashGeneration, 1);
}

static OSStatus SGFlashRendered(
    void *context,
    AudioUnitRenderActionFlags *flags,
    const AudioTimeStamp *timestamp,
    UInt32 bus,
    UInt32 frames,
    AudioBufferList *data
) {
    if (!flags ||
        !(*flags & kAudioUnitRenderAction_PostRender) ||
        bus != 0 ||
        !data ||
        !frames) return noErr;

    if (!SGFlashlightSyncSpotifyEnabled()) return noErr;

    if (*flags & kAudioUnitRenderAction_OutputIsSilence)
        return noErr;

    uint64_t layout = atomic_load(&sg_flashLayout);

    UInt32 formatFlags = (UInt32)layout;
    UInt32 channels = (UInt32)(layout >> 32) & 0xffff;
    UInt32 bytes = (UInt32)(layout >> 48);

    BOOL isFloat = (formatFlags & kAudioFormatFlagIsFloat) != 0;
    BOOL split = (formatFlags & kAudioFormatFlagIsNonInterleaved) != 0;

    UInt32 fraction =
        (formatFlags & kLinearPCMFormatFlagsSampleFractionMask) >>
        kLinearPCMFormatFlagsSampleFractionShift;

    if ((bytes != 2 && bytes != 4) || channels < 1)
        return noErr;

    BOOL fits = split
        ? data->mNumberBuffers == channels
        : data->mNumberBuffers == 1 &&
          data->mBuffers[0].mNumberChannels == channels;

    for (UInt32 b = 0; fits && b < data->mNumberBuffers; b++) {
        fits = data->mBuffers[b].mData &&
            data->mBuffers[b].mDataByteSize ==
            frames * bytes * (split ? 1 : channels);
    }

    if (!fits) return noErr;

    double rate = SGFlashLoadDouble(&sg_flashSampleRateBits);

    if (rate <= 0) return noErr;

    static double previousRate;
    static unsigned previousGeneration;

    unsigned generation = atomic_load(&sg_flashGeneration);

    if (rate != previousRate ||
        generation != previousGeneration) {
        SGMusicAnalyzerReset(
            &sg_spotifyAnalyzer,
            rate,
            1.0 / sg_flashTicksPerSecond
        );

        previousRate = rate;
        previousGeneration = generation;
    }

    atomic_store(&sg_lastSpotifyAudio, mach_absolute_time());

    const void *left = data->mBuffers[0].mData;

    const void *right =
        split && channels > 1
        ? data->mBuffers[1].mData
        : left;

    UInt32 stride = split ? 1 : channels;
    UInt32 rightOffset = !split && channels > 1 ? 1 : 0;

    uint64_t hostTime =
        timestamp &&
        (timestamp->mFlags & kAudioTimeStampHostTimeValid)
        ? timestamp->mHostTime
        : mach_absolute_time();

    for (UInt32 done = 0; done < frames;) {
        UInt32 count = MIN(
            frames - done,
            (UInt32)SGFlashMonoFrames
        );

        for (UInt32 i = 0; i < count; i++) {
            UInt32 at = (done + i) * stride;

            float l = SGFlashReadSample(
                left, at, bytes, isFloat, fraction
            );

            float r = SGFlashReadSample(
                right, at + rightOffset,
                bytes, isFloat, fraction
            );

            sg_flashMono[i] = 0.5f * (l + r);
        }

        uint64_t chunkTime =
            hostTime +
            (uint64_t)(done / rate / sg_flashTicksPerSecond);

        SGMusicAnalyzerProcess(
            &sg_spotifyAnalyzer,
            sg_flashMono,
            count,
            chunkTime,
            SGSpotifyEmit,
            NULL
        );

        done += count;
    }

    return noErr;
}

#pragma mark - Microphone fallback

static void SGFlashStopMicrophone(void);

static void SGFlashStartMicrophone(void) {
    if (!atomic_load(&sg_flashEnabled) ||
        !atomic_load(&sg_flashActive)) return;

    if (atomic_load(&sg_flashSource) == SGFlashSourceSpotify)
        return;

    if (sg_micEngine.isRunning || sg_micPermissionPending)
        return;

    AVAudioSession *session = AVAudioSession.sharedInstance;

    if (session.recordPermission ==
        AVAudioSessionRecordPermissionDenied) {
        sg_micPermissionDenied = YES;
        SGFlashSetStatus(@"Microphone access denied");
        return;
    }

    if (session.recordPermission ==
        AVAudioSessionRecordPermissionUndetermined) {
        sg_micPermissionPending = YES;

        [session requestRecordPermission:^(BOOL granted) {
            dispatch_async(dispatch_get_main_queue(), ^{
                sg_micPermissionPending = NO;
                sg_micPermissionDenied = !granted;

                if (granted) {
                    SGFlashStartMicrophone();
                } else {
                    SGFlashSetStatus(@"Microphone access denied");
                }
            });
        }];

        return;
    }

    if (sg_micPermissionDenied) return;

    if (!sg_savedAudioSession) {
        sg_savedCategory = [session.category copy];
        sg_savedMode = [session.mode copy];
        sg_savedOptions = session.categoryOptions;
        sg_savedAudioSession = YES;
    }

    NSError *error = nil;

    AVAudioSessionCategoryOptions options =
        AVAudioSessionCategoryOptionMixWithOthers |
        AVAudioSessionCategoryOptionDefaultToSpeaker |
        AVAudioSessionCategoryOptionAllowBluetooth |
        AVAudioSessionCategoryOptionAllowBluetoothA2DP;

    if (![session setCategory:AVAudioSessionCategoryPlayAndRecord
                         mode:AVAudioSessionModeDefault
                      options:options
                        error:&error]) {
        SGFlashSetStatus(@"Microphone audio setup failed");
        return;
    }

    if (![session setActive:YES error:&error]) {
        SGFlashSetStatus(@"Microphone activation failed");
        return;
    }

    AVAudioEngine *engine = [AVAudioEngine new];

    AVAudioInputNode *input = engine.inputNode;

    AVAudioFormat *format = [input outputFormatForBus:0];

    if (!format || format.sampleRate <= 0 ||
        format.channelCount == 0) {
        SGFlashSetStatus(@"Microphone input unavailable");
        return;
    }

    [input installTapOnBus:0
                bufferSize:1024
                    format:format
                     block:^(AVAudioPCMBuffer *buffer,
                             AVAudioTime *when) {

        if (!atomic_load(&sg_flashEnabled) ||
            !atomic_load(&sg_flashActive)) return;

        AVAudioFrameCount total = buffer.frameLength;

        float **channels = buffer.floatChannelData;

        if (!channels || !total) return;

        double rate = buffer.format.sampleRate;

        if (sg_microphoneAnalyzer.sampleRate != rate) {
            SGMusicAnalyzerReset(
                &sg_microphoneAnalyzer,
                rate,
                1.0 / sg_flashTicksPerSecond
            );
        }

        uint64_t hostTime =
            when.isHostTimeValid
            ? when.hostTime
            : mach_absolute_time();

        UInt32 channelCount = (UInt32)buffer.format.channelCount;

        for (UInt32 done = 0; done < total;) {
            UInt32 count = MIN(
                (UInt32)(total - done),
                (UInt32)SGFlashMonoFrames
            );

            for (UInt32 i = 0; i < count; i++) {
                float sample = 0;

                for (UInt32 c = 0; c < channelCount; c++) {
                    sample += channels[c][done + i];
                }

                sg_flashMono[i] = sample / MAX(1, channelCount);
            }

            uint64_t chunkTime =
                hostTime +
                (uint64_t)(done / rate / sg_flashTicksPerSecond);

            SGMusicAnalyzerProcess(
                &sg_microphoneAnalyzer,
                sg_flashMono,
                count,
                chunkTime,
                SGMicrophoneEmit,
                NULL
            );

            done += count;
        }
    }];

    [engine prepare];

    if (![engine startAndReturnError:&error]) {
        [input removeTapOnBus:0];
        SGFlashSetStatus(@"Microphone could not start");
        return;
    }

    sg_micEngine = engine;

    SGFlashSetStatus(@"Microphone fallback active");
}

static void SGFlashStopMicrophone(void) {
    if (sg_micEngine) {
        [sg_micEngine.inputNode removeTapOnBus:0];

        if (sg_micEngine.isRunning) {
            [sg_micEngine stop];
        }

        sg_micEngine = nil;
    }

    if (sg_savedAudioSession) {
        AVAudioSession *session = AVAudioSession.sharedInstance;

        [session setCategory:sg_savedCategory
                        mode:sg_savedMode
                     options:sg_savedOptions
                       error:nil];

        [session setActive:YES error:nil];

        sg_savedAudioSession = NO;
    }
}

#pragma mark - Both-source fallback watchdog

static void SGFlashStartWatchdog(void) {
    if (sg_micWatchdog) return;

    sg_micWatchdog = dispatch_source_create(
        DISPATCH_SOURCE_TYPE_TIMER,
        0,
        0,
        dispatch_get_main_queue()
    );

    dispatch_source_set_timer(
        sg_micWatchdog,
        dispatch_time(DISPATCH_TIME_NOW,
                      NSEC_PER_SEC / 2),
        NSEC_PER_SEC / 2,
        NSEC_PER_SEC / 10
    );

    dispatch_source_set_event_handler(sg_micWatchdog, ^{
        if (!atomic_load(&sg_flashEnabled) ||
            !atomic_load(&sg_flashActive) ||
            atomic_load(&sg_flashSource) != SGFlashSourceBoth) {
            SGFlashStopMicrophone();
            return;
        }

        uint64_t last = atomic_load(&sg_lastSpotifyAudio);
        uint64_t now = mach_absolute_time();

        BOOL spotifyRecent =
            last &&
            (double)(now - last) / sg_flashTicksPerSecond < 1.2;

        if (spotifyRecent) {
            SGFlashStopMicrophone();
            SGFlashSetStatus(@"Spotify audio active");
        } else {
            SGFlashStartMicrophone();
        }
    });

    dispatch_resume(sg_micWatchdog);
}

static void SGFlashStopWatchdog(void) {
    if (!sg_micWatchdog) return;

    dispatch_source_cancel(sg_micWatchdog);
    sg_micWatchdog = nil;
}

#pragma mark - Settings

static double SGFlashNumber(NSString *key, double fallback) {
    id value = [NSUserDefaults.standardUserDefaults objectForKey:key];

    return value ? [value doubleValue] : fallback;
}

NSString *SGFlashlightSyncSummary(void) {
    NSUserDefaults *defaults = NSUserDefaults.standardUserDefaults;

    if (![defaults boolForKey:SGKeyFlashlightEnabled])
        return @"Off";

    NSInteger source = SGFlashSourceBoth;

    id stored = [defaults objectForKey:SGKeyFlashlightSource];

    if (stored) source = [stored integerValue];

    switch (source) {
        case SGFlashSourceSpotify:
            return @"Spotify";
        case SGFlashSourceMicrophone:
            return @"Microphone";
        default:
            return @"Spotify + Microphone";
    }
}

void SGFlashlightSyncSettingsChanged(void) {
    NSUserDefaults *defaults = NSUserDefaults.standardUserDefaults;

    BOOL enabled = [defaults boolForKey:SGKeyFlashlightEnabled];

    NSInteger source = SGFlashSourceBoth;

    id storedSource =
        [defaults objectForKey:SGKeyFlashlightSource];

    if (storedSource) source = [storedSource integerValue];

    source = MAX(0, MIN(2, source));

    float sensitivity = (float)SGFlashNumber(
        SGKeyFlashlightSensitivity, 1.0
    );

    float intensity = (float)SGFlashNumber(
        SGKeyFlashlightIntensity, 0.8
    );

    sensitivity = MAX(0.2f, MIN(2.5f, sensitivity));
    intensity = MAX(0.1f, MIN(1.0f, intensity));

    atomic_store(&sg_flashEnabled, enabled);
    atomic_store(&sg_flashSource, (int)source);
    atomic_store(&sg_flashSensitivity, sensitivity);
    atomic_store(&sg_flashIntensity, intensity);

    if (!enabled || !atomic_load(&sg_flashActive)) {
        SGFlashStopWatchdog();
        SGFlashStopMicrophone();

        atomic_fetch_add(&sg_flashGeneration, 1);
        SGFlashTorchOff();

        SGFlashSetStatus(enabled ? @"Paused" : @"Off");
        return;
    }

    if (source == SGFlashSourceSpotify) {
        SGFlashStopWatchdog();
        SGFlashStopMicrophone();
        SGFlashSetStatus(@"Waiting for Spotify audio");
    } else if (source == SGFlashSourceMicrophone) {
        SGFlashStopWatchdog();
        SGFlashStartMicrophone();
    } else {
        SGFlashStartWatchdog();
        SGFlashSetStatus(@"Waiting for audio source");
    }

    [NSNotificationCenter.defaultCenter
        postNotificationName:SGFlashlightSyncDidChangeNotification
        object:nil];
}

#pragma mark - Settings page

UIViewController *SGFlashlightSyncSettingsPage(void) {
    SGModRow *enabled = SGOptionRow(
        @"Enable Flashlight Sync",
        @"Pulse the rear LED along with music.",
        SGKeyFlashlightEnabled
    );

    enabled.symbol = @"flashlight.on.fill";
    enabled.changed = ^(BOOL on) {
        SGFlashlightSyncSettingsChanged();
    };

    SGModRow *source = SGChoiceRow(
        @"Audio source",
        @"Choose where the beat detection comes from.",
        SGKeyFlashlightSource,
        @[@"Spotify", @"Microphone", @"Both"],
        SGFlashSourceBoth
    );

    source.symbol = @"waveform";
    source.chosen = ^(NSInteger index) {
        SGFlashlightSyncSettingsChanged();
    };

    SGModRow *sensitivity = SGSliderRow(
        @"Beat sensitivity",
        @"Higher sensitivity detects quieter beats.",
        0.2,
        2.5,
        0.1,
        ^double {
            return SGFlashNumber(
                SGKeyFlashlightSensitivity, 1.0
            );
        },
        ^(double value) {
            [NSUserDefaults.standardUserDefaults
                setFloat:(float)value
                forKey:SGKeyFlashlightSensitivity];

            SGFlashlightSyncSettingsChanged();
        },
        ^NSString *(double value) {
            return [NSString stringWithFormat:@"%.1fx", value];
        }
    );

    sensitivity.symbol = @"slider.horizontal.3";

    SGModRow *intensity = SGSliderRow(
        @"Flash intensity",
        @"Adjust the brightness of each pulse.",
        0.1,
        1.0,
        0.05,
        ^double {
            return SGFlashNumber(
                SGKeyFlashlightIntensity, 0.8
            );
        },
        ^(double value) {
            [NSUserDefaults.standardUserDefaults
                setFloat:(float)value
                forKey:SGKeyFlashlightIntensity];

            SGFlashlightSyncSettingsChanged();
        },
        ^NSString *(double value) {
            return [NSString stringWithFormat:@"%.0f%%", value * 100];
        }
    );

    intensity.symbol = @"sun.max.fill";

    SGModRow *status = SGStatRow(
        @"Status",
        ^NSString *{
            return SGFlashlightSyncStatus();
        }
    );

    status.symbol = @"waveform.path";
    status.refreshOn = SGFlashlightSyncDidChangeNotification;

    SGModRow *test = SGActionRow(
        @"Test flashlight",
        @"Trigger one flashlight pulse.",
        ^{
            if (!atomic_load(&sg_flashEnabled)) {
                SGFlashSetStatus(@"Enable sync to test");
                return;
            }

            SGFlashlightSyncTestPulse();
        }
    );

    test.symbol = @"flashlight.on.fill";

    return [[SGModPage alloc]
        initWithTitle:@"Flashlight Sync"
        intro:@"Make your iPhone flashlight react to the music."
        sections:@[
            SGNotedSection(
                @"FLASHLIGHT",
                @[enabled, source, sensitivity, intensity],
                @"Both prioritizes Spotify's actual audio output. The microphone takes over when Spotify audio is unavailable."
            ),
            SGSection(
                @"CONTROL",
                @[status, test]
            )
        ]
        footer:@"Microphone mode requires microphone permission. Flashlight availability depends on your iPhone hardware."
    ];
}

#pragma mark - Startup and app lifecycle

%ctor {
    mach_timebase_info_data_t timebase;
    mach_timebase_info(&timebase);

    sg_flashTicksPerSecond =
        (double)timebase.denom / (double)timebase.numer * 1e9;

    static const SGAudioProcessor flashlightProcessor = {
        SGFlashPrepare,
        SGFlashRendered
    };

    if (!SGAudioPipelineRegister(
            SGAudioStageFlashlight,
            &flashlightProcessor)) {
        NSLog(@"[Taurus Flashlight] Spotify audio stage unavailable");
    }

    NSNotificationCenter *center =
        NSNotificationCenter.defaultCenter;

    [center addObserverForName:UIApplicationDidBecomeActiveNotification
                        object:nil
                         queue:NSOperationQueue.mainQueue
                    usingBlock:^(NSNotification *note) {
        atomic_store(&sg_flashActive, true);
        SGFlashlightSyncSettingsChanged();
    }];

    [center addObserverForName:UIApplicationWillResignActiveNotification
                        object:nil
                         queue:NSOperationQueue.mainQueue
                    usingBlock:^(NSNotification *note) {
        atomic_store(&sg_flashActive, false);

        SGFlashStopWatchdog();
        SGFlashStopMicrophone();

        atomic_fetch_add(&sg_flashGeneration, 1);
        SGFlashTorchOff();

        SGFlashSetStatus(@"Paused");
    }];

    dispatch_async(dispatch_get_main_queue(), ^{
        SGFlashlightSyncSettingsChanged();
    });
}
