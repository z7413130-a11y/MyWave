#import <Foundation/Foundation.h>
__attribute__((constructor)) static void MyWaveLoadProbe(void) {
    @autoreleasepool {
        NSLog(@"[MyWave] 0.1.4 dylib constructor; bundle=%@", NSBundle.mainBundle.bundleIdentifier);
    }
}
