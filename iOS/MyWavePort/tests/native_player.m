#import <Foundation/Foundation.h>
#import "MWBridge.h"
#import "MWNativePlayer.h"
#import <dispatch/dispatch.h>
#include <stdlib.h>
#define CHECK(x) do { if (!(x)) { NSLog(@"FAIL: %s",#x); exit(1); } } while(0)
@interface MWTestTrack : NSObject
@property(copy) NSURL *URI;
@property(copy) NSString *provider;
@property(copy) NSString *UID;
@property(copy) NSString *trackTitle;
@property(copy) NSString *artistName;
@property(copy) NSURL *imageURL;
@end
@implementation MWTestTrack @end
@interface SPTPlayerTrack : MWTestTrack
+ (instancetype)trackWithURI:(NSURL *)uri;
@end
@implementation SPTPlayerTrack
+ (instancetype)trackWithURI:(NSURL *)uri { SPTPlayerTrack *t=[self new];t.URI=uri;t.UID=NSUUID.UUID.UUIDString;t.provider=@"queue";return t; }
@end
@interface MWTestQueue : NSObject
@property(copy) NSArray *nextTracks;
@property(copy) NSString *revision;
@end
@implementation MWTestQueue @end
@interface MWTestState : NSObject
@property(strong) MWTestTrack *track;
@property(copy) NSArray *future;
@property(copy) NSArray *reverse;
@property BOOL isPlaying;
@property double duration;
@property double position;
@end
@implementation MWTestState @end
@interface SPTEsperantoPlayer : NSObject
@property(strong) MWTestState *state;
@property NSUInteger originalCalls;
- (void)addPlayerObserver:(id)o;
- (void)pause:(id)options;
- (void)addToQueue:(id)t;
- (void)fetchQueue:(void (^)(id))callback on:(dispatch_queue_t)queue;
- (void)setQueue:(MWTestQueue *)q;
- (void)skipToNextTrackWithOptions:(id)options track:(MWTestTrack *)t;
@end
@implementation SPTEsperantoPlayer
- (void)addPlayerObserver:(id)o { self.originalCalls++; }
- (void)pause:(id)options { self.state.isPlaying=NO; }
- (void)addToQueue:(id)t { self.state.future=[self.state.future arrayByAddingObject:t]; }
- (void)fetchQueue:(void (^)(id))callback on:(dispatch_queue_t)queue { MWTestQueue *q=[MWTestQueue new];q.nextTracks=self.state.future;q.revision=@"revision1";callback(q); }
- (void)setQueue:(MWTestQueue *)q { self.state.future=q.nextTracks; }
- (void)skipToNextTrackWithOptions:(id)options track:(MWTestTrack *)t { self.state.track=t;self.state.isPlaying=YES; }
@end
int main(void) { @autoreleasepool {
    MWInstallNativePlayerHooks();
    SPTEsperantoPlayer *p=[SPTEsperantoPlayer new]; p.state=[MWTestState new];
    p.state.isPlaying=YES; p.state.duration=240; p.state.position=12;
    MWTestTrack *t=[MWTestTrack new]; t.URI=[NSURL URLWithString:@"spotify:track:AAAAAAAAAAAAAAAAAAAAAA"]; t.UID=@"real-queue-uid"; t.trackTitle=@"Test song"; t.artistName=@"Artist";
    p.state.track=t; p.state.future=@[t];p.state.reverse=@[];
    [p addPlayerObserver:[NSObject new]];
    CHECK(p.originalCalls==1); CHECK(MWBridge.shared.identity.length>0);
    NSDictionary *state=[MWBridge.shared perform:@"state" arguments:@{} error:NULL];
    CHECK([state[@"playing"] boolValue]); CHECK([state[@"duration"] integerValue]==240000); CHECK([state[@"position"] integerValue]==12000); CHECK([state[@"queueVisible"] boolValue]); CHECK([state[@"next"][0][@"provider"] isEqual:@"unknown"]);
    CHECK([MWBridge.shared perform:@"pause" arguments:@{} error:NULL]); CHECK(!p.state.isPlaying);
    CHECK(![MWBridge.shared perform:@"profile" arguments:@{} error:NULL]);
    CHECK(![MWBridge.shared perform:@"remove" arguments:(@{@"items":@[@{@"uri":t.URI.absoluteString,@"uid":t.UID}]}) error:NULL]);
    NSString *b=@"spotify:track:BBBBBBBBBBBBBBBBBBBBBB";
    CHECK([MWBridge.shared perform:@"add" arguments:(@{@"items":@[@{@"uri":b}]}) error:NULL]);
    NSDictionary *updated=[MWBridge.shared perform:@"state" arguments:@{} error:NULL];
    CHECK([updated[@"next"] count]==2); NSDictionary *newEntry=updated[@"next"][1];
    CHECK([newEntry[@"provider"] isEqual:@"queue"]);
    CHECK([MWBridge.shared perform:@"play" arguments:@{@"uri":b} error:NULL]);
    CHECK([p.state.track.URI.absoluteString isEqual:b]);
    CHECK([MWBridge.shared perform:@"remove" arguments:(@{@"items":@[newEntry]}) error:NULL]);
    CHECK(p.state.future.count==1); CHECK(p.state.future.firstObject==t);
    NSLog(@"PASS: runtime driver against mock Spotify classes; real iPhone remains untested");
} return 0; }
