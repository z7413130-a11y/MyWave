#import "MWBridge.h"
#import <dispatch/dispatch.h>
NSError *MWError(NSString *message) { return [NSError errorWithDomain:@"com.mywave.ios" code:1 userInfo:@{NSLocalizedDescriptionKey:message}]; }
static id MWFail(NSError **error, NSString *message) { if (error) *error=MWError(message); return nil; }
static BOOL MWTrack(id value) {
    return [value isKindOfClass:NSString.class] && [value rangeOfString:@"^spotify:track:[A-Za-z0-9]{22}$" options:NSRegularExpressionSearch].location != NSNotFound && [value length]==36;
}
static BOOL MWEntries(id entries) {
    if (![entries isKindOfClass:NSArray.class]) return NO;
    for (id e in entries) {
        if (![e isKindOfClass:NSDictionary.class] || !MWTrack(e[@"uri"]) || ![e[@"uid"] isKindOfClass:NSString.class] || ![e[@"uid"] length] || ![e[@"provider"] isKindOfClass:NSString.class]) return NO;
    }
    return YES;
}
@interface MWBridge ()
@property(nonatomic,strong) id<MWSpotifyDriver> driver;
@property(nonatomic,copy) NSString *sessionID;
@end
@implementation MWBridge
+ (instancetype)shared { static MWBridge *b; static dispatch_once_t once; dispatch_once(&once, ^{ b=[MWBridge new]; }); return b; }
- (void)installDriver:(id<MWSpotifyDriver>)driver { NSAssert(NSThread.isMainThread,@"Main thread only"); self.driver=driver; self.sessionID=NSUUID.UUID.UUIDString; }
- (NSString *)identity { return self.driver ? self.sessionID : @""; }
- (id)perform:(NSString *)op arguments:(NSDictionary *)args error:(NSError **)error {
    if (!NSThread.isMainThread) return MWFail(error,@"Main thread only");
    id<MWSpotifyDriver> d=self.driver;
    if (!d) return MWFail(error,@"Native Spotify driver not connected; no commands executed");
    if ([op isEqualToString:@"state"]) {
        id state=[d perform:op arguments:args error:error];
        if (![state isKindOfClass:NSDictionary.class]) return MWFail(error,@"Invalid native player state");
        NSMutableDictionary *s=[state mutableCopy]; NSDictionary *q=[d queueSnapshot:NULL];
        BOOL valid=[q isKindOfClass:NSDictionary.class] && MWEntries(q[@"next"]) && MWEntries(q[@"prev"]);
        s[@"queueVisible"]=@(valid); s[@"next"]=valid?q[@"next"]:@[]; s[@"prev"]=valid?q[@"prev"]:@[]; return s;
    }
    if ([op isEqualToString:@"add"] || [op isEqualToString:@"remove"]) {
        NSArray *items=args[@"items"];
        if (![items isKindOfClass:NSArray.class] || items.count>100) return MWFail(error,@"Invalid queue items");
        NSDictionary *q=[d queueSnapshot:error];
        if (![q isKindOfClass:NSDictionary.class] || !MWEntries(q[@"next"]) || !MWEntries(q[@"prev"])) return MWFail(error,@"Queue unavailable");
        NSMutableArray *validated=[NSMutableArray array]; BOOL add=[op isEqualToString:@"add"];
        for (id item in items) {
            if (![item isKindOfClass:NSDictionary.class] || !MWTrack(item[@"uri"])) return MWFail(error,@"Invalid track URI");
            if (add) { [validated addObject:item[@"uri"]]; continue; }
            id uid=item[@"uid"]; if (![uid isKindOfClass:NSString.class] || ![uid length]) return MWFail(error,@"Missing queue UID");
            NSDictionary *found=nil;
            for (NSDictionary *entry in q[@"next"]) if ([entry[@"uri"] isEqual:item[@"uri"]] && [entry[@"uid"] isEqual:uid] && [entry[@"provider"] isEqual:@"queue"]) { found=entry; break; }
            if (!found) return MWFail(error,@"Queue entry changed or unavailable; no removal performed");
            if (![validated containsObject:found]) [validated addObject:found];
        }
        if (!validated.count) return NSNull.null;
        BOOL ok=add?[d enqueue:validated error:error]:[d removeEntries:validated error:error];
        if (!ok) return MWFail(error,@"Host did not acknowledge queue operation"); return NSNull.null;
    }
    if ([op isEqualToString:@"play"] && !MWTrack(args[@"uri"])) return MWFail(error,@"Invalid track URI");
    if (![@[@"play",@"profile",@"seed",@"get",@"artwork",@"library",@"rootlist",@"liked",@"like",@"pause",@"resume",@"next",@"back"] containsObject:op]) return MWFail(error,@"Unsupported native operation");
    return [d perform:op arguments:args error:error];
}
@end
