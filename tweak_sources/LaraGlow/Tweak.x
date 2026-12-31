#import <UIKit/UIKit.h>
%hook SBIconView
- (void)didMoveToWindow { %orig; if(self.window){ self.layer.shadowColor=[UIColor colorWithRed:0.65 green:0.54 blue:0.98 alpha:1].CGColor; self.layer.shadowRadius=8; self.layer.shadowOpacity=0.25; self.layer.shadowOffset=CGSizeZero; } }
%end
