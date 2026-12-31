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

    prefs_keep_copy();
    // Keep legacy log controller alive (it owns launch-arg handling & injection wiring).
    MainViewController *log = [MainViewController shared];
    (void)log;

    UIViewController *root = [LaraBridge makeRootViewController];
    self.window.rootViewController = root;
    [self.window makeKeyAndVisible];

    // Ensure log controller runs its viewDidLoad side effects (arg parsing, auto-inject rules).
    [log loadViewIfNeeded];
}

- (void)sceneDidDisconnect:(UIScene *)scene {}
- (void)sceneDidBecomeActive:(UIScene *)scene {}
- (void)sceneWillResignActive:(UIScene *)scene {}
- (void)sceneWillEnterForeground:(UIScene *)scene {}
- (void)sceneDidEnterBackground:(UIScene *)scene {}

@end
