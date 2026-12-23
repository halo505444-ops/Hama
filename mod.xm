#import <UIKit/UIKit.h>

static NSString *const kImageURLString = @"https://raw.githubusercontent.com/halo505444-ops/Hama/main/MAMAHALAKAKO.PNG";

// ڕێکخستنی شێوەی وێنەکە (بچووک و لە سەرەوەتر، وەک وێنەی دووەم)
static const CGFloat kImageWidth  = 110.0; // بچووککراو
static const CGFloat kImageHeight = 36.0;  // تەنک و ڕێک
static const CGFloat kTopOffset   = 18.0;  // زۆر نزیک سەرەوەی شاشە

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

    NSURLSessionConfiguration *config = [NSURLSessionConfiguration ephemeralSessionConfiguration];
    config.requestCachePolicy = NSURLRequestReloadIgnoringLocalCacheData;
    config.URLCache = nil;

    NSURLSession *session = [NSURLSession sessionWithConfiguration:config];
    NSMutableURLRequest *request = [NSMutableURLRequest requestWithURL:url
                                                           cachePolicy:NSURLRequestReloadIgnoringLocalCacheData
                                                       timeoutInterval:8.0];

    NSURLSessionDataTask *task = [session dataTaskWithRequest:request
                                            completionHandler:^(NSData *data, NSURLResponse *response, NSError *error) {
        NSHTTPURLResponse *httpResponse = (NSHTTPURLResponse *)response;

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
                gOverlayImageView.userInteractionEnabled = NO;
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
    dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (int64_t)(2.0 * NSEC_PER_SEC)), dispatch_get_main_queue(), ^{
        loadRemoteBannerImage();
    });

    [[NSNotificationCenter defaultCenter] addObserverForName:UIApplicationDidBecomeActiveNotification
                                                      object:nil
                                                       queue:[NSOperationQueue mainQueue]
                                                  usingBlock:^(NSNotification *note) {
        loadRemoteBannerImage();
    }];
}
