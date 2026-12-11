#import "MWScreen.h"
#import "MWBridge.h"
#import <WebKit/WebKit.h>
#import <dlfcn.h>
#import <os/log.h>
#import <dispatch/dispatch.h>

NSURL *MWAssetFolder(void) {
    NSMutableArray<NSString *> *candidates=[NSMutableArray array];
    NSString *embedded=[NSBundle.mainBundle pathForResource:@"MyWave" ofType:@"bundle"];
    if (embedded) [candidates addObject:embedded];
    Dl_info info={0};
    if (dladdr((const void *)&MWAssetFolder,&info) && info.dli_fname) {
        NSString *image=[NSString stringWithUTF8String:info.dli_fname];
        NSString *library=[[[image stringByResolvingSymlinksInPath] stringByDeletingLastPathComponent] stringByDeletingLastPathComponent];
        library=[library stringByDeletingLastPathComponent];
        if ([library.lastPathComponent isEqualToString:@"Library"]) [candidates addObject:[library stringByAppendingPathComponent:@"Application Support/MyWave.bundle"]];
    }
    [candidates addObjectsFromArray:@[@"/var/jb/Library/Application Support/MyWave.bundle",@"/Library/Application Support/MyWave.bundle"]];
    for (NSString *p in candidates) {
        NSString *folder=[p stringByAppendingPathComponent:@"MyWave"];
        if ([NSFileManager.defaultManager fileExistsAtPath:[folder stringByAppendingPathComponent:@"index.html"]]) return [NSURL fileURLWithPath:folder isDirectory:YES];
    }
    return nil;
}
@interface MWAssets : NSObject <WKURLSchemeHandler>
@property(nonatomic,strong) NSURL *folder;
@end
@implementation MWAssets
- (void)webView:(WKWebView *)webView startURLSchemeTask:(id<WKURLSchemeTask>)task {
    NSURL *url=task.request.URL; NSString *file=url.lastPathComponent;
    NSArray *allowed=@[@"index.html",@"mywave.css",@"ios.css",@"react.production.min.js",@"react-dom.production.min.js",@"artwork-cache.js",@"ios-transport.js",@"ios-adapter.js",@"mobile-gestures.js",@"mywave-core.js",@"mywave-ios.js",@"ios-settings.js"];
    if (![url.scheme isEqual:@"mywave-local"] || ![url.host isEqual:@"app"] || ![url.path isEqual:[@"/" stringByAppendingString:file?:@""]] || ![allowed containsObject:file?:@""]) { [task didFailWithError:MWError(@"Invalid asset URL")]; return; }
    NSData *data=[NSData dataWithContentsOfURL:[self.folder URLByAppendingPathComponent:file]];
    if (!data) { [task didFailWithError:MWError(@"Asset not found")]; return; }
    NSString *type=[file hasSuffix:@".html"]?@"text/html":([file hasSuffix:@".css"]?@"text/css":@"application/javascript");
    NSURLResponse *response=[[NSURLResponse alloc] initWithURL:url MIMEType:type expectedContentLength:data.length textEncodingName:@"utf-8"];
    [task didReceiveResponse:response]; [task didReceiveData:data]; [task didFinish];
}
- (void)webView:(WKWebView *)webView stopURLSchemeTask:(id<WKURLSchemeTask>)task {}
@end
@interface MWNoRedirect : NSObject <NSURLSessionTaskDelegate>
@end
@implementation MWNoRedirect
- (void)URLSession:(NSURLSession *)session task:(NSURLSessionTask *)task willPerformHTTPRedirection:(NSHTTPURLResponse *)response newRequest:(NSURLRequest *)request completionHandler:(void (^)(NSURLRequest *))completionHandler { completionHandler(nil); }
@end
@interface MWScreen () <WKScriptMessageHandler, WKNavigationDelegate>
@property(nonatomic,strong) WKWebView *web;
@property(nonatomic,strong) NSURLSession *session;
@property(nonatomic,copy) NSString *generation;
@end
@interface MWWeakHandler : NSObject <WKScriptMessageHandler>
@property(nonatomic,weak) MWScreen *owner;
@end
@implementation MWWeakHandler
- (void)userContentController:(WKUserContentController *)controller didReceiveScriptMessage:(WKScriptMessage *)message { [self.owner userContentController:controller didReceiveScriptMessage:message]; }
@end
@implementation MWScreen
- (void)viewDidLoad {
    [super viewDidLoad]; self.title=@"Моя волна"; self.overrideUserInterfaceStyle=UIUserInterfaceStyleDark; self.view.backgroundColor=[UIColor colorWithWhite:0.07 alpha:1];
    // Preferences are opened from the host settings row (and debug entry if unavailable).
    NSURLSessionConfiguration *cfg=NSURLSessionConfiguration.ephemeralSessionConfiguration; cfg.timeoutIntervalForRequest=12; cfg.timeoutIntervalForResource=20; cfg.HTTPShouldSetCookies=NO;
    self.session=[NSURLSession sessionWithConfiguration:cfg delegate:[MWNoRedirect new] delegateQueue:nil];
    [self loadPage];
}
- (void)dealloc { [_web.configuration.userContentController removeScriptMessageHandlerForName:@"mywave"]; [_session invalidateAndCancel]; }
- (void)loadPage {
    self.generation=NSUUID.UUID.UUIDString; [self.web.configuration.userContentController removeScriptMessageHandlerForName:@"mywave"]; [self.web removeFromSuperview]; self.web=nil;
    NSURL *folder=MWAssetFolder();
    if (!folder) { UILabel *label=[UILabel new]; label.text=@"Ресурсы MyWave не найдены. Проверьте DEB-пакет."; label.textColor=UIColor.whiteColor; label.numberOfLines=0; label.textAlignment=NSTextAlignmentCenter; label.frame=CGRectInset(self.view.bounds,24,24); label.autoresizingMask=UIViewAutoresizingFlexibleWidth|UIViewAutoresizingFlexibleHeight; [self.view addSubview:label]; return; }
    WKWebViewConfiguration *config=[WKWebViewConfiguration new]; config.websiteDataStore=WKWebsiteDataStore.defaultDataStore;
    MWAssets *assets=[MWAssets new]; assets.folder=folder; [config setURLSchemeHandler:assets forURLScheme:@"mywave-local"];
    MWWeakHandler *handler=[MWWeakHandler new]; handler.owner=self; [config.userContentController addScriptMessageHandler:handler name:@"mywave"];
    NSString *script=[NSString stringWithFormat:@"window.__mwIOSIdentity='%@';",MWBridge.shared.identity];
    [config.userContentController addUserScript:[[WKUserScript alloc] initWithSource:script injectionTime:WKUserScriptInjectionTimeAtDocumentStart forMainFrameOnly:YES]];
    WKWebView *web=[[WKWebView alloc] initWithFrame:CGRectZero configuration:config]; self.web=web; web.navigationDelegate=self; web.opaque=NO; web.backgroundColor=self.view.backgroundColor; web.scrollView.backgroundColor=self.view.backgroundColor; web.translatesAutoresizingMaskIntoConstraints=NO; [self.view addSubview:web];
    UILayoutGuide *safe=self.view.safeAreaLayoutGuide; [NSLayoutConstraint activateConstraints:@[[web.leadingAnchor constraintEqualToAnchor:safe.leadingAnchor],[web.trailingAnchor constraintEqualToAnchor:safe.trailingAnchor],[web.topAnchor constraintEqualToAnchor:safe.topAnchor],[web.bottomAnchor constraintEqualToAnchor:safe.bottomAnchor]]];
    [web loadRequest:[NSURLRequest requestWithURL:[NSURL URLWithString:@"mywave-local://app/index.html"]]];
}
- (void)settings { [self.web evaluateJavaScript:@"window.__mwIOSSettings && window.__mwIOSSettings()" completionHandler:nil]; }
- (void)notice:(NSString *)message { if (self.presentedViewController || !self.viewIfLoaded.window) return; UIAlertController *a=[UIAlertController alertControllerWithTitle:@"MyWave" message:message preferredStyle:UIAlertControllerStyleAlert]; [a addAction:[UIAlertAction actionWithTitle:@"OK" style:UIAlertActionStyleDefault handler:nil]]; [self presentViewController:a animated:YES completion:nil]; }
- (void)webView:(WKWebView *)webView didFinishNavigation:(WKNavigation *)navigation { if (self.openPreferencesOnLoad) { self.openPreferencesOnLoad=NO; [self settings]; } }
- (void)webView:(WKWebView *)webView didFailProvisionalNavigation:(WKNavigation *)navigation withError:(NSError *)error { os_log_error(OS_LOG_DEFAULT,"[MyWave] web load failed: %{public}@",error.localizedDescription); }
- (void)webView:(WKWebView *)webView decidePolicyForNavigationAction:(WKNavigationAction *)action decisionHandler:(void (^)(WKNavigationActionPolicy))handler { NSURL *u=action.request.URL; handler([u.scheme isEqual:@"mywave-local"] && [u.host isEqual:@"app"] && [u.path isEqual:@"/index.html"]?WKNavigationActionPolicyAllow:WKNavigationActionPolicyCancel); }
- (void)reply:(NSString *)requestID generation:(NSString *)generation value:(id)value error:(NSString *)error status:(NSInteger)status {
    NSDictionary *response=error?@{@"ok":@NO,@"error":error,@"status":@(status)}:@{@"ok":@YES,@"value":value?:NSNull.null};
    if (![NSJSONSerialization isValidJSONObject:response]) response=@{@"ok":@NO,@"error":@"Invalid bridge response",@"status":@0};
    NSData *data=[NSJSONSerialization dataWithJSONObject:response options:0 error:NULL]; NSString *raw=[[NSString alloc] initWithData:data encoding:NSUTF8StringEncoding]; if (!raw) return;
    NSData *payload=[NSJSONSerialization dataWithJSONObject:@[requestID,raw] options:0 error:NULL]; NSString *json=[[NSString alloc] initWithData:payload encoding:NSUTF8StringEncoding]; if (!json) return;
    dispatch_async(dispatch_get_main_queue(),^{ if ([self.generation isEqual:generation]) [self.web evaluateJavaScript:[NSString stringWithFormat:@"window.__mwReply.apply(null,%@)",json] completionHandler:nil]; });
}
- (void)http:(NSDictionary *)args requestID:(NSString *)requestID generation:(NSString *)gen {
    NSString *raw=args[@"url"], *body=args[@"body"]; NSURLComponents *u=[raw isKindOfClass:NSString.class]?[NSURLComponents componentsWithString:raw]:nil;
    if (![u.scheme isEqual:@"https"] || !u.host.length || u.user || u.password || u.query || u.fragment || ![u.path hasSuffix:@"/chat/completions"] || [u.host.lowercaseString isEqual:@"api.spotify.com"] || ![args[@"method"] isEqual:@"POST"] || ![body isKindOfClass:NSString.class] || [body lengthOfBytesUsingEncoding:NSUTF8StringEncoding]>=200000 || !u.URL) { [self reply:requestID generation:gen value:nil error:@"Only explicit HTTPS AI chat-completions requests are supported" status:0]; return; }
    NSMutableURLRequest *r=[NSMutableURLRequest requestWithURL:u.URL]; r.HTTPMethod=@"POST"; r.HTTPBody=[body dataUsingEncoding:NSUTF8StringEncoding]; [r setValue:@"application/json" forHTTPHeaderField:@"Content-Type"];
    NSDictionary *headers=args[@"headers"]; if ([headers isKindOfClass:NSDictionary.class]) for (id k in headers) { id v=headers[k]; if (![k isKindOfClass:NSString.class] || ![[k lowercaseString] isEqual:@"authorization"]) continue; if (![v isKindOfClass:NSString.class] || [v rangeOfCharacterFromSet:NSCharacterSet.newlineCharacterSet].location!=NSNotFound) { [self reply:requestID generation:gen value:nil error:@"Invalid header" status:0]; return; } [r setValue:v forHTTPHeaderField:@"Authorization"]; }
    __weak MWScreen *weakSelf=self;
    [[self.session dataTaskWithRequest:r completionHandler:^(NSData *data, NSURLResponse *response,NSError *error) { MWScreen *s=weakSelf; if (!s) return; if (error || ![response isKindOfClass:NSHTTPURLResponse.class] || !data || data.length>8000000) { [s reply:requestID generation:gen value:nil error:@"Native bridge or network error" status:0]; return; } NSInteger status=((NSHTTPURLResponse *)response).statusCode; [s reply:requestID generation:gen value:@{@"status":@(status),@"body":[[NSString alloc] initWithData:data encoding:NSUTF8StringEncoding]?:@""} error:nil status:0]; }] resume];
}
- (void)userContentController:(WKUserContentController *)controller didReceiveScriptMessage:(WKScriptMessage *)message {
    if (!message.frameInfo.isMainFrame || message.webView!=self.web || ![message.body isKindOfClass:NSDictionary.class]) return;
    NSDictionary *b=message.body; NSString *kind=b[@"kind"]; if ([kind isEqual:@"notify"]) { NSString *m=b[@"message"]; if ([m isKindOfClass:NSString.class]) [self notice:[m substringToIndex:MIN(m.length,300)]]; return; } if ([kind isEqual:@"reload"]) { [self loadPage]; return; }
    NSString *requestID=b[@"id"],*op=b[@"op"],*raw=b[@"raw"];
    if (![kind isEqual:@"rpc"] || ![requestID isKindOfClass:NSString.class] || [requestID rangeOfString:@"^[0-9]{1,15}$" options:NSRegularExpressionSearch].location==NSNotFound || ![op isKindOfClass:NSString.class] || ![raw isKindOfClass:NSString.class] || [raw lengthOfBytesUsingEncoding:NSUTF8StringEncoding]>=300000) return;
    id args=[NSJSONSerialization JSONObjectWithData:[raw dataUsingEncoding:NSUTF8StringEncoding] options:0 error:NULL]; if (![args isKindOfClass:NSDictionary.class]) return;
    if ([op isEqual:@"identity"]) { [self reply:requestID generation:self.generation value:MWBridge.shared.identity error:nil status:0]; return; }
    if ([op isEqual:@"http"]) { [self http:args requestID:requestID generation:self.generation]; return; }
    NSError *error=nil; id result=[MWBridge.shared perform:op arguments:args error:&error]; [self reply:requestID generation:self.generation value:result error:result?nil:(error.localizedDescription?:@"Native driver unavailable") status:0];
}
@end
