#import <Foundation/Foundation.h>
#import <UIKit/UIKit.h>

@interface LaraBackup : NSObject
+ (void)start;
+ (void)backupNow;
+ (BOOL)restoreIfNeeded;
+ (NSURL * _Nullable)exportURL;
+ (BOOL)importFromURL:(NSURL *)url;
@end
