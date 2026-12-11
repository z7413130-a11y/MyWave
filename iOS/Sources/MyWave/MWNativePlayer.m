#import "MWNativePlayer.h"
#import "MWBridge.h"
#import <objc/runtime.h>
#import <dispatch/dispatch.h>
#import <os/log.h>
#import <math.h>
#include <string.h>
#include <stdlib.h>

// Independently implemented adapter. Runtime ABI checks guard the version-dependent
// selectors. No account impersonation, token extraction, or restriction changes.
static const char *MWUnqualified(const char *s) { while (s && *s && strchr("rnNoORV", *s)) ++s; return s ?: ""; }
static NSMethodSignature *MWSignature(id obj, NSString *name, NSUInteger count) {
    SEL sel=NSSelectorFromString(name);
    if (!obj || ![obj respondsToSelector:sel]) return nil;
    NSMethodSignature *s=[obj methodSignatureForSelector:sel];
    return s.numberOfArguments==count+2 ? s : nil;
}
static id MWRead(id obj, NSString *name) {
    @try {
        NSMethodSignature *s=MWSignature(obj,name,0); if (!s) return nil;
        const char *t=MWUnqualified(s.methodReturnType);
        NSInvocation *i=[NSInvocation invocationWithMethodSignature:s]; i.target=obj; i.selector=NSSelectorFromString(name);
        if (*t=='@') { [i invoke]; __unsafe_unretained id r=nil; [i getReturnValue:&r]; return r; }
        if (*t=='B' || *t=='c') { [i invoke]; unsigned char r=0; [i getReturnValue:&r]; return @(r!=0); }
        if (*t=='d') { [i invoke]; double r=0; [i getReturnValue:&r]; return isfinite(r)?@(r):nil; }
        if (*t=='f') { [i invoke]; float r=0; [i getReturnValue:&r]; return isfinite(r)?@(r):nil; }
    } @catch (__unused NSException *e) {}
    return nil;
}
// A command result records dispatch only; Spotify's asynchronous state confirms the effect.
static id MWCall(id target, NSString *selector, NSArray *args, NSError **error) {
    @try {
        NSMethodSignature *sig=MWSignature(target,selector,args.count);
        if (!sig) { if(error)*error=MWError(@"Native selector unavailable"); return nil; }
        const char *ret=MWUnqualified(sig.methodReturnType);
        if (*ret!='v' && *ret!='@' && *ret!='B' && *ret!='c') { if(error)*error=MWError(@"Unsupported return ABI"); return nil; }
        NSInvocation *inv=[NSInvocation invocationWithMethodSignature:sig]; inv.target=target; inv.selector=NSSelectorFromString(selector);
        for (NSUInteger j=0;j<args.count;j++) {
            if (*MWUnqualified([sig getArgumentTypeAtIndex:j+2])!='@') { if(error)*error=MWError(@"Unsupported argument ABI"); return nil; }
            id arg=args[j]==NSNull.null?nil:args[j]; [inv setArgument:&arg atIndex:j+2];
        }
        [inv invoke];
        if (*ret=='@') { __unsafe_unretained id result=nil; [inv getReturnValue:&result]; return result?:NSNull.null; }
        if (*ret=='B'||*ret=='c') { unsigned char r=0; [inv getReturnValue:&r]; return r?NSNull.null:nil; }
        return NSNull.null;
    } @catch (__unused NSException *e) { if(error)*error=MWError(@"Spotify rejected native command"); return nil; }
}
static NSString *MWString(id x) { if ([x isKindOfClass:NSString.class]) return x; if ([x isKindOfClass:NSURL.class]) return [x absoluteString]; return nil; }
static NSString *MWTrackURI(id track) {
    NSString *u=MWString(MWRead(track,@"URI"));
    return u.length==36 && [u rangeOfString:@"^spotify:track:[A-Za-z0-9]{22}$" options:NSRegularExpressionSearch].location!=NSNotFound ? u:nil;
}
static NSString *MWArtwork(id track) {
    NSString *s=MWString(MWRead(track,@"imageURL"));
    if ([s hasPrefix:@"spotify:image:"]) {
        NSString *hex=[s substringFromIndex:14];
        if (hex.length==40 && [hex rangeOfString:@"^[0-9a-fA-F]{40}$" options:NSRegularExpressionSearch].location!=NSNotFound) return [@"https://i.scdn.co/image/" stringByAppendingString:hex];
    }
    NSURL *url=s?[NSURL URLWithString:s]:nil;
    if ([url.scheme isEqual:@"https"] && [@[@"i.scdn.co",@"mosaic.scdn.co",@"image-cdn-ak.spotifycdn.com",@"image-cdn-fa.spotifycdn.com"] containsObject:url.host.lowercaseString]) return s;
    return nil;
}
static id MWFailNative(NSError **error, NSString *msg) { if (error) *error=MWError(msg); return nil; }
static NSDictionary *MWEntry(id track) {
    NSString *uri=MWTrackURI(track), *uid=MWString(MWRead(track,@"UID")); if (!uri.length || !uid.length) return nil;
    NSString *provider=MWString(MWRead(track,@"provider"));
    if (!provider.length) { id metadata=MWRead(track,@"metadata"); if ([metadata isKindOfClass:NSDictionary.class]) provider=MWString(metadata[@"provider"]); }
    // Unknown origin must never be treated as a user-added queue slot.
    return @{@"uri":uri,@"uid":uid,@"provider":provider?:@"unknown"};
}
static NSArray *MWEntriesFromHost(id tracks) {
    if (![tracks isKindOfClass:NSArray.class]) return nil;
    NSMutableArray *out=[NSMutableArray array];
    for (id track in tracks) { NSDictionary *e=MWEntry(track); if (e) [out addObject:e]; }
    return out;
}
@interface MWNativePlayer : NSObject <MWSpotifyDriver>
@property(nonatomic,weak) id player;
@property(nonatomic) BOOL preferred;
@end
static MWNativePlayer *MWDriver;
static BOOL MWAttach(id player, BOOL preferred) {
    if (!player || !MWSignature(player,@"state",0)) return NO;
    if (MWDriver.player==player) { if (preferred) MWDriver.preferred=YES; return YES; }
    if (MWDriver.player && (!preferred || MWDriver.preferred)) return NO;
    // Only attach to a host-supplied Spotify player, not a mock object or constructed service.
    if (!MWDriver) MWDriver=[MWNativePlayer new];
    MWDriver.player=player; MWDriver.preferred=preferred;
    [MWBridge.shared installDriver:MWDriver];
    os_log_error(OS_LOG_DEFAULT,"[MyWave] real player captured %{public}@",NSStringFromClass([player class]));
    return YES;
}
static void MWCapture(id player, BOOL preferred) {
    if (!player) return;
    if (NSThread.isMainThread) MWAttach(player,preferred);
    else dispatch_async(dispatch_get_main_queue(),^{ MWAttach(player,preferred); });
}
static id (*MWOldObservable)(id,SEL);
static id MWObservable(id self,SEL sel) { id p=MWOldObservable(self,sel); MWCapture(p,YES); return p; }
static void (*MWOldObserver)(id,SEL,id);
static void MWObserver(id self,SEL sel,id observer) { MWOldObserver(self,sel,observer); MWCapture(self,NO); }
static BOOL MWHookMethod(Class cls, SEL sel, IMP replacement, IMP *old, NSUInteger args, char ret) {
    if (!cls) return NO; Method m=class_getInstanceMethod(cls,sel); if (!m || method_getNumberOfArguments(m)!=args+2) return NO;
    char *t=method_copyReturnType(m); BOOL ok=*MWUnqualified(t)==ret; free(t);
    if (args==1) { char *a=method_copyArgumentType(m,2); ok=ok && *MWUnqualified(a)=='@'; free(a); }
    if (!ok) return NO;
    *old=method_getImplementation(m); if (*old==replacement) return NO;
    class_replaceMethod(cls,sel,replacement,method_getTypeEncoding(m)); return YES;
}
void MWInstallNativePlayerHooks(void) {
    static BOOL serviceHook=NO,observerHook=NO;
    if (!serviceHook) {
        Class cls=NSClassFromString(@"Player_CommonImpl.SPTPlayerServiceImplementation");
        if (!cls) cls=NSClassFromString(@"SPTPlayerServiceImplementation");
        serviceHook=MWHookMethod(cls,NSSelectorFromString(@"provideStateObservable"),(IMP)MWObservable,(IMP *)&MWOldObservable,0,'@');
    }
    if (!observerHook) observerHook=MWHookMethod(NSClassFromString(@"SPTEsperantoPlayer"),NSSelectorFromString(@"addPlayerObserver:"),(IMP)MWObserver,(IMP *)&MWOldObserver,1,'v');
}
NSString *MWNativePlayerStatus(void) {
    id player=MWDriver.player; id state=MWRead(player,@"state");
    return [NSString stringWithFormat:@"player=%@ state=%@ queue=%@ add=%@ remove=%@ profile=unimplemented catalog=unimplemented",player?NSStringFromClass([player class]):@"not captured",state?NSStringFromClass([state class]):@"unavailable",[MWDriver queueSnapshot:NULL]?@"readable":@"unavailable",(MWSignature(player,@"addToQueue:",1)&&MWSignature(NSClassFromString(@"SPTPlayerTrack"),@"trackWithURI:",1))?@"available":@"unavailable",(MWSignature(player,@"fetchQueue:on:",2)&&MWSignature(player,@"setQueue:",1))?@"available":@"unavailable"];
}
@implementation MWNativePlayer
- (NSDictionary *)queueSnapshot:(NSError **)error {
    id s=MWRead(self.player,@"state"); NSArray *next=MWEntriesFromHost(MWRead(s,@"future")), *prev=MWEntriesFromHost(MWRead(s,@"reverse"));
    if (!next || !prev) return MWFailNative(error,@"Нативная очередь Spotify недоступна");
    return @{@"next":next,@"prev":[prev.reverseObjectEnumerator allObjects]};
}
- (id)perform:(NSString *)op arguments:(NSDictionary *)args error:(NSError **)error {
    id player=self.player;
    if (!player) return MWFailNative(error,@"Spotify player released; awaiting host");
    id state=MWRead(player,@"state"), track=MWRead(state,@"track");
    if ([op isEqual:@"state"]) {
        NSNumber *playing=MWRead(state,@"isPlaying"), *duration=MWRead(state,@"duration"), *position=MWRead(state,@"position");
        if (!playing || !duration || !position) return MWFailNative(error,@"Incomplete real player state");
        NSMutableDictionary *data=[NSMutableDictionary dictionary]; NSString *uri=MWTrackURI(track);
        if (uri) {
            NSString *title=MWString(MWRead(track,@"trackTitle"))?:@"",*artist=MWString(MWRead(track,@"artistName"))?:@"",*cover=MWArtwork(track);
            NSMutableDictionary *item=[@{@"uri":uri,@"name":title,@"artists":artist.length?@[@{@"name":artist}]:@[]} mutableCopy];
            NSString *uid=MWString(MWRead(track,@"UID")); if (uid) item[@"uid"]=uid;
            if (cover) item[@"album"]=@{@"images":@[@{@"url":cover}]}; data[@"item"]=item;
        }
        NSString *playback=MWString(MWRead(state,@"playbackId")); if (playback) data[@"playback_id"]=playback;
        return @{@"data":data,@"playing":playing,@"duration":@(MAX(0,duration.doubleValue*1000.0)),@"position":@(MAX(0,position.doubleValue*1000.0))};
    }
    // Resolve only actual tracks already supplied by the host. No synthetic catalog records.
    if ([op isEqual:@"artwork"]) {
        NSMutableArray *known=[NSMutableArray array]; if(track)[known addObject:track];
        for (NSString *key in @[@"future",@"reverse"]) { id values=MWRead(state,key); if ([values isKindOfClass:NSArray.class]) [known addObjectsFromArray:values]; }
        for (id t in known) if ([MWTrackURI(t) isEqual:args[@"uri"]]) {
            NSString *url=MWArtwork(t); if (url) return @{@"album":@{@"images":@[@{@"url":url}]}};
        }
        return MWFailNative(error,@"No artwork for this host track");
    }
    if ([op isEqual:@"play"]) {
        // A host-supplied queued track is safe to pass to the explicit selection command.
        // For arbitrary URIs the native context constructor is still unverified.
        id future=MWRead(state,@"future");
        if ([future isKindOfClass:NSArray.class]) for (id t in future) if ([MWTrackURI(t) isEqual:args[@"uri"]]) {
            return MWCall(player,@"skipToNextTrackWithOptions:track:",@[NSNull.null,t],error);
        }
        return MWFailNative(error,@"Track is not in the native queue; direct play context unavailable");
    }
    // Native controls: only call methods with a verified object argument (default options).
    // Return values indicate dispatch, not playback success; the JS transport already polls state.
    NSString *selector=@{@"pause":@"pause:",@"resume":@"resume:",@"next":@"skipToNextTrackWithOptions:",@"back":@"skipToPreviousTrackWithOptions:"}[op];
    if (selector) {
        NSMethodSignature *s=MWSignature(player,selector,1);
        if (!s || *MWUnqualified([s getArgumentTypeAtIndex:2])!='@') return MWFailNative(error,@"Native control ABI unsupported");
        @try { NSInvocation *i=[NSInvocation invocationWithMethodSignature:s]; i.target=player; i.selector=NSSelectorFromString(selector); id option=nil; [i setArgument:&option atIndex:2]; [i invoke]; return NSNull.null; }
        @catch (__unused NSException *e) { return MWFailNative(error,@"Spotify rejected native control"); }
    }
    return MWFailNative(error,[NSString stringWithFormat:@"Native operation %@ is not implemented for this Spotify version",op]);
}
- (BOOL)enqueue:(NSArray<NSString *> *)uris error:(NSError **)error {
    id player=self.player; Class factory=NSClassFromString(@"SPTPlayerTrack");
    NSMethodSignature *sig=MWSignature(factory,@"trackWithURI:",1);
    if (!sig || *MWUnqualified(sig.methodReturnType)!='@' || *MWUnqualified([sig getArgumentTypeAtIndex:2])!='@' || !MWSignature(player,@"addToQueue:",1)) {
        MWFailNative(error,@"Spotify queue constructor unavailable"); return NO;
    }
    NSMutableArray *tracks=[NSMutableArray arrayWithCapacity:uris.count];
    // Build the entire batch before performing the first mutation. The host chooses policy.
    for (NSString *uri in uris) {
        id t=MWCall(factory,@"trackWithURI:",@[[NSURL URLWithString:uri]],error);
        if (![MWTrackURI(t) isEqual:uri]) { MWFailNative(error,@"Host track constructor returned an invalid track"); return NO; }
        [tracks addObject:t];
    }
    for (id t in tracks) if (!MWCall(player,@"addToQueue:",@[t],error)) return NO;
    return YES; // dispatch, not acknowledgement; the WebKit transport reconciles the actual queue.
}
- (BOOL)removeEntries:(NSArray<NSDictionary *> *)entries error:(NSError **)error {
    id player=self.player;
    NSMethodSignature *fetch=MWSignature(player,@"fetchQueue:on:",2);
    if (!fetch || strcmp(MWUnqualified([fetch getArgumentTypeAtIndex:2]),"@?")!=0 || *MWUnqualified([fetch getArgumentTypeAtIndex:3])!='@' || !MWSignature(player,@"setQueue:",1)) {
        MWFailNative(error,@"Native queue revision API unavailable"); return NO;
    }
    NSString *session=MWBridge.shared.identity;
    __weak MWNativePlayer *weakSelf=self;
    __block BOOL handled=NO;
    void (^completion)(id)=^(id q){
        // fetchQueue:on: is requested on main; never mutate if this contract is violated.
        if (!NSThread.isMainThread || handled) return;
        handled=YES;
        MWNativePlayer *self=weakSelf;
        if (!self || self.player!=player || ![session isEqual:MWBridge.shared.identity]) return;
        NSString *revision=MWString(MWRead(q,@"revision"));
        id original=MWRead(q,@"nextTracks");
        if (!revision.length || ![original isKindOfClass:NSArray.class] || !MWSignature(q,@"setNextTracks:",1)) return;
        NSMutableIndexSet *indexes=[NSMutableIndexSet indexSet];
        for (NSDictionary *entry in entries) {
            NSUInteger found=NSNotFound;
            for (NSUInteger j=0;j<[original count];j++) {
                NSDictionary *actual=MWEntry(original[j]);
                if ([actual[@"provider"] isEqual:@"queue"] && [actual[@"uid"] isEqual:entry[@"uid"]] && [actual[@"uri"] isEqual:entry[@"uri"]]) {
                    if (found!=NSNotFound) return; // duplicate UID is ambiguous
                    found=j;
                }
            }
            if (found==NSNotFound || [indexes containsIndex:found]) return;
            [indexes addIndex:found];
        }
        NSMutableArray *next=[original mutableCopy]; [next removeObjectsAtIndexes:indexes];
        // Write the same queue object and revision, never a reconstructed queue.
        if (!MWCall(q,@"setNextTracks:",@[next],NULL)) return;
        if (![revision isEqual:MWString(MWRead(q,@"revision"))]) return;
        if (!MWCall(player,@"setQueue:",@[q],NULL)) return;
        os_log_error(OS_LOG_DEFAULT,"[MyWave] exact queue removal dispatched");
    };
    return MWCall(player,@"fetchQueue:on:",@[[completion copy],dispatch_get_main_queue()],error)!=nil;
}
@end
