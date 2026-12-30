// App-local iPad Simulator integration fixture. Never link into a device build.
#import <GameController/GameController.h>
#import <Foundation/Foundation.h>
#if !TARGET_OS_SIMULATOR
#error Virtual controller fixture requires an iPad Simulator
#endif

static GCVirtualController *controller;
static dispatch_source_t clockSource;

static void startControllerTest() API_AVAILABLE(ios(17.0)) {
    if (![NSProcessInfo.processInfo.arguments containsObject:@"--test-controller"]) return;
    NSString *folder = NSSearchPathForDirectoriesInDomains(NSDocumentDirectory, NSUserDomainMask, YES).firstObject;
    NSString *path = [folder stringByAppendingPathComponent:@"controller-step"];
    [[NSFileManager defaultManager] removeItemAtPath:path error:nil];
    __block NSInteger previous = -1;
    clockSource = dispatch_source_create(DISPATCH_SOURCE_TYPE_TIMER, 0, 0, dispatch_get_main_queue());
    dispatch_source_set_timer(clockSource, DISPATCH_TIME_NOW, 40 * NSEC_PER_MSEC, 10 * NSEC_PER_MSEC);
    dispatch_source_set_event_handler(clockSource, ^{
        NSString *step = [NSString stringWithContentsOfFile:path encoding:NSUTF8StringEncoding error:nil];
        if (!step.length || step.integerValue == previous) return;
        previous = step.integerValue;
        switch (previous) {
            case 0: {
                GCVirtualControllerConfiguration *configuration = [GCVirtualControllerConfiguration new];
                configuration.hidden = YES;
                configuration.elements = [NSSet setWithArray:@[
                    GCInputLeftThumbstick, GCInputDirectionPad, GCInputButtonA, GCInputButtonB, GCInputButtonX,
                    GCInputButtonY, GCInputLeftShoulder, GCInputRightShoulder]];
                controller = [[GCVirtualController alloc] initWithConfiguration:configuration];
                [controller connectWithReplyHandler:^(NSError *error) {
                    NSString *message = error ? error.localizedDescription : @"connected";
                    [message writeToFile:[folder stringByAppendingPathComponent:@"apple-controller"]
                        atomically:YES encoding:NSUTF8StringEncoding error:nil];
                }];
                break;
            }
            case 1: [controller setPosition:CGPointMake(.92, .0) forDirectionPadElement:GCInputLeftThumbstick]; break;
            case 2: [controller setPosition:CGPointZero forDirectionPadElement:GCInputLeftThumbstick]; break;
            case 3: [controller setValue:1 forButtonElement:GCInputButtonA]; break;
            case 4: [controller setValue:0 forButtonElement:GCInputButtonA]; break;
            case 5: [controller setValue:1 forButtonElement:GCInputButtonB]; break;
            case 6: [controller setValue:0 forButtonElement:GCInputButtonB]; break;
            case 7: [controller setValue:1 forButtonElement:GCInputButtonX]; break;
            case 8: [controller setValue:0 forButtonElement:GCInputButtonX]; break;
            case 9: [controller setValue:1 forButtonElement:GCInputButtonY]; break;
            case 10: [controller setValue:0 forButtonElement:GCInputButtonY]; break;
            case 11: [controller setValue:1 forButtonElement:GCInputLeftShoulder]; break;
            case 12: [controller setValue:0 forButtonElement:GCInputLeftShoulder]; break;
            case 13: [controller setValue:1 forButtonElement:GCInputRightShoulder]; break;
            case 14: [controller setValue:0 forButtonElement:GCInputRightShoulder]; break;
            case 15: [controller setPosition:CGPointMake(-1, 0) forDirectionPadElement:GCInputDirectionPad]; break;
            case 16: [controller setPosition:CGPointZero forDirectionPadElement:GCInputDirectionPad]; break;
            case 17: [controller setPosition:CGPointMake(1, 0) forDirectionPadElement:GCInputDirectionPad]; break;
            case 18: [controller setPosition:CGPointZero forDirectionPadElement:GCInputDirectionPad]; break;
            case 19: [controller setPosition:CGPointMake(0, 1) forDirectionPadElement:GCInputDirectionPad]; break;
            case 20: [controller setPosition:CGPointZero forDirectionPadElement:GCInputDirectionPad]; break;
            case 21: [controller setPosition:CGPointMake(0, -1) forDirectionPadElement:GCInputDirectionPad]; break;
            case 22: [controller setPosition:CGPointZero forDirectionPadElement:GCInputDirectionPad]; break;
            case 23: [controller setValue:1 forButtonElement:GCInputButtonA]; break;
            case 24: [controller setValue:0 forButtonElement:GCInputButtonA]; break;
            case 25: case 27: case 29:
                [controller setPosition:CGPointMake(.95, 0) forDirectionPadElement:GCInputLeftThumbstick];
                [controller setValue:1 forButtonElement:GCInputButtonA];
                break;
            case 26: case 28: case 30:
                [controller setPosition:CGPointZero forDirectionPadElement:GCInputLeftThumbstick];
                [controller setValue:0 forButtonElement:GCInputButtonA];
                break;
            case 31: [controller disconnect]; dispatch_source_cancel(clockSource); break;
        }
    });
    dispatch_resume(clockSource);
}
