#import <UIKit/UIKit.h>
#import <objc/runtime.h>
#import <objc/message.h>

static NSString *const kModImageURL = @"https://raw.githubusercontent.com/halo505444-ops/my-mod/main/MAMAHALAKAKO.PNG";
static NSString *const kModImageLocalPath = @"/Library/Application Support/my-mod/MAMAHALAKAKO.PNG";
static NSInteger const kModBannerTag = 987654;

static IMP gOrigInitWithFrame = NULL;
static IMP gOrigInitWithScene = NULL;
static IMP gOrigMakeKeyAndVisible = NULL;
static IMP gOrigBecomeKeyWindow = NULL;
static IMP gOrigSetHidden = NULL;
static IMP gOrigDidAddSubview = NULL;

typedef UIWindow *(*ModInitFrameFn)(__unsafe_unretained id, SEL, CGRect);
typedef UIWindow *(*ModInitSceneFn)(__unsafe_unretained id, SEL, id);
typedef void (*ModVoidFn)(__unsafe_unretained id, SEL);
typedef void (*ModBoolFn)(__unsafe_unretained id, SEL, BOOL);
typedef void (*ModSubviewFn)(__unsafe_unretained id, SEL, __unsafe_unretained UIView *);

@interface ModRuntimeBanner : NSObject
+ (void)start;
+ (void)attachToWindow:(UIWindow *)window;
+ (void)attachToAllWindows;
@end

@implementation ModRuntimeBanner

+ (UIImage *)cachedImage {
    static UIImage *img = nil;
    static dispatch_once_t onceToken;
    dispatch_once(&onceToken, ^{
        img = [UIImage imageWithContentsOfFile:kModImageLocalPath];
        if (!img) {
            img = [UIImage imageNamed:@"MAMAHALAKAKO"];
        }
        if (!img) {
            NSURL *url = [NSURL URLWithString:kModImageURL];
            if (url) {
                NSData *data = [NSData dataWithContentsOfURL:url];
                if (data) {
                    img = [UIImage imageWithData:data];
                }
            }
        }
    });
    return img;
}

+ (void)addBannerView:(UIImage *)image toWindow:(UIWindow *)window {
    if (!image || !window) return;
    if ([window viewWithTag:kModBannerTag]) return;

    UIImageView *imageView = [[UIImageView alloc] initWithImage:image];
    imageView.tag = kModBannerTag;
    imageView.translatesAutoresizingMaskIntoConstraints = NO;
    imageView.contentMode = UIViewContentModeScaleAspectFit;
    imageView.backgroundColor = [UIColor clearColor];
    imageView.opaque = NO;
    imageView.layer.backgroundColor = [UIColor clearColor].CGColor;
    imageView.userInteractionEnabled = NO;

    [window addSubview:imageView];
    window.clipsToBounds = NO;
    [window bringSubviewToFront:imageView];

    CGFloat topInset = 0;
    if (@available(iOS 11.0, *)) {
        topInset = window.safeAreaInsets.top;
    }

    CGFloat maxWidth = 180.0;
    CGFloat aspect = (image.size.height > 0) ? (image.size.width / image.size.height) : 1.0;
    CGFloat height = MIN(52.0, maxWidth / MAX(aspect, 0.1));
    CGFloat width = height * aspect;

    [NSLayoutConstraint activateConstraints:@[
        [imageView.centerXAnchor constraintEqualToAnchor:window.centerXAnchor],
        [imageView.topAnchor constraintEqualToAnchor:window.topAnchor constant:MAX(topInset - 6.0, 0.0)],
        [imageView.widthAnchor constraintEqualToConstant:width],
        [imageView.heightAnchor constraintEqualToConstant:height]
    ]];
}

+ (void)attachToWindow:(UIWindow *)window {
    if (!window || ![window isKindOfClass:[UIWindow class]]) return;
    if (CGRectGetWidth(window.bounds) < 50 || CGRectGetHeight(window.bounds) < 50) return;

    dispatch_async(dispatch_get_main_queue(), ^{
        UIView *existing = [window viewWithTag:kModBannerTag];
        if (existing) {
            existing.hidden = NO;
            existing.alpha = 1.0;
            [window bringSubviewToFront:existing];
            return;
        }

        UIImage *img = [self cachedImage];
        if (img) {
            [self addBannerView:img toWindow:window];
            return;
        }

        dispatch_async(dispatch_get_global_queue(QOS_CLASS_UTILITY, 0), ^{
            UIImage *loaded = [self cachedImage];
            if (!loaded) return;
            dispatch_async(dispatch_get_main_queue(), ^{
                [self addBannerView:loaded toWindow:window];
            });
        });
    });
}

+ (void)attachToAllWindows {
    dispatch_async(dispatch_get_main_queue(), ^{
        if (@available(iOS 13.0, *)) {
            for (UIScene *scene in [UIApplication sharedApplication].connectedScenes) {
                if ([scene isKindOfClass:[UIWindowScene class]]) {
                    for (UIWindow *w in ((UIWindowScene *)scene).windows) {
                        [self attachToWindow:w];
                    }
                }
            }
        }
        for (UIWindow *w in [UIApplication sharedApplication].windows) {
            [self attachToWindow:w];
        }
    });
}

+ (void)onNotify:(NSNotification *)note {
    if ([note.object isKindOfClass:[UIWindow class]]) {
        [self attachToWindow:note.object];
    } else {
        [self attachToAllWindows];
    }
}

+ (void)start {
    NSNotificationCenter *nc = [NSNotificationCenter defaultCenter];
    [nc addObserver:self selector:@selector(onNotify:) name:UIWindowDidBecomeVisibleNotification object:nil];
    [nc addObserver:self selector:@selector(onNotify:) name:UIWindowDidBecomeKeyNotification object:nil];
    [nc addObserver:self selector:@selector(onNotify:) name:UIApplicationDidBecomeActiveNotification object:nil];
    [self attachToAllWindows];
}

@end

static UIWindow *Mod_initWithFrame(__unsafe_unretained UIWindow *self, SEL _cmd, CGRect frame) {
    ModInitFrameFn orig = (ModInitFrameFn)gOrigInitWithFrame;
    UIWindow *w = orig ? orig(self, _cmd, frame) : self;
    [ModRuntimeBanner attachToWindow:w];
    return w;
}

static UIWindow *Mod_initWithScene(__unsafe_unretained UIWindow *self, SEL _cmd, id scene) {
    ModInitSceneFn orig = (ModInitSceneFn)gOrigInitWithScene;
    UIWindow *w = orig ? orig(self, _cmd, scene) : self;
    [ModRuntimeBanner attachToWindow:w];
    return w;
}

static void Mod_makeKeyAndVisible(__unsafe_unretained UIWindow *self, SEL _cmd) {
    ModVoidFn orig = (ModVoidFn)gOrigMakeKeyAndVisible;
    if (orig) orig(self, _cmd);
    [ModRuntimeBanner attachToWindow:self];
}

static void Mod_becomeKeyWindow(__unsafe_unretained UIWindow *self, SEL _cmd) {
    ModVoidFn orig = (ModVoidFn)gOrigBecomeKeyWindow;
    if (orig) orig(self, _cmd);
    [ModRuntimeBanner attachToWindow:self];
}

static void Mod_setHidden(__unsafe_unretained UIWindow *self, SEL _cmd, BOOL hidden) {
    ModBoolFn orig = (ModBoolFn)gOrigSetHidden;
    if (orig) orig(self, _cmd, hidden);
    if (!hidden) {
        [ModRuntimeBanner attachToWindow:self];
    }
}

static void Mod_didAddSubview(__unsafe_unretained UIWindow *self, SEL _cmd, __unsafe_unretained UIView *subview) {
    ModSubviewFn orig = (ModSubviewFn)gOrigDidAddSubview;
    if (orig) orig(self, _cmd, subview);
    if (subview.tag != kModBannerTag) {
        UIView *banner = [self viewWithTag:kModBannerTag];
        if (banner) {
            [self bringSubviewToFront:banner];
        }
    }
}

static void ModReplaceSelector(Class cls, SEL sel, IMP replacement, IMP *outOrig) {
    Method m = class_getInstanceMethod(cls, sel);
    if (!m) return;
    *outOrig = method_getImplementation(m);
    method_setImplementation(m, replacement);
}

__attribute__((constructor))
static void ModInitEntry(void) {
    Class winCls = [UIWindow class];
    ModReplaceSelector(winCls, @selector(initWithFrame:), (IMP)Mod_initWithFrame, &gOrigInitWithFrame);
    ModReplaceSelector(winCls, @selector(initWithWindowScene:), (IMP)Mod_initWithScene, &gOrigInitWithScene);
    ModReplaceSelector(winCls, @selector(makeKeyAndVisible), (IMP)Mod_makeKeyAndVisible, &gOrigMakeKeyAndVisible);
    ModReplaceSelector(winCls, @selector(becomeKeyWindow), (IMP)Mod_becomeKeyWindow, &gOrigBecomeKeyWindow);
    ModReplaceSelector(winCls, @selector(setHidden:), (IMP)Mod_setHidden, &gOrigSetHidden);
    ModReplaceSelector(winCls, @selector(didAddSubview:), (IMP)Mod_didAddSubview, &gOrigDidAddSubview);

    dispatch_async(dispatch_get_main_queue(), ^{
        [ModRuntimeBanner start];
    });
}
