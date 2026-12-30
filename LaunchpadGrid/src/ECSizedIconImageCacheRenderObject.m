/*
 * Based on static decompilation of macOS Tahoe 26.0 beta 3 Dock.app
 * Launchpad, adapted and fixed up by a frontier coding agent.
 * See Bringup/REPRODUCTION.md and Bringup/SUBAGENT_BATCHES.md
 * to reproduce this pipeline with your favorite agent.
 */

#import "LaunchpadMaster.h"
#import <sys/mman.h>
#import <mach/mach.h>
#import <objc/message.h>
#import <dlfcn.h>

typedef void (*EC_CARenderRelease_fn)(void *renderObj);
typedef void *(*EC_CARenderImageNewMipmapped_fn)(uint32_t format, uint32_t width, uint32_t height, uint32_t mipLevels, CGColorSpaceRef cs, void *data, size_t *rowbytes, void (*release_fn)(void *, size_t), size_t release_info);
typedef Boolean (*EC_CGBitmapContextSetData_fn)(CGContextRef ctx, int x, int y, size_t w, size_t h, void *data, size_t bpc, size_t bpp, size_t rowbytes);

static pthread_key_t sIconBitmapContextKey = 0;

static void ECReleaseThreadBitmapContext(void *ctx) {
    if (ctx) {
        CGContextRelease((CGContextRef)ctx);
    }
}

static void ECMunmapReleaseCallback(void *addr, size_t len) {
    if (addr && len > 0) {
        munmap(addr, len);
    }
}

static BOOL ECUsesCARenderImage(void) {
    static BOOL sUses = NO;
    static dispatch_once_t onceToken;
    dispatch_once(&onceToken, ^{
        sUses = (dlsym(RTLD_DEFAULT, "CARenderImageNewMipmapped") != NULL &&
                 dlsym(RTLD_DEFAULT, "CARenderRetain") != NULL &&
                 dlsym(RTLD_DEFAULT, "CARenderRelease") != NULL);
    });
    return sUses;
}

static CGImageRef ECRenderIconToCGImage(id icon, BOOL unmitigated, NSUInteger size, float scaleFactor, BOOL *outIsPlaceholder) {
    if (outIsPlaceholder) *outIsPlaceholder = NO;
    if (!icon) return NULL;

    // Direct CGImageRef fallback
    if (CFGetTypeID((__bridge CFTypeRef)icon) == CGImageGetTypeID()) {
        return CGImageRetain((__bridge CGImageRef)icon);
    }

    // Direct NSImage fallback
    if ([icon isKindOfClass:[NSImage class]]) {
        NSImage *nsImg = (NSImage *)icon;
        NSRect rect = NSMakeRect(0, 0, (CGFloat)size, (CGFloat)size);
        CGImageRef cgImg = [nsImg CGImageForProposedRect:&rect context:nil hints:@{
            NSImageHintCTM: [NSAffineTransform transform]
        }];
        return cgImg ? CGImageRetain(cgImg) : NULL;
    }

    // Standard Dock IconServices path (ISIcon + ISImageDescriptor)
    Class isIconCls = NSClassFromString(@"ISIcon");
    Class isDescCls = NSClassFromString(@"ISImageDescriptor");
    if (isIconCls != Nil) {
        id desc = nil;
        SEL iconAppSel = NSSelectorFromString(@"iconAppearance");
        if (gDockGlobals && [gDockGlobals respondsToSelector:iconAppSel]) {
            id appearance = ((id (*)(id, SEL))objc_msgSend)(gDockGlobals, iconAppSel);
            SEL descSel = unmitigated ? NSSelectorFromString(@"iconDescription") : NSSelectorFromString(@"mitigatedIconDescription");
            if (appearance && [appearance respondsToSelector:descSel]) {
                id baseDesc = ((id (*)(id, SEL))objc_msgSend)(appearance, descSel);
                desc = [baseDesc copy];
            }
        }
        if (desc == nil && isDescCls != Nil) {
            SEL initDescSel = NSSelectorFromString(@"initWithSize:scale:");
            if ([isDescCls instancesRespondToSelector:initDescSel]) {
                desc = ((id (*)(id, SEL, CGSize, double))objc_msgSend)([isDescCls alloc], initDescSel, CGSizeMake((double)size, (double)size), (double)scaleFactor);
            } else {
                desc = [[isDescCls alloc] init];
            }
        }
        if (desc != nil) {
            ((void (*)(id, SEL, CGSize))objc_msgSend)(desc, NSSelectorFromString(@"setSize:"), CGSizeMake((double)size, (double)size));
            ((void (*)(id, SEL, double))objc_msgSend)(desc, NSSelectorFromString(@"setScale:"), (double)scaleFactor);

            id isIcon = nil;
            if ([icon isKindOfClass:[NSURL class]] && [isIconCls instancesRespondToSelector:NSSelectorFromString(@"initWithURL:")]) {
                isIcon = ((id (*)(id, SEL, id))objc_msgSend)([isIconCls alloc], NSSelectorFromString(@"initWithURL:"), icon);
            } else if ([isIconCls instancesRespondToSelector:NSSelectorFromString(@"initWithBinding:")]) {
                isIcon = ((id (*)(id, SEL, id))objc_msgSend)([isIconCls alloc], NSSelectorFromString(@"initWithBinding:"), icon);
            }

            if (isIcon != nil) {
                SEL prepMultiSel = NSSelectorFromString(@"prepareImagesForImageDescriptors:");
                SEL prepSingleSel = NSSelectorFromString(@"prepareImageForDescriptor:");
                SEL imgForImageDescSel = NSSelectorFromString(@"imageForImageDescriptor:");
                SEL imgForDescSel = NSSelectorFromString(@"imageForDescriptor:");
                if ([isIcon respondsToSelector:prepMultiSel]) {
                    ((void (*)(id, SEL, id))objc_msgSend)(isIcon, prepMultiSel, @[desc]);
                } else if ([isIcon respondsToSelector:prepSingleSel]) {
                    ((void (*)(id, SEL, id))objc_msgSend)(isIcon, prepSingleSel, desc);
                }
                id isImg = nil;
                if ([isIcon respondsToSelector:imgForImageDescSel]) {
                    isImg = ((id (*)(id, SEL, id))objc_msgSend)(isIcon, imgForImageDescSel, desc);
                } else if ([isIcon respondsToSelector:imgForDescSel]) {
                    isImg = ((id (*)(id, SEL, id))objc_msgSend)(isIcon, imgForDescSel, desc);
                }
                if (isImg != nil) {
                    if ([isImg respondsToSelector:NSSelectorFromString(@"placeholder")]) {
                        BOOL isPlaceholder = ((BOOL (*)(id, SEL))objc_msgSend)(isImg, NSSelectorFromString(@"placeholder"));
                        if (outIsPlaceholder) *outIsPlaceholder = isPlaceholder;
                    }
                    CGImageRef cgImg = ((CGImageRef (*)(id, SEL))objc_msgSend)(isImg, NSSelectorFromString(@"CGImage"));
                    if (cgImg != NULL) {
                        return CGImageRetain(cgImg);
                    }
                }
            }
        }
    }

    // NSURL fallback via NSWorkspace
    if ([icon isKindOfClass:[NSURL class]]) {
        NSImage *wsImg = [[NSWorkspace sharedWorkspace] iconForFile:[(NSURL *)icon path]];
        if (wsImg) {
            NSRect rect = NSMakeRect(0, 0, (CGFloat)size, (CGFloat)size);
            CGImageRef cgImg = [wsImg CGImageForProposedRect:&rect context:nil hints:nil];
            return cgImg ? CGImageRetain(cgImg) : NULL;
        }
    }

    return NULL;
}

static void *ECCreateRenderImage(size_t pixelWidth, size_t pixelHeight, void (^drawBlock)(CGContextRef ctx)) {
    if (pixelWidth == 0 || pixelHeight == 0 || pixelWidth > 4096 || pixelHeight > 4096) return NULL;

    static dispatch_once_t onceToken;
    dispatch_once(&onceToken, ^{
        pthread_key_create(&sIconBitmapContextKey, ECReleaseThreadBitmapContext);
    });

    if (!ECUsesCARenderImage()) {
        CGColorSpaceRef cs = CGColorSpaceCreateWithName(kCGColorSpaceExtendedDisplayP3);
        if (!cs) cs = CGColorSpaceCreateDeviceRGB();
        CGContextRef ctx = CGBitmapContextCreate(NULL, pixelWidth, pixelHeight, 8, pixelWidth * 4, cs,
                                                 kCGImageAlphaPremultipliedFirst | kCGBitmapByteOrder32Host);
        if (cs) CFRelease(cs);
        if (!ctx) return NULL;
        if (drawBlock) drawBlock(ctx);
        CGImageRef img = CGBitmapContextCreateImage(ctx);
        CGContextRelease(ctx);
        return (void *)img;
    }

    static EC_CARenderImageNewMipmapped_fn newMipmappedFn = NULL;
    static EC_CGBitmapContextSetData_fn setDataFn = NULL;
    static dispatch_once_t fnOnce;
    dispatch_once(&fnOnce, ^{
        newMipmappedFn = (EC_CARenderImageNewMipmapped_fn)dlsym(RTLD_DEFAULT, "CARenderImageNewMipmapped");
        setDataFn = (EC_CGBitmapContextSetData_fn)dlsym(RTLD_DEFAULT, "CGBitmapContextSetData");
    });

    size_t rowbytes = (pixelWidth * 8 + 15) & ~(size_t)15;
    size_t totalBytes = rowbytes * pixelHeight;
    void *addr = mmap(NULL, totalBytes, PROT_READ | PROT_WRITE, MAP_PRIVATE | MAP_ANON, -1, 0);
    if (addr == MAP_FAILED) {
        return NULL;
    }

    CGColorSpaceRef cs = CGColorSpaceCreateWithName(kCGColorSpaceExtendedDisplayP3);
    CGContextRef ctx = (CGContextRef)pthread_getspecific(sIconBitmapContextKey);
    if (ctx == NULL) {
        // 16-bit half-float RGBA (0x1101 = kCGBitmapFloatComponents | kCGBitmapByteOrder16Host | kCGImageAlphaPremultipliedLast)
        ctx = CGBitmapContextCreate(addr, pixelWidth, pixelHeight, 16, rowbytes, cs, 0x1101);
        if (ctx == NULL) {
            munmap(addr, totalBytes);
            if (cs) CFRelease(cs);
            return NULL;
        }
        pthread_setspecific(sIconBitmapContextKey, ctx);
    } else if (setDataFn != NULL) {
        if (!setDataFn(ctx, 0, 0, pixelWidth, pixelHeight, addr, 16, 64, rowbytes)) {
            munmap(addr, totalBytes);
            if (cs) CFRelease(cs);
            return NULL;
        }
    } else {
        ctx = CGBitmapContextCreate(addr, pixelWidth, pixelHeight, 16, rowbytes, cs, 0x1101);
        if (ctx == NULL) {
            munmap(addr, totalBytes);
            if (cs) CFRelease(cs);
            return NULL;
        }
        pthread_setspecific(sIconBitmapContextKey, ctx);
    }

    if (drawBlock) {
        drawBlock(ctx);
    }

    vm_protect(mach_task_self(), (vm_address_t)addr, totalBytes, TRUE, VM_PROT_READ);
    size_t rb = rowbytes;
    void *renderImg = newMipmappedFn(0xd, (uint32_t)pixelWidth, (uint32_t)pixelHeight, 1, cs, addr, &rb, ECMunmapReleaseCallback, totalBytes);
    if (renderImg == NULL) {
        munmap(addr, totalBytes);
    }
    if (cs) CFRelease(cs);
    return renderImg;
}

@implementation ECSizedIconImageCacheRenderObject

- (id)initWithIcon:(id)icon andSize:(int)size usingScaleFactor:(float)scaleFactor {
    self = [super init];
    if (self) {
        BOOL isPlaceholder = NO;
        CGImageRef cgImg = ECRenderIconToCGImage(icon, NO, (NSUInteger)size, scaleFactor, &isPlaceholder);
        if (cgImg == NULL) {
            return nil;
        }
        size_t pixelDim = (size_t)((float)size * scaleFactor);
        CGRect drawRect = CGRectMake(0.0, 0.0, (double)size, (double)size);
        _image = ECCreateRenderImage(pixelDim, pixelDim, ^(CGContextRef ctx) {
            CGContextSaveGState(ctx);
            CGContextSetBlendMode(ctx, kCGBlendModeCopy);
            CGContextScaleCTM(ctx, (double)scaleFactor, (double)scaleFactor);
            CGContextDrawImage(ctx, drawRect, cgImg);
            CGContextRestoreGState(ctx);
            CGContextFlush(ctx);
        });
        CGImageRelease(cgImg);

        if (_image == NULL) {
            return nil;
        }
        _size = (unsigned short)size;
        _icon = icon;
        _scaleFactor = scaleFactor;
    }
    return self;
}

- (void)dealloc {
    if (_image != NULL) {
        if (!ECUsesCARenderImage()) {
            CGImageRelease((CGImageRef)_image);
        } else {
            static EC_CARenderRelease_fn releaseFn = NULL;
            static dispatch_once_t onceToken;
            dispatch_once(&onceToken, ^{
                releaseFn = (EC_CARenderRelease_fn)dlsym(RTLD_DEFAULT, "CARenderRelease");
            });
            if (releaseFn) {
                releaseFn(_image);
            }
        }
        _image = NULL;
    }
}

- (id)entry {
    _count++;
    return [[ECSizedIconImageCacheEntry alloc] initWithRenderObject:self];
}

- (void)removeEntry {
    if (_count != 0) {
        _count--;
        if (_count == 0) {
            [ECSizedIconImageCache removeEntryForIcon:_icon withSize:_size andScaleFactor:_scaleFactor];
        }
    }
}

- (void *)image {
    return _image;
}

@end
