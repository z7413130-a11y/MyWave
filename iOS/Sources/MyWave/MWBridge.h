#import <Foundation/Foundation.h>
NS_ASSUME_NONNULL_BEGIN
// Implement only against verified host methods and real account/queue state.
@protocol MWSpotifyDriver <NSObject>
- (nullable id)perform:(NSString *)operation arguments:(NSDictionary *)arguments error:(NSError * _Nullable * _Nullable)error;
- (nullable NSDictionary *)queueSnapshot:(NSError * _Nullable * _Nullable)error; // next, prev: [{uri, uid, provider}]
// BOOL indicates command accepted for dispatch, not confirmed by playback service.
- (BOOL)enqueue:(NSArray<NSString *> *)uris error:(NSError * _Nullable * _Nullable)error;
- (BOOL)removeEntries:(NSArray<NSDictionary *> *)entries error:(NSError * _Nullable * _Nullable)error;
@end
@interface MWBridge : NSObject
+ (instancetype)shared;
@property(nonatomic, readonly) NSString *identity;
- (void)installDriver:(nullable id<MWSpotifyDriver>)driver;
- (nullable id)perform:(NSString *)op arguments:(NSDictionary *)args error:(NSError * _Nullable * _Nullable)error;
@end
NSError *MWError(NSString *message);
NS_ASSUME_NONNULL_END
