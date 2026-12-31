#import <UIKit/UIKit.h>
static BOOL enabled(void){ NSDictionary *d=[[NSUserDefaults standardUserDefaults] persistentDomainForName:NSBundle.mainBundle.bundleIdentifier]; id v=d[@"pref.HyperShade.enabled"]; return v? [v boolValue]: YES; }
%hook CCUIModularControlCenterOverlayViewController
- (void)viewDidLoad { %orig; if(!enabled()) return; self.view.layer.cornerRadius = 28; self.view.clipsToBounds = YES; }
%end
