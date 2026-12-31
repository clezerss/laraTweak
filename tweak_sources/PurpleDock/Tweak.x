#import <UIKit/UIKit.h>
%hook SBDockView
- (void)didMoveToWindow { %orig; self.layer.borderWidth=1; self.layer.borderColor=[UIColor colorWithRed:0.65 green:0.54 blue:0.98 alpha:0.6].CGColor; self.layer.cornerRadius=24; }
%end
