/*
 * Based on static decompilation of macOS Tahoe 26.0 beta 3 Dock.app
 * Launchpad, adapted and fixed up by a frontier coding agent.
 * See Bringup/REPRODUCTION.md and Bringup/SUBAGENT_BATCHES.md
 * to reproduce this pipeline with your favorite agent.
 */

#import "LaunchpadMaster.h"
#import <ImageIO/ImageIO.h>
#import <objc/message.h>
#import <dlfcn.h>

@interface ECMultiScaleImage : NSObject {
    NSString *_name;
    float _scaleFactor;
    id _image;
    BOOL _scaleFactorChanged;
}
+ (id)imageWithName:(NSString *)name usingScaleFactor:(float)scaleFactor;
- (id)initWithName:(NSString *)name usingScaleFactor:(float)scaleFactor;
- (id)image;
- (NSString *)name;
@end

static id ECLoadImageFromBundleFilename(NSBundle *bundle, NSString *filename) {
    if (!bundle || !filename) return nil;
    NSString *path = [bundle pathForResource:[filename stringByDeletingPathExtension]
                                      ofType:[filename pathExtension]];
    if (!path) {
        path = [[bundle resourcePath] stringByAppendingPathComponent:filename];
        if (![[NSFileManager defaultManager] fileExistsAtPath:path]) {
            return nil;
        }
    }
    NSURL *url = [NSURL fileURLWithPath:path];
    CGImageSourceRef src = CGImageSourceCreateWithURL((__bridge CFURLRef)url, NULL);
    if (!src) return nil;
    CGImageRef img = CGImageSourceCreateImageAtIndex(src, 0, NULL);
    CFRelease(src);
    return CFBridgingRelease(img);
}

@implementation ECMultiScaleImage

+ (id)imageWithName:(NSString *)name usingScaleFactor:(float)scaleFactor {
    return [[self alloc] initWithName:name usingScaleFactor:scaleFactor];
}

- (id)initWithName:(NSString *)name usingScaleFactor:(float)scaleFactor {
    self = [super init];
    if (self) {
        _name = [name copy];
        _scaleFactor = scaleFactor;
    }
    return self;
}

- (id)image {
    if (_image == nil) {
        NSString *filename = nil;
        if (_scaleFactor == 1.0f) {
            filename = [NSString stringWithFormat:@"%@.png", _name];
        } else {
            filename = [NSString stringWithFormat:@"%@@%dx.png", _name, (int)_scaleFactor];
        }
        if (filename != nil) {
            NSBundle *bundle = [NSBundle mainBundle];
            id loaded = ECLoadImageFromBundleFilename(bundle, filename);
            if (_scaleFactor > 1.0f && loaded == nil) {
                NSString *fallback = [NSString stringWithFormat:@"%@.png", _name];
                loaded = ECLoadImageFromBundleFilename(bundle, fallback);
            }
            if (loaded != nil) {
                _image = loaded;
            }
        }
    }
    return _image;
}

- (NSString *)name {
    return _name;
}

@end

static ECMultiScaleImageCache *sSharedImageCache = nil;

static os_log_t ECMultiScaleImageLog(void) {
    static os_log_t logObj = nil;
    static dispatch_once_t onceToken;
    dispatch_once(&onceToken, ^{
        logObj = os_log_create("com.launchpad.revived", "multiscaleimagecache");
    });
    return logObj;
}

@implementation ECMultiScaleImageCache

+ (id)sharedCache {
    if (sSharedImageCache == nil) {
        sSharedImageCache = [[ECMultiScaleImageCache alloc] init];
    }
    return sSharedImageCache;
}

+ (id)_uncachedSymbolImageWithName:(id)name andScaleFactor:(float)scaleFactor {
    Class isSymbolCls = NSClassFromString(@"ISSymbol");
    Class descriptorCls = NSClassFromString(@"IFGraphicSymbolDescriptor");
    Class ifColorCls = NSClassFromString(@"IFColor");

    if (!isSymbolCls || !descriptorCls || !ifColorCls) {
        return nil;
    }

    SEL symSel = NSSelectorFromString(@"symbolForTypeIdentifier:withResolutionStrategy:variantOptions:error:");
    if (![isSymbolCls respondsToSelector:symSel]) {
        return nil;
    }

    id symbol = ((id (*)(id, SEL, id, NSInteger, NSUInteger, NSError **))objc_msgSend)(isSymbolCls, symSel, name, 1, 1, NULL);
    if (symbol == nil) {
        UTType *iMacType = nil;
        UTType *macLaptopType = nil;
        UTType * __unsafe_unretained *pIMac = (UTType * __unsafe_unretained *)dlsym(RTLD_DEFAULT, "_UTTypeiMac");
        UTType * __unsafe_unretained *pLaptop = (UTType * __unsafe_unretained *)dlsym(RTLD_DEFAULT, "_UTTypeMacLaptop");
        iMacType = (pIMac && *pIMac) ? *pIMac : [UTType typeWithIdentifier:@"com.apple.imac"];
        macLaptopType = (pLaptop && *pLaptop) ? *pLaptop : [UTType typeWithIdentifier:@"com.apple.mac.laptop"];

        NSString *fallbackId = [iMacType identifier] ?: @"com.apple.imac";
        UTType *requestedType = [UTType typeWithIdentifier:name];
        if (requestedType && macLaptopType && [requestedType conformsToType:macLaptopType]) {
            fallbackId = [macLaptopType identifier] ?: @"com.apple.mac.laptop";
        }
        symbol = ((id (*)(id, SEL, id, NSInteger, NSUInteger, NSError **))objc_msgSend)(isSymbolCls, symSel, fallbackId, 1, 1, NULL);
        os_log_t logObj = ECMultiScaleImageLog();
        if (os_log_type_enabled(logObj, OS_LOG_TYPE_DEFAULT)) {
            os_log(logObj, "failed to find symbol for device type %{public}@, fallback to %{public}@", name, fallbackId);
        }
        if (symbol == nil) {
            if (os_log_type_enabled(logObj, OS_LOG_TYPE_DEFAULT)) {
                os_log(logObj, "failed to find symbol for device type %{public}@, found no fallback", name);
            }
            return nil;
        }
    }

    id desc = [[descriptorCls alloc] init];
    ((void (*)(id, SEL, CGSize))objc_msgSend)(desc, NSSelectorFromString(@"setSize:"), CGSizeMake(40.0, 40.0));
    ((void (*)(id, SEL, double))objc_msgSend)(desc, NSSelectorFromString(@"setScale:"), (double)scaleFactor);
    ((void (*)(id, SEL, NSInteger))objc_msgSend)(desc, NSSelectorFromString(@"setRenderingMode:"), 2);
    ((void (*)(id, SEL, NSInteger))objc_msgSend)(desc, NSSelectorFromString(@"setShape:"), 2);
    ((void (*)(id, SEL, NSInteger))objc_msgSend)(desc, NSSelectorFromString(@"setFill:"), 1);
    ((void (*)(id, SEL, NSInteger))objc_msgSend)(desc, NSSelectorFromString(@"setSymbolEffect:"), 0);

    id blackColor = ((id (*)(id, SEL))objc_msgSend)(ifColorCls, NSSelectorFromString(@"black"));
    if (blackColor) {
        ((void (*)(id, SEL, id))objc_msgSend)(desc, NSSelectorFromString(@"setSymbolColors:"), @[blackColor]);
    }
    id whiteColor = ((id (*)(id, SEL, double, double))objc_msgSend)([ifColorCls alloc], NSSelectorFromString(@"initWithWhite:alpha:"), 1.0, 0.9);
    if (whiteColor) {
        ((void (*)(id, SEL, id))objc_msgSend)(desc, NSSelectorFromString(@"setEnclosureColors:"), @[whiteColor]);
    }

    id ifImage = ((id (*)(id, SEL, id))objc_msgSend)(symbol, NSSelectorFromString(@"imageForGraphicSymbolDescriptor:"), desc);
    if (!ifImage) return nil;
    CGImageRef cgImg = ((CGImageRef (*)(id, SEL))objc_msgSend)(ifImage, NSSelectorFromString(@"CGImage"));
    return (__bridge id)cgImg;
}

- (id)init {
    self = [super init];
    if (self) {
        _cache = [[NSMutableDictionary alloc] initWithCapacity:0];
        _queue = dispatch_queue_create("multiscaleimagecache", DISPATCH_QUEUE_SERIAL);
    }
    return self;
}

- (id)imageWithName:(id)name andScaleFactor:(float)scaleFactor removingOtherScaleFactors:(BOOL)removingOtherScaleFactors {
    NSString *key = [NSString stringWithFormat:@"%@%u", name, (unsigned int)scaleFactor];
    if (key == nil) return nil;

    __block ECMultiScaleImage *entry = nil;
    dispatch_sync(_queue, ^{
        entry = self->_cache[key];
        if (entry == nil) {
            entry = [[ECMultiScaleImage alloc] initWithName:name usingScaleFactor:scaleFactor];
            if (entry != nil) {
                self->_cache[key] = entry;
            }
            if (removingOtherScaleFactors) {
                unsigned int otherScale = 0;
                if (scaleFactor == 1.0f) {
                    otherScale = 2;
                } else if (scaleFactor == 2.0f) {
                    otherScale = 1;
                } else {
                    return;
                }
                NSString *otherKey = [NSString stringWithFormat:@"%@%u", name, otherScale];
                [self->_cache removeObjectForKey:otherKey];
            }
        }
    });

    return [entry image];
}

- (id)symbolImageWithName:(id)name andScaleFactor:(float)scaleFactor {
    NSString *key = [NSString stringWithFormat:@"%@%u", name, (unsigned int)scaleFactor];
    if (key == nil) return nil;

    __block id result = nil;
    dispatch_sync(_queue, ^{
        result = self->_cache[key];
        if (result == nil) {
            result = [[self class] _uncachedSymbolImageWithName:name andScaleFactor:scaleFactor];
            if (result != nil) {
                self->_cache[key] = result;
            }
        }
    });
    return result;
}

@end
