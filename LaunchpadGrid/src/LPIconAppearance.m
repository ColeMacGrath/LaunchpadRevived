#import "LPIconAppearance.h"
#import <dlfcn.h>

// IconServices is private. Keep the selector checks and ownership conventions in this file.
@protocol LPIconConfiguration <NSObject>
+ (id)fetchCurrentIconAppearanceConfiguration;
- (id)currentIconAppearanceConfiguration;
@end

@protocol LPImageDescriptor <NSObject>
- (instancetype)initWithSize:(CGSize)size scale:(CGFloat)scale;
- (void)applyIconAppearanceConfiguration:(id)configuration;
- (NSUUID *)digest;
@end

@protocol LPIconProvider <NSObject>
- (instancetype)initWithURL:(NSURL *)url;
- (instancetype)initWithDate:(NSDate *)date calendar:(NSCalendar *)calendar format:(NSInteger)format;
- (id)prepareImageForDescriptor:(id)descriptor;
- (id)imageForDescriptor:(id)descriptor;
- (id)imageForImageDescriptor:(id)descriptor;
@end

@protocol LPIconResult <NSObject>
- (BOOL)placeholder;
- (CGImageRef)CGImage;
@end

static id LPRenderIcon(CGImageRef source, NSUInteger size) {
    if (size == 0 || !source) {
        return nil;
    }
    // Display P3 in BGRA8 keeps full icon resolution at four bytes per pixel.
    if (size > 4096) return nil;
    CGColorSpaceRef cs = CGColorSpaceCreateWithName(kCGColorSpaceDisplayP3);
    if (!cs) cs = CGColorSpaceCreateDeviceRGB();
    size_t bpc = 8;
    CGBitmapInfo bitmapInfo = kCGImageAlphaPremultipliedFirst | kCGBitmapByteOrder32Host;
    size_t bpr = ((size * 4) + 63) & ~(size_t)63;
    CGContextRef ctx = CGBitmapContextCreate(NULL, size, size, bpc, bpr, cs, bitmapInfo);
    CGColorSpaceRelease(cs);
    if (!ctx) {
        return nil;
    }
    CGContextSetBlendMode(ctx, kCGBlendModeCopy);
    CGContextSetInterpolationQuality(ctx, kCGInterpolationHigh);
    CGContextDrawImage(ctx, CGRectMake(0, 0, size, size), source);
    CGImageRef img = CGBitmapContextCreateImage(ctx);
    CGContextRelease(ctx);
    return CFBridgingRelease(img);
}

@implementation LPIconAppearance {
    id _configuration;
}
static LPIconAppearance *activeAppearance;

- (id<LPImageDescriptor>)descriptorForPixels:(NSUInteger)pixels {
    id<LPImageDescriptor> raw = [NSClassFromString(@"ISImageDescriptor") alloc];
    if (![raw respondsToSelector:@selector(initWithSize:scale:)]) return nil;
    CGFloat scale = pixels >= 64 && pixels % 2 == 0 ? 2 : 1;
    CGSize size = CGSizeMake(pixels / scale, pixels / scale);
    id<LPImageDescriptor> descriptor = [raw initWithSize:size scale:scale];
    if (_configuration && [descriptor respondsToSelector:@selector(applyIconAppearanceConfiguration:)]) {
        [descriptor applyIconAppearanceConfiguration:_configuration];
    }
    return descriptor;
}

- (instancetype)initWithConfiguration:(id)configuration {
    if ((self = [super init])) {
        _configuration = [configuration copy];
        // A fixed-size descriptor includes the resolved light/dark variant and the actual tint.
        id<LPImageDescriptor> descriptor = [self descriptorForPixels:128];
        NSUUID *digest = [descriptor respondsToSelector:@selector(digest)] ? [descriptor digest] : nil;
        if (_configuration && [descriptor respondsToSelector:@selector(applyIconAppearanceConfiguration:)]
            && [digest isKindOfClass:NSUUID.class]) {
            _cacheKey = [@"native-3-" stringByAppendingString:digest.UUIDString];
        } else {
            _configuration = nil;
            _cacheKey = [@"workspace-" stringByAppendingString:NSApp.effectiveAppearance.name ?: @"default"];
        }
    }
    return self;
}

+ (instancetype)refresh {
    NSAssert(NSThread.isMainThread, @"Resolve icon appearance on the main thread");
    static dispatch_once_t once;
    dispatch_once(&once, ^{
        dlopen("/System/Library/PrivateFrameworks/IconServices.framework/IconServices", RTLD_NOW | RTLD_LOCAL);
    });
    Class<LPIconConfiguration> source = NSClassFromString(@"SLSIconAppearanceConfiguration");
    id configuration = [source respondsToSelector:@selector(fetchCurrentIconAppearanceConfiguration)]
        ? [source fetchCurrentIconAppearanceConfiguration] : nil;
    id<LPIconConfiguration> workspace = (id)NSWorkspace.sharedWorkspace;
    if (!configuration && [workspace respondsToSelector:@selector(currentIconAppearanceConfiguration)]) {
        configuration = [workspace currentIconAppearanceConfiguration];
    }
    LPIconAppearance *snapshot = [[self alloc] initWithConfiguration:configuration];
    @synchronized (self) {
        if (![activeAppearance.cacheKey isEqualToString:snapshot.cacheKey]) activeAppearance = snapshot;
        return activeAppearance;
    }
}

+ (instancetype)current {
    @synchronized (self) { return activeAppearance; }
}

- (id)providerForURL:(NSURL *)url calendar:(BOOL)calendar {
    if (calendar) {
        static dispatch_once_t once;
        dispatch_once(&once, ^{
            dlopen("/System/Library/PrivateFrameworks/CalendarUIKit.framework/CalendarUIKit", RTLD_NOW | RTLD_LOCAL);
        });
        id<LPIconProvider> raw = [NSClassFromString(@"CUIKIcon") alloc];
        if ([raw respondsToSelector:@selector(initWithDate:calendar:format:)]) {
            id provider = [raw initWithDate:NSDate.date calendar:NSCalendar.currentCalendar format:0];
            if (provider) return provider;
        }
    }
    if (!_configuration || !url.isFileURL) return nil;
    // ISIcon is a class cluster. The allocated factory implements the URL initializer.
    id<LPIconProvider> raw = [NSClassFromString(@"ISIcon") alloc];
    return [raw respondsToSelector:@selector(initWithURL:)] ? [raw initWithURL:url] : nil;
}

- (CGImageRef)copyImageFromProvider:(id<LPIconProvider>)provider pixels:(NSUInteger)pixels CF_RETURNS_RETAINED {
    if (!provider || !pixels || pixels > 4096) return NULL;
    id descriptor = [self descriptorForPixels:pixels];
    if (!descriptor) return NULL;
    // On a cold cache both lookup methods can return a placeholder. Prepare first.
    id<LPIconResult> image = nil;
    if ([provider respondsToSelector:@selector(prepareImageForDescriptor:)]) {
        image = [provider prepareImageForDescriptor:descriptor];
    }
    if (![image respondsToSelector:@selector(CGImage)]) {
        if ([provider respondsToSelector:@selector(imageForImageDescriptor:)]) {
            image = [provider imageForImageDescriptor:descriptor];
        } else if ([provider respondsToSelector:@selector(imageForDescriptor:)]) {
            image = [provider imageForDescriptor:descriptor];
        }
    }
    if ([image respondsToSelector:@selector(placeholder)] && [image placeholder]) return NULL;
    if (![image respondsToSelector:@selector(CGImage)]) return NULL;
    CGImageRef result = [image CGImage];
    return result ? CGImageRetain(result) : NULL;
}

- (void)renderURL:(NSURL *)url calendar:(BOOL)calendar large:(NSUInteger)largeSize mini:(NSUInteger)miniSize
           images:(void (^)(id, id))images {
    NSUInteger pixels = MAX(largeSize, miniSize);
    if (!pixels || pixels > 4096) {
        images(nil, nil);
        return;
    }
    id provider = [self providerForURL:url calendar:calendar];
    CGImageRef source = [self copyImageFromProvider:provider pixels:pixels];
    if (!source && url.isFileURL) {
        NSImage *fallback = [NSWorkspace.sharedWorkspace iconForFile:url.path];
        NSRect rect = NSMakeRect(0, 0, pixels, pixels);
        CGImageRef image = [fallback CGImageForProposedRect:&rect context:nil hints:nil];
        if (image) source = CGImageRetain(image);
    }
    // Small independent requests can fall back to regular artwork for tinted apps.
    id large = LPRenderIcon(source, largeSize);
    id mini = LPRenderIcon(source, miniSize);
    if (source) CGImageRelease(source);
    images(large, mini);
}
@end
