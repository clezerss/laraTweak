#import "LaraBackup.h"

@implementation LaraBackup

+ (NSURL *)backupURL {
    return [[NSFileManager.defaultManager URLsForDirectory:NSDocumentDirectory inDomains:NSUserDomainMask].firstObject URLByAppendingPathComponent:@"lara_tweaks_backup.json"];
}

+ (void)start {
    [self restoreIfNeeded];
    [self backupNow];
    static id obs;
    static dispatch_once_t once;
    dispatch_once(&once, ^{
        obs = [NSNotificationCenter.defaultCenter addObserverForName:NSUserDefaultsDidChangeNotification object:nil queue:NSOperationQueue.mainQueue usingBlock:^(NSNotification * _Nonnull note) {
            [self backupNow];
        }];
    });
}

+ (void)backupNow {
    NSDictionary *dict = [NSUserDefaults.standardUserDefaults dictionaryRepresentation];
    NSMutableDictionary *prefs = [NSMutableDictionary dictionary];
    for (NSString *k in dict) {
        if ([k hasPrefix:@"pref."] || [k hasPrefix:@"lara."] || [k isEqualToString:@"injectOnLaunch"] || [k isEqualToString:@"returnToHomeScreen"]) {
            id v = dict[k];
            if (v) prefs[k] = v;
        }
    }
    if (![NSJSONSerialization isValidJSONObject:prefs]) return;
    NSData *data = [NSJSONSerialization dataWithJSONObject:prefs options:NSJSONWritingPrettyPrinted | NSJSONWritingSortedKeys error:nil];
    if (data) [data writeToURL:[self backupURL] atomically:YES];
}

+ (BOOL)restoreIfNeeded {
    NSData *data = [NSData dataWithContentsOfURL:[self backupURL]];
    if (!data) return NO;
    NSDictionary *prefs = [NSJSONSerialization JSONObjectWithData:data options:0 error:nil];
    if (![prefs isKindOfClass:[NSDictionary class]]) return NO;
    NSUserDefaults *d = NSUserDefaults.standardUserDefaults;
    NSInteger restored = 0;
    for (NSString *k in prefs) {
        if (![d objectForKey:k]) { [d setObject:prefs[k] forKey:k]; restored++; }
    }
    if (![d objectForKey:@"injectOnLaunch"]) [d setBool:YES forKey:@"injectOnLaunch"];
    if (restored > 0) [d synchronize];
    return restored > 0;
}

+ (NSURL *)exportURL {
    [self backupNow];
    NSURL *src = [self backupURL];
    if (![[NSFileManager defaultManager] fileExistsAtPath:src.path]) return nil;
    NSURL *tmp = [[NSFileManager defaultManager].temporaryDirectory URLByAppendingPathComponent:@"laraTweak-config.json"];
    [[NSFileManager defaultManager] removeItemAtURL:tmp error:nil];
    NSError *err = nil;
    [[NSFileManager defaultManager] copyItemAtURL:src toURL:tmp error:&err];
    return err ? src : tmp;
}

+ (BOOL)importFromURL:(NSURL *)url {
    BOOL access = [url startAccessingSecurityScopedResource];
    NSData *data = [NSData dataWithContentsOfURL:url];
    if (access) [url stopAccessingSecurityScopedResource];
    if (!data) return NO;
    NSDictionary *prefs = [NSJSONSerialization JSONObjectWithData:data options:0 error:nil];
    if (![prefs isKindOfClass:[NSDictionary class]]) return NO;
    NSUserDefaults *d = NSUserDefaults.standardUserDefaults;
    for (NSString *k in prefs) { [d setObject:prefs[k] forKey:k]; }
    [d synchronize];
    [self backupNow];
    [[NSNotificationCenter defaultCenter] postNotificationName:NSUserDefaultsDidChangeNotification object:nil];
    return YES;
}

@end
