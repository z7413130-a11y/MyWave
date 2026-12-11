#import <Foundation/Foundation.h>
#import <dispatch/dispatch.h>
#import <mach-o/dyld.h>
#import <os/log.h>
#import <unistd.h>
#import <string.h>

// Independently injected diagnostic library. No Swift, Orion, hooks or player calls.
static BOOL MyWaveImagePresent(const char *suffix) {
    uint32_t count = _dyld_image_count();
    for (uint32_t i = 0; i < count; ++i) {
        const char *path = _dyld_get_image_name(i);
        if (!path) continue;
        size_t length = strlen(path), suffixLength = strlen(suffix);
        if (length >= suffixLength && strcmp(path + length - suffixLength, suffix) == 0) return YES;
    }
    return NO;
}

static void MyWaveProbeSnapshot(unsigned delay) {
    @autoreleasepool {
        NSBundle *bundle = NSBundle.mainBundle;
        NSString *directory = [NSHomeDirectory() stringByAppendingPathComponent:@"Library/Caches/MyWaveDiagnostics"];
        NSString *path = [directory stringByAppendingPathComponent:@"mywave-probe.txt"];
        NSString *report = [NSString stringWithFormat:
            @"MyWave 0.1.6 independent probe\nTime: %@\nPID: %d\nBundle: %@\nSpotify: %@ (%@)\nSample: %u seconds\nMyWaveProbe.dylib: YES\nMyWave.dylib loaded: %@\nOrion loaded: %@\n",
            [NSDate date], (int)getpid(), bundle.bundleIdentifier ?: @"?",
            [bundle objectForInfoDictionaryKey:@"CFBundleShortVersionString"] ?: @"?",
            [bundle objectForInfoDictionaryKey:@"CFBundleVersion"] ?: @"?", delay,
            MyWaveImagePresent("/MyWave.dylib") ? @"YES" : @"NO",
            MyWaveImagePresent("/Orion.framework/Orion") ? @"YES" : @"NO"];
        NSError *error = nil;
        BOOL created = [NSFileManager.defaultManager createDirectoryAtPath:directory withIntermediateDirectories:YES attributes:nil error:&error];
        BOOL written = created && [report writeToFile:path atomically:YES encoding:NSUTF8StringEncoding error:&error];
        os_log_error(OS_LOG_DEFAULT, "[MyWaveProbe] %{public}@ file=%{public}@", report, written ? @"OK" : (error.localizedDescription ?: @"FAILED"));
    }
}

__attribute__((constructor)) static void MyWaveIndependentProbe(void) {
    @autoreleasepool {
        if (![NSBundle.mainBundle.bundleIdentifier isEqualToString:@"com.spotify.client"]) return;
        os_log_error(OS_LOG_DEFAULT, "[MyWaveProbe] 0.1.6 constructor entered");
        // Synchronous marker, then delayed snapshots once the loader has finished.
        MyWaveProbeSnapshot(0);
        for (NSNumber *seconds in @[@2, @8, @15]) {
            unsigned delay = seconds.unsignedIntValue;
            dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (int64_t)delay * NSEC_PER_SEC), dispatch_get_global_queue(QOS_CLASS_UTILITY, 0), ^{
                MyWaveProbeSnapshot(delay);
            });
        }
    }
}
