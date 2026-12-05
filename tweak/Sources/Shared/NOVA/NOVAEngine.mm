#import "NOVA.h"
#include <llama.h>

static BOOL SGNOVAReady = NO;
static BOOL SGNOVAModelLoaded = NO;
static dispatch_once_t SGNOVAInitOnce;
static struct llama_model *SGNOVAModel = NULL;
static struct llama_context *SGNOVAContext = NULL;
static dispatch_queue_t SGNOVAEngineQueue;

BOOL SGNOVAEngineInitialize(void) {
    dispatch_once(&SGNOVAInitOnce, ^{
        llama_backend_init();
        SGNOVAEngineQueue = dispatch_queue_create("com.taurus.nova.engine", DISPATCH_QUEUE_SERIAL);
        SGNOVAReady = YES;
    });
    return SGNOVAReady;
}

BOOL SGNOVAEngineLoadModelAtPath(const char *path) {
    if (!path || !path[0] || !SGNOVAEngineInitialize()) return NO;
    __block BOOL loaded = NO;
    dispatch_sync(SGNOVAEngineQueue, ^{
        if (SGNOVAModelLoaded && SGNOVAModel && SGNOVAContext) {
            loaded = YES;
            return;
        }

        struct llama_model_params modelParams = llama_model_default_params();
        modelParams.n_gpu_layers = llama_supports_gpu_offload() ? 99 : 0;
        modelParams.load_mode = LLAMA_LOAD_MODE_MMAP;

        SGNOVAModel = llama_model_load_from_file(path, modelParams);
        if (!SGNOVAModel) return;

        struct llama_context_params contextParams = llama_context_default_params();
        // Keep the initial context deliberately small for phones with limited RAM.
        contextParams.n_ctx = 1024;
        contextParams.n_batch = 128;
        contextParams.n_ubatch = 128;
        contextParams.n_threads = 4;
        contextParams.n_threads_batch = 4;
        contextParams.offload_kqv = true;

        SGNOVAContext = llama_init_from_model(SGNOVAModel, contextParams);
        if (!SGNOVAContext) {
            llama_model_free(SGNOVAModel);
            SGNOVAModel = NULL;
            return;
        }

        SGNOVAModelLoaded = YES;
        loaded = YES;
    });
    return loaded;
}

BOOL SGNOVAEngineIsReady(void) {
    return SGNOVAReady;
}

BOOL SGNOVAEngineIsModelLoaded(void) {
    return SGNOVAModelLoaded && SGNOVAModel != NULL && SGNOVAContext != NULL;
}
