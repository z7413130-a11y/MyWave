#import "MWBridge.h"
#include <stdlib.h>
#define CHECK(x) do { if (!(x)) { NSLog(@"FAIL: %s",#x); exit(1); } } while(0)
@interface FakeHost : NSObject <MWSpotifyDriver>
@property(nonatomic,strong) NSMutableArray *queue;
@property(nonatomic) BOOL available;
@property(nonatomic,strong) NSMutableArray *calls;
@end
@implementation FakeHost
- (id)perform:(NSString *)operation arguments:(NSDictionary *)arguments error:(NSError **)error { [self.calls addObject:operation]; return [operation isEqual:@"profile"]?@{@"id":@"test-account"}:@{@"playing":@YES}; }
- (NSDictionary *)queueSnapshot:(NSError **)error { return self.available?@{@"next":self.queue.copy,@"prev":@[]}:nil; }
- (BOOL)enqueue:(NSArray *)uris error:(NSError **)error { for (NSString *uri in uris) [self.queue addObject:@{@"uri":uri,@"uid":[NSString stringWithFormat:@"native-%lu",(unsigned long)self.queue.count],@"provider":@"queue"}]; return YES; }
- (BOOL)removeEntries:(NSArray *)entries error:(NSError **)error { [self.queue removeObjectsInArray:entries];return YES; }
@end
int main(void) { @autoreleasepool {
    NSString *a=@"spotify:track:AAAAAAAAAAAAAAAAAAAAAA", *b=@"spotify:track:BBBBBBBBBBBBBBBBBBBBBB", *c=@"spotify:track:CCCCCCCCCCCCCCCCCCCCCC";
    MWBridge *bridge=MWBridge.shared; CHECK(bridge.identity.length==0); CHECK(![bridge perform:@"add" arguments:@{} error:NULL]);
    FakeHost *d=[FakeHost new]; d.available=YES;d.calls=[NSMutableArray array]; d.queue=[@[@{@"uri":a,@"uid":@"user-1",@"provider":@"queue"},@{@"uri":b,@"uid":@"context-1",@"provider":@"context"}] mutableCopy];
    [bridge installDriver:d]; NSString *session=bridge.identity; CHECK(session.length>0); CHECK([[bridge perform:@"profile" arguments:@{} error:NULL][@"id"] isEqual:@"test-account"]);
    CHECK([bridge perform:@"add" arguments:(@{@"items":@[@{@"uri":c}]}) error:NULL]); NSDictionary *state=[bridge perform:@"state" arguments:@{} error:NULL]; CHECK([state[@"queueVisible"] boolValue]); CHECK([state[@"next"] count]==3); CHECK([state[@"next"][2][@"uid"] isEqual:@"native-2"]);
    CHECK(![bridge perform:@"remove" arguments:(@{@"items":@[@{@"uri":b,@"uid":@"context-1"}]}) error:NULL]);
    CHECK(![bridge perform:@"remove" arguments:(@{@"items":@[@{@"uri":c,@"uid":@"native-2"},@{@"uri":a,@"uid":@"wrong"}]}) error:NULL]); CHECK(d.queue.count==3);
    CHECK([bridge perform:@"remove" arguments:(@{@"items":@[@{@"uri":c,@"uid":@"native-2"}]}) error:NULL]); CHECK(d.queue.count==2); CHECK(![bridge perform:@"add" arguments:(@{@"items":@[@{@"uri":@"bad"}]}) error:NULL]);
    CHECK([bridge perform:@"play" arguments:(@{@"uri":a}) error:NULL]); CHECK([bridge perform:@"pause" arguments:@{} error:NULL]); CHECK([bridge perform:@"next" arguments:@{} error:NULL]); CHECK([[d.calls subarrayWithRange:NSMakeRange(d.calls.count-3,3)] isEqual:(@[@"play",@"pause",@"next"])]);
    d.available=NO; CHECK(![[bridge perform:@"state" arguments:@{} error:NULL][@"queueVisible"] boolValue]); CHECK(![bridge perform:@"add" arguments:(@{@"items":@[@{@"uri":c}]}) error:NULL]); [bridge installDriver:d]; CHECK(![bridge.identity isEqual:session]); [bridge installDriver:nil]; CHECK(!bridge.identity.length); NSLog(@"PASS: Objective-C bridge mock driver only");
} return 0; }
