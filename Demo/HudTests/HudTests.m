//
//  HudTests.m
//  HudTests
//
//  Created by Matej Bukovinski on 31. 01. 16.
//  Copyright © 2016 Matej Bukovinski. All rights reserved.
//

#import <XCTest/XCTest.h>
#import "MBProgressHUD.h"


#define weakify(var) __weak typeof(var) weak_##var = var;

#define strongify(var) \
_Pragma("clang diagnostic push") \
_Pragma("clang diagnostic ignored \"-Wshadow\"") \
__strong typeof(var) var = weak_##var; \
_Pragma("clang diagnostic pop")

#define MBTestHUDIsVisible(hud, rootView) \
do { \
XCTAssertEqualObjects(hud.superview, rootView, @"The hud should be added to the view."); \
XCTAssertEqual(hud.alpha, 1.f, @"The HUD should be visible."); \
XCTAssertFalse(hud.hidden, @"The HUD should be visible."); \
XCTAssertEqual(hud.bezelView.alpha, 1.f, @"The HUD should be visible."); \
} while (0)

#define MBTestHUDIsHiden(hud, rootView) \
do { \
XCTAssertEqual(hud.alpha, 0.f, @"The hud should be faded out."); \
} while (0)

#define MBTestHUDIsHidenAndRemoved(hud, rootView) \
do { \
XCTAssertFalse([rootView.subviews containsObject:hud], @"The HUD should not be part of the view hierarchy."); \
MBTestHUDIsHiden(hud, rootView); \
XCTAssertNil(hud.superview, @"The HUD should not have a superview."); \
} while (0)

@interface MBProgressHUD (Tests)
- (UIView *)initialAccessibilityElement;
@end


@interface HudTests : XCTestCase <MBProgressHUDDelegate>

@property (nonatomic) XCTestExpectation *hideExpectation;
@property (nonatomic, copy) dispatch_block_t hideChecks;

@end


@implementation HudTests

#pragma mark - Initialization

- (void)testInitializers {
    XCTAssertNotNil([[MBProgressHUD alloc] initWithView:[UIView new]]);
    UIView *nilView = nil;
    XCTAssertThrows([[MBProgressHUD alloc] initWithView:nilView]);
    XCTAssertNotNil([[MBProgressHUD alloc] initWithFrame:CGRectZero]);
    NSKeyedUnarchiver *dummyUnarchiver = [[NSKeyedUnarchiver alloc] initForReadingFromData:[NSData data] error:nil];
    XCTAssertNotNil([[MBProgressHUD alloc] initWithCoder:dummyUnarchiver]);
}

#pragma mark - Convenience

- (void)testNonAnimatedConvenienceHUDPresentation {
    UIViewController *rootViewController = UIApplication.sharedApplication.windows.firstObject.rootViewController;
    UIView *rootView = rootViewController.view;

    MBProgressHUD *hud = [MBProgressHUD showHUDAddedTo:rootView animated:NO];

    XCTAssertNotNil(hud, @"A HUD should be created.");
    MBTestHUDIsVisible(hud, rootView);

    XCTAssertEqual(hud.bezelView.alpha, 1.f, @"The HUD should be visible.");
    XCTAssertFalse([hud.bezelView.layer.animationKeys containsObject:@"opacity"], @"The opacity should NOT be animated.");

    XCTAssertEqualObjects([MBProgressHUD HUDForView:rootView], hud, @"The HUD should be found via the convenience operation.");

    XCTAssertTrue([MBProgressHUD hideHUDForView:rootView animated:NO], @"The HUD should be found and removed.");

    MBTestHUDIsHidenAndRemoved(hud, rootView);

    XCTAssertFalse([MBProgressHUD hideHUDForView:rootView animated:NO], @"A subsequent HUD hide operation should fail.");
}

- (void)testAnimatedConvenienceHUDPresentation {
    UIViewController *rootViewController = UIApplication.sharedApplication.windows.firstObject.rootViewController;
    UIView *rootView = rootViewController.view;

    self.hideExpectation = [self expectationWithDescription:@"The hudWasHidden: delegate should have been called."];

    MBProgressHUD *hud = [MBProgressHUD showHUDAddedTo:rootView animated:YES];
    hud.delegate = self;

    XCTAssertNotNil(hud, @"A HUD should be created.");
    MBTestHUDIsVisible(hud, rootView);

    XCTAssertEqual(hud.bezelView.alpha, 1.f, @"The HUD should be visible.");
    XCTAssertTrue([hud.bezelView.layer.animationKeys containsObject:@"opacity"], @"The opacity should be animated.");

    XCTAssertEqualObjects([MBProgressHUD HUDForView:rootView], hud, @"The HUD should be found via the convenience operation.");

    XCTAssertTrue([MBProgressHUD hideHUDForView:rootView animated:YES], @"The HUD should be found and removed.");

    XCTAssertTrue([rootView.subviews containsObject:hud], @"The HUD should still be part of the view hierarchy.");
    XCTAssertEqual(hud.alpha, 1.f, @"The hud should still be visible.");
    XCTAssertEqualObjects(hud.superview, rootView, @"The hud should be added to the view.");
    XCTAssertEqual(hud.bezelView.alpha, 0.f, @"The HUD bezel should be animated out.");
    XCTAssertTrue([hud.bezelView.layer.animationKeys containsObject:@"opacity"], @"The opacity should be animated.");

    weakify(self);
    self.hideChecks = ^{
        strongify(self);
        MBTestHUDIsHidenAndRemoved(hud, rootView);

        XCTAssertFalse([MBProgressHUD hideHUDForView:rootView animated:YES], @"A subsequent HUD hide operation should fail.");
    };

    [self waitForExpectationsWithTimeout:5. handler:nil];
}

- (void)testCompletionBlock {
    UIViewController *rootViewController = UIApplication.sharedApplication.windows.firstObject.rootViewController;
    UIView *rootView = rootViewController.view;

    self.hideExpectation = [self expectationWithDescription:@"The hudWasHidden: delegate should have been called."];
    XCTestExpectation *completionExpectation = [self expectationWithDescription:@"The completionBlock: should have been called."];

    MBProgressHUD *hud = [MBProgressHUD showHUDAddedTo:rootView animated:YES];
    hud.delegate = self;
    hud.completionBlock = ^{
        [completionExpectation fulfill];
    };

    [hud hideAnimated:YES];

    [self waitForExpectationsWithTimeout:5. handler:nil];
}

#pragma mark - Modes

- (void)testRoundDeterminate {
    UIViewController *rootViewController = UIApplication.sharedApplication.windows.firstObject.rootViewController;
    UIView *rootView = rootViewController.view;

    MBProgressHUD *hud = [[MBProgressHUD alloc] initWithView:rootView];
    hud.mode = MBProgressHUDModeDeterminate;
    [rootView addSubview:hud];
    [hud showAnimated:NO];

    MBTestHUDIsVisible(hud, rootView);
    XCTAssertNotNil([self view:hud firstSubviewOfClass:[MBRoundProgressView class]]);

    XCTAssertTrue([MBProgressHUD hideHUDForView:rootView animated:NO], @"The HUD should be found and removed.");
    MBTestHUDIsHidenAndRemoved(hud, rootView);
}

- (void)testRoundAnnularDeterminate {
    UIViewController *rootViewController = UIApplication.sharedApplication.windows.firstObject.rootViewController;
    UIView *rootView = rootViewController.view;

    MBProgressHUD *hud = [[MBProgressHUD alloc] initWithView:rootView];
    hud.mode = MBProgressHUDModeAnnularDeterminate;
    [rootView addSubview:hud];
    [hud showAnimated:NO];

    MBTestHUDIsVisible(hud, rootView);
    XCTAssertNotNil([self view:hud firstSubviewOfClass:[MBRoundProgressView class]]);

    XCTAssertTrue([MBProgressHUD hideHUDForView:rootView animated:NO], @"The HUD should be found and removed.");
    MBTestHUDIsHidenAndRemoved(hud, rootView);
}

- (void)testDeterminateHorizontalBar {
    UIViewController *rootViewController = UIApplication.sharedApplication.windows.firstObject.rootViewController;
    UIView *rootView = rootViewController.view;

    MBProgressHUD *hud = [[MBProgressHUD alloc] initWithView:rootView];
    hud.mode = MBProgressHUDModeDeterminateHorizontalBar;
    [rootView addSubview:hud];
    [hud showAnimated:NO];

    MBTestHUDIsVisible(hud, rootView);
    XCTAssertNotNil([self view:hud firstSubviewOfClass:[MBBarProgressView class]]);

    XCTAssertTrue([MBProgressHUD hideHUDForView:rootView animated:NO], @"The HUD should be found and removed.");
    MBTestHUDIsHidenAndRemoved(hud, rootView);

}

#pragma mark - Customization

- (void)testEffectViewOrderAfterSettingBlurStyle {
    UIViewController *rootViewController = UIApplication.sharedApplication.windows.firstObject.rootViewController;
    UIView *rootView = rootViewController.view;

    MBProgressHUD *hud = [[MBProgressHUD alloc] initWithView:rootView];

    [hud.bezelView.subviews enumerateObjectsUsingBlock:^(UIView *view, NSUInteger idx, BOOL *stop) {
        XCTAssert(![view isKindOfClass:UIVisualEffectView.class] || idx == 0, @"Just the first subview should be a visual effect view.");
    }];

    hud.bezelView.blurEffectStyle = UIBlurEffectStyleDark;

    [hud.bezelView.subviews enumerateObjectsUsingBlock:^(UIView *view, NSUInteger idx, BOOL *stop) {
        XCTAssert(![view isKindOfClass:UIVisualEffectView.class] || idx == 0, @"Just the first subview should be a visual effect view even after changing the blurEffectStyle.");
    }];
}

#pragma mark - Delay

- (void)testDelayedHide {
    UIViewController *rootViewController = UIApplication.sharedApplication.windows.firstObject.rootViewController;
    UIView *rootView = rootViewController.view;

    self.hideExpectation = [self expectationWithDescription:@"The hudWasHidden: delegate should have been called."];

    MBProgressHUD *hud = [MBProgressHUD showHUDAddedTo:rootView animated:NO];
    hud.delegate = self;

    XCTAssertNotNil(hud, @"A HUD should be created.");

    [hud hideAnimated:NO afterDelay:2];

    MBTestHUDIsVisible(hud, rootView);

    dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (int64_t)(1 * NSEC_PER_SEC)), dispatch_get_main_queue(), ^{
        MBTestHUDIsVisible(hud, rootView);
    });

    XCTestExpectation *hideCheckExpectation = [self expectationWithDescription:@"Hide check"];
    dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (int64_t)(3 * NSEC_PER_SEC)), dispatch_get_main_queue(), ^{
        // After the grace time passes, the HUD should still not be shown.
        MBTestHUDIsHidenAndRemoved(hud, rootView);
        [hideCheckExpectation fulfill];
    });

    [self waitForExpectationsWithTimeout:5. handler:nil];

    MBTestHUDIsHidenAndRemoved(hud, rootView);
}

- (void)testDelayedHideDoesNotRace {
    // https://github.com/jdg/MBProgressHUD/issues/503
    UIViewController *rootViewController = UIApplication.sharedApplication.windows.firstObject.rootViewController;
    UIView *rootView = rootViewController.view;

    MBProgressHUD *hud = [[MBProgressHUD alloc] initWithView:rootView];
    [rootView addSubview:hud];

    [hud showAnimated:YES];
    [hud hideAnimated:YES afterDelay:0.3];
    MBTestHUDIsVisible(hud, rootView);

    XCTestExpectation *hideCheckExpectation = [self expectationWithDescription:@"Hide check"];
    dispatch_after(dispatch_time(DISPATCH_TIME_NOW, 0.3 * NSEC_PER_SEC), dispatch_get_main_queue(), ^{
        [hud showAnimated:YES];
        [hud hideAnimated:YES afterDelay:0.3];
        dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (int64_t)(1 * NSEC_PER_SEC)), dispatch_get_main_queue(), ^{
            MBTestHUDIsHiden(hud, rootView);
            [hideCheckExpectation fulfill];
        });
    });

    [self waitForExpectationsWithTimeout:5. handler:nil];

    [hud removeFromSuperview];
    MBTestHUDIsHidenAndRemoved(hud, rootView);
}

#pragma mark - NSProgress

- (void)testHUDWithProgressObjectIsReleasedWhenRemovedWithoutHiding {
    UIView *rootView = [[UIView alloc] initWithFrame:CGRectMake(0.f, 0.f, 320.f, 480.f)];
    __weak MBProgressHUD *weakHUD;
    @autoreleasepool {
        MBProgressHUD *hud = [MBProgressHUD showHUDAddedTo:rootView animated:NO];
        hud.progressObject = [NSProgress progressWithTotalUnitCount:10];
        weakHUD = hud;
        [hud removeFromSuperview];
    }
    XCTAssertNil(weakHUD, @"The display link should not keep the removed HUD alive.");
}

#pragma mark - Reuse

- (void)testNonAnimatedHudReuse {
    UIViewController *rootViewController = UIApplication.sharedApplication.windows.firstObject.rootViewController;
    UIView *rootView = rootViewController.view;

    MBProgressHUD *hud = [[MBProgressHUD alloc] initWithView:rootView];
    [rootView addSubview:hud];
    [hud showAnimated:NO];

    XCTAssertNotNil(hud, @"A HUD should be created.");

    [hud hideAnimated:NO];
    [hud showAnimated:NO];

    MBTestHUDIsVisible(hud, rootView);

    [hud hideAnimated:NO];
    [hud removeFromSuperview];
}

- (void)testMixedHudReuseWithZoomInAnimation {
    // https://github.com/jdg/MBProgressHUD/issues/335
    UIViewController *rootViewController = UIApplication.sharedApplication.windows.firstObject.rootViewController;
    UIView *rootView = rootViewController.view;

    MBProgressHUD *hud = [[MBProgressHUD alloc] initWithView:rootView];
    hud.animationType = MBProgressHUDAnimationZoomIn;
    [rootView addSubview:hud];
    [hud showAnimated:NO];

    [hud hideAnimated:YES];
    [hud showAnimated:NO];

    XCTAssertTrue(CGAffineTransformIsIdentity(hud.bezelView.transform), @"The bezel should not be scaled.");
    MBTestHUDIsVisible(hud, rootView);
    XCTAssertEqual(hud.backgroundView.alpha, 1.f, @"The background view should be visible.");

    [hud hideAnimated:NO];

    XCTAssertEqual(hud.bezelView.alpha, 0.f, @"The bezel should be hidden.");
    XCTAssertEqual(hud.backgroundView.alpha, 0.f, @"The background view should be hidden.");

    [hud removeFromSuperview];
}

- (void)testUnfinishedHidingAnimation {
  UIViewController *rootViewController = UIApplication.sharedApplication.windows.firstObject.rootViewController;
  UIView *rootView = rootViewController.view;

  MBProgressHUD *hud = [MBProgressHUD showHUDAddedTo:rootView animated:NO];

  [hud hideAnimated:YES];

  // Cancel all animations. It will cause `UIView+animate...` to call completionBlock with `finished = NO`.
  // It's same as if you call `[hud hideAnimated:YES]` while the app is in background.
  [hud.bezelView.layer removeAllAnimations];
  [hud.backgroundView.layer removeAllAnimations];

  XCTestExpectation *hideCheckExpectation = [self expectationWithDescription:@"Hide check"];
  dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (int64_t)(3 * NSEC_PER_SEC)), dispatch_get_main_queue(), ^{
    // After the grace time passes, the HUD should still not be shown.
    MBTestHUDIsHidenAndRemoved(hud, rootView);
    [hideCheckExpectation fulfill];
  });

  [self waitForExpectationsWithTimeout:5. handler:nil];

  MBTestHUDIsHidenAndRemoved(hud, rootView);
}

- (void)testAnimatedImmediateHudReuse {
    UIViewController *rootViewController = UIApplication.sharedApplication.windows.firstObject.rootViewController;
    UIView *rootView = rootViewController.view;

    XCTestExpectation *hideExpectation = [self expectationWithDescription:@"The hud should have been hidden."];

    MBProgressHUD *hud = [[MBProgressHUD alloc] initWithView:rootView];
    [rootView addSubview:hud];
    [hud showAnimated:YES];

    XCTAssertNotNil(hud, @"A HUD should be created.");

    [hud hideAnimated:YES];
    [hud showAnimated:YES];

    dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (int64_t)(1 * NSEC_PER_SEC)), dispatch_get_main_queue(), ^{
        MBTestHUDIsVisible(hud, rootView);

        [hud hideAnimated:NO];
        [hud removeFromSuperview];

        [hideExpectation fulfill];
    });

    [self waitForExpectationsWithTimeout:5. handler:nil];
}

#pragma mark - Min show time

- (void)testMinShowTime {
    UIViewController *rootViewController = UIApplication.sharedApplication.windows.firstObject.rootViewController;
    UIView *rootView = rootViewController.view;

    self.hideExpectation = [self expectationWithDescription:@"The hudWasHidden: delegate should have been called."];

    MBProgressHUD *hud = [[MBProgressHUD alloc] initWithView:rootView];
    hud.delegate = self;
    hud.removeFromSuperViewOnHide = YES;
    hud.minShowTime = 2.;
    [rootView addSubview:hud];
    [hud showAnimated:YES];

    XCTAssertNotNil(hud, @"A HUD should be created.");

    [hud hideAnimated:YES];

    __block BOOL checkedAfterOneSecond = NO;
    dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (int64_t)(1 * NSEC_PER_SEC)), dispatch_get_main_queue(), ^{
        // Check that the hud is still visible
        MBTestHUDIsVisible(hud, rootView);
        checkedAfterOneSecond = YES;
    });

    weakify(self);
    self.hideChecks = ^{
        strongify(self);
        XCTAssertTrue(checkedAfterOneSecond);
    };

    [self waitForExpectationsWithTimeout:5. handler:nil];

    MBTestHUDIsHidenAndRemoved(hud, rootView);
}

#pragma mark - Grace time

- (void)testGraceTime {
    UIViewController *rootViewController = UIApplication.sharedApplication.windows.firstObject.rootViewController;
    UIView *rootView = rootViewController.view;

    self.hideExpectation = [self expectationWithDescription:@"The hudWasHidden: delegate should have been called."];

    MBProgressHUD *hud = [[MBProgressHUD alloc] initWithView:rootView];
    hud.delegate = self;
    hud.removeFromSuperViewOnHide = YES;
    hud.graceTime = 2.;
    [rootView addSubview:hud];
    [hud showAnimated:YES];

    XCTAssertNotNil(hud, @"A HUD should be created.");

    // The HUD should be added to the view but still hidden
    XCTAssertEqualObjects(hud.superview, rootView, @"The hud should be added to the view."); \
    XCTAssertEqual(hud.alpha, 0.f, @"The HUD should not be visible."); \
    XCTAssertFalse(hud.hidden, @"The HUD should be visible."); \
    XCTAssertEqual(hud.bezelView.alpha, 0.f, @"The HUD should not be visible."); \


    dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (int64_t)(1 * NSEC_PER_SEC)), dispatch_get_main_queue(), ^{
        // The HUD should be added to the view but still hidden
        XCTAssertEqualObjects(hud.superview, rootView, @"The hud should be added to the view."); \
        XCTAssertEqual(hud.alpha, 0.f, @"The HUD should not be visible."); \
        XCTAssertFalse(hud.hidden, @"The HUD should be visible."); \
        XCTAssertEqual(hud.bezelView.alpha, 0.f, @"The HUD should not be visible."); \
    });

    dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (int64_t)(3 * NSEC_PER_SEC)), dispatch_get_main_queue(), ^{
        // After the grace time passes, the HUD should be shown.
        MBTestHUDIsVisible(hud, rootView);
        [hud hideAnimated:YES];
    });

    [self waitForExpectationsWithTimeout:5. handler:nil];

    MBTestHUDIsHidenAndRemoved(hud, rootView);
}

- (void)testDelayedHideDuringGraceTime {
    // https://github.com/jdg/MBProgressHUD/issues/605
    UIViewController *rootViewController = UIApplication.sharedApplication.windows.firstObject.rootViewController;
    UIView *rootView = rootViewController.view;

    self.hideExpectation = [self expectationWithDescription:@"The hudWasHidden: delegate should have been called."];

    MBProgressHUD *hud = [[MBProgressHUD alloc] initWithView:rootView];
    hud.delegate = self;
    hud.removeFromSuperViewOnHide = YES;
    hud.graceTime = 0.5;
    [rootView addSubview:hud];
    [hud showAnimated:NO];
    [hud hideAnimated:NO afterDelay:2.];

    dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (int64_t)(1.25 * NSEC_PER_SEC)), dispatch_get_main_queue(), ^{
        // The grace time has passed, so the HUD shows. The delayed hide is still pending.
        MBTestHUDIsVisible(hud, rootView);
    });

    [self waitForExpectationsWithTimeout:5. handler:nil];

    MBTestHUDIsHidenAndRemoved(hud, rootView);
}

- (void)testHideBeforeGraceTimeElapsed {
    UIViewController *rootViewController = UIApplication.sharedApplication.windows.firstObject.rootViewController;
    UIView *rootView = rootViewController.view;

    self.hideExpectation = [self expectationWithDescription:@"The hudWasHidden: delegate should have been called."];

    MBProgressHUD *hud = [[MBProgressHUD alloc] initWithView:rootView];
    hud.delegate = self;
    hud.removeFromSuperViewOnHide = YES;
    hud.graceTime = 2.;
    [rootView addSubview:hud];
    [hud showAnimated:YES];

    XCTAssertNotNil(hud, @"A HUD should be created.");

    // The HUD should be added to the view but still hidden
    XCTAssertEqualObjects(hud.superview, rootView, @"The hud should be added to the view."); \
    XCTAssertEqual(hud.alpha, 0.f, @"The HUD should not be visible."); \
    XCTAssertFalse(hud.hidden, @"The HUD should be visible."); \
    XCTAssertEqual(hud.bezelView.alpha, 0.f, @"The HUD should not be visible."); \

    dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (int64_t)(1 * NSEC_PER_SEC)), dispatch_get_main_queue(), ^{
        // The HUD should be added to the view but still hidden
        XCTAssertEqualObjects(hud.superview, rootView, @"The hud should be added to the view."); \
        XCTAssertEqual(hud.alpha, 0.f, @"The HUD should not be visible."); \
        XCTAssertFalse(hud.hidden, @"The HUD should be visible."); \
        XCTAssertEqual(hud.bezelView.alpha, 0.f, @"The HUD should not be visible."); \
        [hud hideAnimated:YES];
    });

    XCTestExpectation *hideCheckExpectation = [self expectationWithDescription:@"Hide check"];
    dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (int64_t)(3 * NSEC_PER_SEC)), dispatch_get_main_queue(), ^{
        // After the grace time passes, the HUD should still not be shown.
        MBTestHUDIsHidenAndRemoved(hud, rootView);
        [hideCheckExpectation fulfill];
    });

    [self waitForExpectationsWithTimeout:5. handler:nil];

    MBTestHUDIsHidenAndRemoved(hud, rootView);
}

#pragma mark - Customization

- (void)testShape {
    UIViewController *rootViewController = UIApplication.sharedApplication.windows.firstObject.rootViewController;
    UIView *rootView = rootViewController.view;

    MBProgressHUD *hud = [[MBProgressHUD alloc] initWithView:rootView];
    hud.removeFromSuperViewOnHide = YES;
    hud.offset = CGPointMake(50, 50);
    hud.square = YES;
    hud.label.text = @"Some long text...";
    [rootView addSubview:hud];
    [hud showAnimated:NO];

    [hud setNeedsLayout];
    [hud layoutIfNeeded];

    CGRect frame = hud.bezelView.frame;
    XCTAssertEqual(frame.size.width, frame.size.height);

    [hud hideAnimated:NO];

    MBTestHUDIsHidenAndRemoved(hud, rootView);
}

#pragma mark - Custom view

- (void)testCustomViewMovedToAnotherHUD {
    // https://github.com/jdg/MBProgressHUD/issues/660
    UIViewController *rootViewController = UIApplication.sharedApplication.windows.firstObject.rootViewController;
    UIView *rootView = rootViewController.view;

    UIView *customView = [[UIView alloc] initWithFrame:CGRectMake(0.f, 0.f, 37.f, 37.f)];

    MBProgressHUD *first = [MBProgressHUD showHUDAddedTo:rootView animated:NO];
    first.mode = MBProgressHUDModeCustomView;
    first.customView = customView;
    [first layoutIfNeeded];

    MBProgressHUD *second = [MBProgressHUD showHUDAddedTo:rootView animated:NO];
    second.mode = MBProgressHUDModeCustomView;
    second.customView = customView;
    [second layoutIfNeeded];

    XCTAssertEqualObjects(customView.superview, second.bezelView, @"The custom view should be in the second HUD.");

    // The first HUD no longer holds the custom view. Laying it out again must not crash.
    [first setNeedsUpdateConstraints];
    XCTAssertNoThrow([first layoutIfNeeded]);

    // Changing the first HUD's mode must not take the custom view away from the second HUD.
    first.mode = MBProgressHUDModeIndeterminate;
    XCTAssertEqualObjects(customView.superview, second.bezelView, @"The custom view should stay in the second HUD.");
    first.mode = MBProgressHUDModeCustomView;
    XCTAssertEqualObjects(customView.superview, first.bezelView, @"Switching back to custom view mode should take the view back.");

    // Setting the same custom view again after it moved should take it back too.
    second.customView = customView;
    XCTAssertEqualObjects(customView.superview, second.bezelView, @"The custom view should be back in the second HUD.");
    first.customView = customView;
    XCTAssertEqualObjects(customView.superview, first.bezelView, @"The custom view should be back in the first HUD.");
    XCTAssertNoThrow([second layoutIfNeeded]);

    [first hideAnimated:NO];
    [second hideAnimated:NO];
    MBTestHUDIsHidenAndRemoved(first, rootView);
    MBTestHUDIsHidenAndRemoved(second, rootView);
}

#pragma mark - Layout

- (void)testShowInsideAnimationBlockLaysOutImmediately {
    // https://github.com/jdg/MBProgressHUD/issues/363
    UIViewController *rootViewController = UIApplication.sharedApplication.windows.firstObject.rootViewController;
    UIView *rootView = rootViewController.view;

    // Like a keyboard animation: the HUD is shown inside an animation block that also lays out the view hierarchy.
    __block MBProgressHUD *hud;
    [UIView animateWithDuration:1. animations:^{
        hud = [MBProgressHUD showHUDAddedTo:rootView animated:YES];
        [rootView layoutIfNeeded];
    }];

    // The bezel should already be centered, and its position and size should not be animated.
    CGPoint center = hud.bezelView.center;
    XCTAssertEqualWithAccuracy(center.x, CGRectGetMidX(hud.bounds), 1.f);
    XCTAssertEqualWithAccuracy(center.y, CGRectGetMidY(hud.bounds), 1.f);
    for (NSString *key in hud.bezelView.layer.animationKeys) {
        XCTAssertFalse([key hasPrefix:@"position"] || [key hasPrefix:@"bounds"], @"The bezel should not animate %@.", key);
    }

    [hud hideAnimated:NO];
    MBTestHUDIsHidenAndRemoved(hud, rootView);
}

#pragma mark - Maximum width

- (void)testMaxWidthWrapsDetailsText {
    // https://github.com/jdg/MBProgressHUD/issues/551
    UIViewController *rootViewController = UIApplication.sharedApplication.windows.firstObject.rootViewController;
    UIView *rootView = rootViewController.view;
    NSString *longText = @"This is a long details text that would make the bezel as wide as the screen if nothing limited its width.";

    MBProgressHUD *hud = [[MBProgressHUD alloc] initWithView:rootView];
    hud.removeFromSuperViewOnHide = YES;
    hud.mode = MBProgressHUDModeText;
    hud.label.text = @"Title";
    hud.detailsLabel.text = longText;
    [rootView addSubview:hud];
    [hud showAnimated:NO];
    [hud layoutIfNeeded];
    CGFloat unlimitedWidth = CGRectGetWidth(hud.bezelView.frame);
    XCTAssertGreaterThan(unlimitedWidth, 200.f, @"Without a maximum, the bezel should be wider than the limit used below.");

    hud.maxWidth = 200.f;
    [hud setNeedsLayout];
    [hud layoutIfNeeded];
    XCTAssertLessThanOrEqual(CGRectGetWidth(hud.bezelView.frame), 200.f + 0.5f);
    CGFloat lineHeight = hud.detailsLabel.font.lineHeight;
    XCTAssertGreaterThan(CGRectGetHeight(hud.detailsLabel.frame), lineHeight * 1.5f, @"The details text should wrap to more lines.");

    [hud hideAnimated:NO];
    MBTestHUDIsHidenAndRemoved(hud, rootView);
}

- (void)testMaxWidthWinsOverMinSize {
    UIViewController *rootViewController = UIApplication.sharedApplication.windows.firstObject.rootViewController;
    UIView *rootView = rootViewController.view;

    MBProgressHUD *hud = [[MBProgressHUD alloc] initWithView:rootView];
    hud.removeFromSuperViewOnHide = YES;
    hud.minSize = CGSizeMake(300.f, 100.f);
    hud.maxWidth = 150.f;
    [rootView addSubview:hud];
    [hud showAnimated:NO];
    [hud layoutIfNeeded];

    XCTAssertEqualWithAccuracy(CGRectGetWidth(hud.bezelView.frame), 150.f, 0.5f);
    XCTAssertGreaterThanOrEqual(CGRectGetHeight(hud.bezelView.frame), 100.f - 0.5f);

    [hud hideAnimated:NO];
    MBTestHUDIsHidenAndRemoved(hud, rootView);
}

#pragma mark - Round progress drawing

- (void)testPieModeDrawsBackgroundTint {
    // https://github.com/jdg/MBProgressHUD/issues/546
    MBRoundProgressView *pie = [[MBRoundProgressView alloc] initWithFrame:CGRectMake(0.f, 0.f, 37.f, 37.f)];
    pie.progressTintColor = UIColor.greenColor;
    pie.backgroundTintColor = UIColor.redColor;
    pie.progress = 0.f;

    UIColor *center = [self colorAtPoint:CGPointMake(18.f, 18.f) inView:pie];
    CGFloat red = 0.f, green = 0.f, blue = 0.f, alpha = 0.f;
    [center getRed:&red green:&green blue:&blue alpha:&alpha];
    XCTAssertGreaterThan(alpha, 0.9f, @"The inside of the pie should be filled.");
    XCTAssertGreaterThan(red, 0.9f);
    XCTAssertLessThan(green, 0.1f);

    // The annular style keeps an unfilled center.
    MBRoundProgressView *ring = [[MBRoundProgressView alloc] initWithFrame:CGRectMake(0.f, 0.f, 37.f, 37.f)];
    ring.annular = YES;
    ring.backgroundTintColor = UIColor.redColor;
    center = [self colorAtPoint:CGPointMake(18.f, 18.f) inView:ring];
    [center getRed:&red green:&green blue:&blue alpha:&alpha];
    XCTAssertLessThan(alpha, 0.1f);
}

#pragma mark - Accessibility

- (void)testHUDIsAccessibilityModalWhileShown {
    UIViewController *rootViewController = UIApplication.sharedApplication.windows.firstObject.rootViewController;
    UIView *rootView = rootViewController.view;

    MBProgressHUD *hud = [[MBProgressHUD alloc] initWithView:rootView];
    hud.removeFromSuperViewOnHide = YES;
    XCTAssertFalse(hud.accessibilityViewIsModal);
    [rootView addSubview:hud];
    [hud showAnimated:NO];
    XCTAssertTrue(hud.accessibilityViewIsModal, @"VoiceOver should not reach the views under a shown HUD.");

    [hud hideAnimated:NO];
    XCTAssertFalse(hud.accessibilityViewIsModal);
    MBTestHUDIsHidenAndRemoved(hud, rootView);
}

- (void)testAccessibilityFocusStartsOnText {
    MBProgressHUD *hud = [[MBProgressHUD alloc] initWithFrame:CGRectMake(0.f, 0.f, 320.f, 480.f)];
    XCTAssertEqual([hud initialAccessibilityElement], hud, @"Without text VoiceOver picks the first element, the indicator.");

    hud.detailsLabel.text = @"Details";
    XCTAssertEqual([hud initialAccessibilityElement], hud.detailsLabel);

    hud.label.text = @"Loading...";
    for (MBProgressHUDMode mode = MBProgressHUDModeIndeterminate; mode <= MBProgressHUDModeText; mode++) {
        hud.mode = mode;
        XCTAssertEqual([hud initialAccessibilityElement], hud.label, @"Mode %ld", (long)mode);
    }
}

- (void)testHideBeforeGraceTimeLeavesAccessibilityAlone {
    UIViewController *rootViewController = UIApplication.sharedApplication.windows.firstObject.rootViewController;
    UIView *rootView = rootViewController.view;

    MBProgressHUD *hud = [[MBProgressHUD alloc] initWithView:rootView];
    hud.removeFromSuperViewOnHide = YES;
    hud.graceTime = 10.;
    [rootView addSubview:hud];
    [hud showAnimated:NO];
    XCTAssertFalse(hud.accessibilityViewIsModal, @"The HUD isn't shown during the grace time.");
    [hud hideAnimated:NO];
    XCTAssertFalse(hud.accessibilityViewIsModal);
    MBTestHUDIsHidenAndRemoved(hud, rootView);
}

- (void)testProgressIndicatorsReportPercentage {
    NSString *half = [NSNumberFormatter localizedStringFromNumber:@0.5 numberStyle:NSNumberFormatterPercentStyle];
    MBRoundProgressView *round = [MBRoundProgressView new];
    round.progress = 0.5f;
    MBBarProgressView *bar = [MBBarProgressView new];
    bar.progress = 0.5f;
    for (UIView *view in @[round, bar]) {
        XCTAssertTrue(view.isAccessibilityElement, @"%@", view);
        XCTAssertTrue(view.accessibilityTraits & UIAccessibilityTraitUpdatesFrequently, @"%@", view);
        XCTAssertEqualObjects(view.accessibilityValue, half, @"%@", view);
    }
}

#pragma mark - MBProgressHUDDelegate

- (void)hudWasHidden:(MBProgressHUD *)hud {
    if (self.hideChecks) self.hideChecks();
    self.hideChecks = nil;

    [self.hideExpectation fulfill];
    self.hideExpectation = nil;
}

#pragma mark - Helpers

- (UIColor *)colorAtPoint:(CGPoint)point inView:(UIView *)view {
    unsigned char pixel[4] = {0};
    CGColorSpaceRef colorSpace = CGColorSpaceCreateDeviceRGB();
    CGContextRef context = CGBitmapContextCreate(pixel, 1, 1, 8, 4, colorSpace, kCGImageAlphaPremultipliedLast);
    CGColorSpaceRelease(colorSpace);
    CGContextTranslateCTM(context, -point.x, -point.y);
    [view.layer renderInContext:context];
    CGContextRelease(context);
    CGFloat alpha = pixel[3] / 255.f;
    if (alpha == 0.f) return [UIColor colorWithWhite:0.f alpha:0.f];
    return [UIColor colorWithRed:pixel[0] / 255.f / alpha green:pixel[1] / 255.f / alpha blue:pixel[2] / 255.f / alpha alpha:alpha];
}

- (nullable UIView *)view:(UIView *)view firstSubviewOfClass:(Class)clazz {
    for (__unsafe_unretained UIView *subview in view.subviews) {
        if ([subview isKindOfClass:clazz]) {
            return subview;
        }
    }
    __unsafe_unretained UIView *theView;
    for (__unsafe_unretained UIView *subview in view.subviews) {
        theView = [self view:subview firstSubviewOfClass:clazz];
        if (theView) { break; }
    }
    return theView;
}

@end
