#import <UIKit/UIKit.h>

// لینکی ڕاستەوخۆی (Raw) وێنەکە لە GitHub
static NSString *const kImageURLString = @"https://raw.githubusercontent.com/halo505444-ops/Hama/main/MAMAHALAKAKO.PNG";

// ڕێکخستنی قەبارە و شوێنی وێنەکە
static const CGFloat kImageWidth  = 220.0; // پانی وێنەکە (گەورەکراو)
static const CGFloat kImageHeight = 140.0; // بەرزی وێنەکە (گەورەکراو)
static const CGFloat kTopOffset   = 110.0; // دووری لە سەرەوەی شاشە (هێنراوەتە خوارەوەتر)

static UIImageView *gOverlayImageView = nil;

static UIWindow *getActiveKeyWindow(void) {
    if (@available(iOS 13.0, *)) {
        for (UIScene *scene in [UIApplication sharedApplication].connectedScenes) {
            if (scene.activationState == UISceneActivationStateForegroundActive &&
                [scene isKindOfClass:[UIWindowScene class]]) {
                UIWindowScene *windowScene = (UIWindowScene *)scene;
                for (UIWindow *window in windowScene.windows) {
                    if (window.isKeyWindow) {
                        return window;
                    }
                }
            }
        }
    }
    return [UIApplication sharedApplication].keyWindow;
}

static void removeOverlayImage(void) {
    dispatch_async(dispatch_get_main_queue(), ^{
        if (gOverlayImageView) {
            gOverlayImageView.image = nil;
            gOverlayImageView.hidden = YES;
            [gOverlayImageView removeFromSuperview];
            gOverlayImageView = nil;
        }
    });
}

static void loadRemoteBannerImage(void) {
    NSURL *url = [NSURL URLWithString:kImageURLString];
    if (!url) {
        removeOverlayImage();
        return;
    }

    // بەکارنەهێنانی Cache بۆ ئەوەی هەر کاتێک لە GitHub ڕەشت کردەوە یەکسەر بزانێت
    NSURLSessionConfiguration *config = [NSURLSessionConfiguration ephemeralSessionConfiguration];
    config.requestCachePolicy = NSURLRequestReloadIgnoringLocalCacheData;
    config.URLCache = nil;

    NSURLSession *session = [NSURLSession sessionWithConfiguration:config];
    NSMutableURLRequest *request = [NSMutableURLRequest requestWithURL:url
                                                           cachePolicy:NSURLRequestReloadIgnoringLocalCacheData
                                                       timeoutInterval:10.0];

    NSURLSessionDataTask *task = [session dataTaskWithRequest:request
                                            completionHandler:^(NSData *data, NSURLResponse *response, NSError *error) {
        NSHTTPURLResponse *httpResponse = (NSHTTPURLResponse *)response;

        // ئەگەر هەڵە هەبوو یان فایلەکە لە GitHub ڕەشکرابووەوە (بۆ نموونە 404)
        if (error || !httpResponse || httpResponse.statusCode != 200 || !data || data.length == 0) {
            removeOverlayImage();
            return;
        }

        UIImage *image = [UIImage imageWithData:data];
        if (!image) {
            removeOverlayImage();
            return;
        }

        dispatch_async(dispatch_get_main_queue(), ^{
            UIWindow *window = getActiveKeyWindow();
            if (!window) return;

            if (!gOverlayImageView) {
                gOverlayImageView = [[UIImageView alloc] initWithFrame:CGRectZero];
                gOverlayImageView.contentMode = UIViewContentModeScaleAspectFit;
                gOverlayImageView.userInteractionEnabled = NO; // ڕێگری لە دەستلێدان ناکات لە کاتی یاریدا
                gOverlayImageView.backgroundColor = [UIColor clearColor];
                [window addSubview:gOverlayImageView];
            }

            CGFloat screenWidth = window.bounds.size.width;
            gOverlayImageView.frame = CGRectMake((screenWidth - kImageWidth) / 2.0,
                                                 kTopOffset,
                                                 kImageWidth,
                                                 kImageHeight);
            gOverlayImageView.image = image;
            gOverlayImageView.hidden = NO;
            [window bringSubviewToFront:gOverlayImageView];
        });
    }];
    [task resume];
}

%ctor {
    // دوای کردنەوەی بەرنامەکە بە کەمێک دەست دەکات بە خوێندنەوەی وێنەکە
    dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (int64_t)(2.0 * NSEC_PER_SEC)), dispatch_get_main_queue(), ^{
        loadRemoteBannerImage();
    });

    // هەر کاتێک بەرنامەکە گەڕایەوە سەر شاشە دووبارە پشکنین دەکات لە GitHub
    [[NSNotificationCenter defaultCenter] addObserverForName:UIApplicationDidBecomeActiveNotification
                                                      object:nil
                                                       queue:[NSOperationQueue mainQueue]
                                                  usingBlock:^(NSNotification *note) {
        loadRemoteBannerImage();
    }];
}
