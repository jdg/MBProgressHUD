//
//  MBHudDemoAppDelegate.m
//  HudDemo
//
//  Created by Matej Bukovinski on 2.4.09.
//  Copyright © 2009-2016 Matej Bukovinski. All rights reserved.
//

#import "MBHudDemoAppDelegate.h"
#import "MBHudDemoViewController.h"


@implementation MBHudDemoAppDelegate

- (BOOL)application:(UIApplication *)application didFinishLaunchingWithOptions:(NSDictionary *)launchOptions {
    return YES;
}

@end


@implementation MBHudDemoSceneDelegate

- (void)scene:(UIScene *)scene willConnectToSession:(UISceneSession *)session options:(UISceneConnectionOptions *)connectionOptions {
    // The window is created from Main.storyboard (UISceneStoryboardFile in Info.plist).
    self.window.tintColor = [UIColor colorWithRed:.337f green:.57f blue:.731f alpha:1.f];
}

@end
