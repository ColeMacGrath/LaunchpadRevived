/*
 * Based on static decompilation of macOS Tahoe 26.0 beta 3 Dock.app
 * Launchpad, adapted and fixed up by a frontier coding agent.
 * See Bringup/REPRODUCTION.md and Bringup/SUBAGENT_BATCHES.md
 * to reproduce this pipeline with your favorite agent.
 */

#import "LaunchpadMaster.h"
#import <dlfcn.h>

typedef uint32_t (*EC_CARenderImageGetWidth_fn)(void *renderImg);
typedef uint32_t (*EC_CARenderImageGetHeight_fn)(void *renderImg);
typedef CGImageRef (*EC_CARenderImageCopyCGImage_fn)(void *renderImg);
typedef void *(*EC_CARenderRetain_fn)(void *renderObj);

static BOOL ECIsCGImagePtr(void *ptr) {
    if (!ptr) return NO;
    // If ECSizedIconImageCacheRenderObject fell back to CGImageRef when CARenderImageNewMipmapped is unavailable,
    // we detect via dlsym availability (CARenderImageNewMipmapped == NULL).
    static BOOL sUsesCARenderImage = NO;
    static dispatch_once_t onceToken;
    dispatch_once(&onceToken, ^{
        sUsesCARenderImage = (dlsym(RTLD_DEFAULT, "CARenderImageNewMipmapped") != NULL &&
                              dlsym(RTLD_DEFAULT, "CARenderRetain") != NULL &&
                              dlsym(RTLD_DEFAULT, "CARenderRelease") != NULL);
    });
    return !sUsesCARenderImage;
}

static uint32_t ECCARenderWidth(void *img) {
    if (!img) return 0;
    if (ECIsCGImagePtr(img)) {
        return (uint32_t)CGImageGetWidth((CGImageRef)img);
    }
    static EC_CARenderImageGetWidth_fn fn = NULL;
    static dispatch_once_t onceToken;
    dispatch_once(&onceToken, ^{
        fn = (EC_CARenderImageGetWidth_fn)dlsym(RTLD_DEFAULT, "CARenderImageGetWidth");
    });
    return fn ? fn(img) : 0;
}

static uint32_t ECCARenderHeight(void *img) {
    if (!img) return 0;
    if (ECIsCGImagePtr(img)) {
        return (uint32_t)CGImageGetHeight((CGImageRef)img);
    }
    static EC_CARenderImageGetHeight_fn fn = NULL;
    static dispatch_once_t onceToken;
    dispatch_once(&onceToken, ^{
        fn = (EC_CARenderImageGetHeight_fn)dlsym(RTLD_DEFAULT, "CARenderImageGetHeight");
    });
    return fn ? fn(img) : 0;
}

static CGImageRef ECCARenderCopyCGImage(void *img) {
    if (!img) return NULL;
    if (ECIsCGImagePtr(img)) {
        return CGImageRetain((CGImageRef)img);
    }
    static EC_CARenderImageCopyCGImage_fn fn = NULL;
    static dispatch_once_t onceToken;
    dispatch_once(&onceToken, ^{
        fn = (EC_CARenderImageCopyCGImage_fn)dlsym(RTLD_DEFAULT, "CARenderImageCopyCGImage");
    });
    return fn ? fn(img) : NULL;
}

static void *ECCARenderRetain(void *img) {
    if (!img) return NULL;
    if (ECIsCGImagePtr(img)) {
        return NULL;
    }
    static EC_CARenderRetain_fn fn = NULL;
    static dispatch_once_t onceToken;
    dispatch_once(&onceToken, ^{
        fn = (EC_CARenderRetain_fn)dlsym(RTLD_DEFAULT, "CARenderRetain");
    });
    return fn ? fn(img) : NULL;
}

@implementation ECSizedIconImageCacheEntry

- (id)initWithRenderObject:(id)renderObject {
    self = [super init];
    if (self) {
        _render = renderObject;
    }
    return self;
}

- (void)dealloc {
    if (pthread_main_np() == 0) {
        ECSizedIconImageCacheRenderObject *render = _render;
        dispatch_async(dispatch_get_main_queue(), ^{
            [render removeEntry];
        });
    } else {
        [_render removeEntry];
    }
}

- (id)description {
    void *img = [_render image];
    return [NSString stringWithFormat:@"<ECSizedIconImageCacheEntry %p> {width=%d height=%d}",
            self, ECCARenderWidth(img), ECCARenderHeight(img)];
}

- (unsigned int)width {
    return ECCARenderWidth([_render image]);
}

- (unsigned int)height {
    return ECCARenderHeight([_render image]);
}

- (id)image {
    CGImageRef cgImg = ECCARenderCopyCGImage([_render image]);
    return CFBridgingRelease(cgImg);
}

- (void *)CA_copyRenderValue {
    return ECCARenderRetain([_render image]);
}

- (id)replacementObjectForCoder:(id)coder {
    (void)coder;
    return [self image];
}

@end
