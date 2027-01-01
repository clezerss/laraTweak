//  SceneDelegate.m - laraTweak
//  Hosts the SwiftUI root while keeping engine/log hooks available.

#import "SceneDelegate.h"
#import "ViewController.h"
#import "Prefs.h"
#import "Sources.h"
#import "AppInject.h"
#import "jinsb-Swift.h"

@interface SceneDelegate ()
@end

@implementation SceneDelegate

- (void)scene:(UIScene *)scene willConnectToSession:(UISceneSession *)session options:(UISceneConnectionOptions *)connectionOptions {
    if (![scene isKindOfClass:[UIWindowScene class]]) return;
    UIWindowScene *ws = (UIWindowScene *)scene;
    self.window = [[UIWindow alloc] initWithWindowScene:ws];
    self.window.backgroundColor = [UIColor blackColor];

    @try { prefs_keep_copy(); } @catch (__unused id e) {}

    UIViewController *root = nil;
    @try {
        root = [LaraBridge makeRootViewController];
    } @catch (__unused id e) {
        root = nil;
    }
    if (!root) {
        UIViewController *fallback = [UIViewController new];
        fallback.view.backgroundColor = [UIColor blackColor];
        UILabel *label = [UILabel new];
        label.text = @"laraTweak\nЗапуск...";
        label.numberOfLines = 2;
        label.textAlignment = NSTextAlignmentCenter;
        label.textColor = [UIColor whiteColor];
        label.frame = fallback.view.bounds;
        label.autoresizingMask = UIViewAutoresizingFlexibleWidth | UIViewAutoresizingFlexibleHeight;
        [fallback.view addSubview:label];
        root = fallback;
    }
    self.window.rootViewController = root;
    [self.window makeKeyAndVisible];

    // Delay legacy controller side effects (auto-inject/arg parsing) so UI appears first.
    dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (int64_t)(1.0 * NSEC_PER_SEC)), dispatch_get_main_queue(), ^{
        @try {
            MainViewController *log = [MainViewController shared];
            [log loadViewIfNeeded];
        } @catch (__unused id e) {}
    });
}

- (void)sceneDidDisconnect:(UIScene *)scene {}
- (void)sceneDidBecomeActive:(UIScene *)scene {}
- (void)sceneWillResignActive:(UIScene *)scene {}
- (void)sceneWillEnterForeground:(UIScene *)scene {}
- (void)sceneDidEnterBackground:(UIScene *)scene {}

@end
