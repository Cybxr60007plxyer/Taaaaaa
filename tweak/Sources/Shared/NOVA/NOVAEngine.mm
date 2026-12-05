#import "NOVA.h"
#include <llama.h>

static BOOL SGNOVAReady = NO;
static dispatch_once_t SGNOVAInitOnce;

BOOL SGNOVAEngineInitialize(void) {
    dispatch_once(&SGNOVAInitOnce, ^{
        llama_backend_init();
        SGNOVAReady = YES;
    });
    return SGNOVAReady;
}

BOOL SGNOVAEngineIsReady(void) {
    return SGNOVAReady;
}
