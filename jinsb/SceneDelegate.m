//  SceneDelegate.m - laraTweak (stable UI)

#import "SceneDelegate.h"
#import "ViewController.h"
#import "Prefs.h"
#import "Sources.h"
#import "AppInject.h"
#import "LaraBackup.h"

@interface SceneDelegate ()
@end

@implementation SceneDelegate

- (void)scene:(UIScene *)scene willConnectToSession:(UISceneSession *)session options:(UISceneConnectionOptions *)connectionOptions {
    @try { prefs_keep_copy(); } @catch (__unused id e) {}
    @try { [LaraBackup start]; } @catch (__unused id e) {}

    UINavigationController *log = [[UINavigationController alloc] initWithRootViewController:[MainViewController shared]];
    log.tabBarItem = [[UITabBarItem alloc] initWithTitle:@"Log" image:[UIImage systemImageNamed:@"text.alignleft"] tag:0];
    UINavigationController *tweaks = [[UINavigationController alloc] initWithRootViewController:[TweaksViewController new]];
    tweaks.tabBarItem = [[UITabBarItem alloc] initWithTitle:@"Tweaks" image:[UIImage systemImageNamed:@"slider.horizontal.3"] tag:1];
    UINavigationController *sources = [[UINavigationController alloc] initWithRootViewController:[SourcesViewController new]];
    sources.tabBarItem = [[UITabBarItem alloc] initWithTitle:@"Sources" image:[UIImage systemImageNamed:@"shippingbox"] tag:2];
    UINavigationController *apps = [[UINavigationController alloc] initWithRootViewController:[AppsViewController new]];
    apps.tabBarItem = [[UITabBarItem alloc] initWithTitle:@"Apps" image:[UIImage systemImageNamed:@"app.badge.checkmark"] tag:3];
    UITabBarController *tabs = [UITabBarController new];
    tabs.viewControllers = @[log, tweaks, apps, sources];
    tabs.overrideUserInterfaceStyle = UIUserInterfaceStyleDark;
    if ([NSProcessInfo.processInfo.arguments containsObject:@"tab=apps"]) tabs.selectedIndex = 2;
    if ([NSProcessInfo.processInfo.arguments containsObject:@"tab=tweaks"]) tabs.selectedIndex = 1;
    if ([NSProcessInfo.processInfo.arguments containsObject:@"tab=sources"]) tabs.selectedIndex = 3;
    self.window.rootViewController = tabs;
    [log.viewControllers.firstObject loadViewIfNeeded];
}

- (void)sceneDidDisconnect:(UIScene *)scene {}
- (void)sceneDidBecomeActive:(UIScene *)scene {}
- (void)sceneWillResignActive:(UIScene *)scene {}
- (void)sceneWillEnterForeground:(UIScene *)scene {}
- (void)sceneDidEnterBackground:(UIScene *)scene {}

@end
