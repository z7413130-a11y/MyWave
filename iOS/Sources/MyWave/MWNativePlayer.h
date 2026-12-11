#import <Foundation/Foundation.h>
NS_ASSUME_NONNULL_BEGIN
// Attach only to real host objects, never instantiate Spotify internals ourselves.
void MWInstallNativePlayerHooks(void);
NSString *MWNativePlayerStatus(void);
NS_ASSUME_NONNULL_END
