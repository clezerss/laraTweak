//  Bridging header for laraTweak (Swift <-> ObjC)

#import <Foundation/Foundation.h>
#import <UIKit/UIKit.h>
#import "Prefs.h"
#import "Sources.h"
#import "AppInject.h"

// Injection / log (ViewController.m)
void inject_in_background(void (^ _Nonnull done)(NSString * _Nullable why));
void app_log(const char * _Nonnull line);
NSString * _Nullable app_log_text(void);

// Respring (Respring.m)
void respring_present(UIViewController * _Nonnull host);
