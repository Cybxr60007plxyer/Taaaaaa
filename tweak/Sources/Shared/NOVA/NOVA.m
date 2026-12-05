#import "NOVA.h"
#import "Settings/SGModPage.h"
#import <AVFoundation/AVFoundation.h>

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

UIViewController *SGNOVAPage(void) {
    SGNOVAEngineInitialize();
    SGModRow *engine = SGStatRow(@"AI brain", ^NSString *{
        return SGNOVAEngineIsReady() ? @"Engine linked · model not loaded" : @"Engine unavailable";
    });
    engine.subtitle = @"The local inference engine is linked. Automatic model download and generation are next";
    engine.symbol = @"cpu";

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

    SGModSection *setup = SGNotedSection(@"NOVA", @[engine, voice, personality, preview],
        @"NOVA's interface and iPhone speech preview are the first layer. The downloaded GGUF model is not connected to Taurus yet, so this does not generate AI replies yet.");
    return [[SGModPage alloc] initWithTitle:@"NOVA" intro:@"Your personal AI DJ. Chill, spontaneous, and built around your music." sections:@[setup] footer:@"Taurus · NOVA"];
}
