#import <UIKit/UIKit.h>
#import <os/log.h>
#import <unistd.h>
#import <dispatch/dispatch.h>
#import "MWScreen.h"
#import "MWBridge.h"

static NSString *const MWVersion=@"0.1.6";
static NSString *MWReportPath(void) { return [NSHomeDirectory() stringByAppendingPathComponent:@"Library/Caches/MyWaveDiagnostics/mywave-main-load.txt"]; }
static void MWReport(NSString *stage, NSString *details) {
    NSString *path=MWReportPath(); NSFileManager *fm=NSFileManager.defaultManager; NSError *error=nil;
    BOOL directory=[fm createDirectoryAtPath:path.stringByDeletingLastPathComponent withIntermediateDirectories:YES attributes:nil error:&error];
    NSString *line=[NSString stringWithFormat:@"%@ [%@] %@\n",NSDate.date,stage,details?:@""];
    if (directory) {
        if ([stage isEqual:@"constructor"] || ![fm fileExistsAtPath:path]) [line writeToFile:path atomically:YES encoding:NSUTF8StringEncoding error:&error];
        else { NSFileHandle *handle=[NSFileHandle fileHandleForWritingAtPath:path]; if (handle) { @try { [handle seekToEndOfFile]; [handle writeData:[line dataUsingEncoding:NSUTF8StringEncoding]]; [handle closeFile]; } @catch (NSException *exception) { os_log_error(OS_LOG_DEFAULT,"[MyWave] report write failed"); } } }
    }
    os_log_error(OS_LOG_DEFAULT,"[MyWave] %{public}@ %{public}@",stage,details?:@"");
}
static UIWindow *MWWindow(void) {
    for (UIScene *scene in UIApplication.sharedApplication.connectedScenes) {
        if (![scene isKindOfClass:UIWindowScene.class] || scene.activationState!=UISceneActivationStateForegroundActive) continue;
        for (UIWindow *w in ((UIWindowScene *)scene).windows) if (w.isKeyWindow && !w.hidden && w.windowLevel==UIWindowLevelNormal && w.rootViewController) return w;
    }
    return nil;
}
static UIViewController *MWVisible(UIViewController *v) {
    if (v.presentedViewController && !v.presentedViewController.isBeingDismissed) return MWVisible(v.presentedViewController);
    if ([v isKindOfClass:UINavigationController.class]) { UIViewController *child=((UINavigationController *)v).visibleViewController; if (child && child!=v) return MWVisible(child); }
    if ([v isKindOfClass:UITabBarController.class]) { UIViewController *selected=((UITabBarController *)v).selectedViewController; if (selected) return MWVisible(selected); }
    for (UIViewController *child in v.childViewControllers.reverseObjectEnumerator) if (child.viewIfLoaded.window && !child.viewIfLoaded.hidden) return MWVisible(child);
    return v;
}
static UITabBarController *MWTabs(UIViewController *v) {
    if ([v isKindOfClass:UITabBarController.class]) { UITabBarController *tabs=(UITabBarController *)v; if (tabs.viewIfLoaded.window && !tabs.tabBar.hidden) return tabs; }
    for (UIViewController *child in v.childViewControllers) { UITabBarController *tabs=MWTabs(child); if (tabs) return tabs; } return nil;
}
static BOOL MWHint(NSArray<NSString *> *hints, NSArray<NSString *> *words) { for (NSString *hint in hints) for (NSString *word in words) if ([hint.lowercaseString containsString:word]) return YES; return NO; }
@interface MWTabNavigation : UINavigationController @end
@implementation MWTabNavigation @end
@interface MWCoordinator : NSObject
@property(nonatomic,strong) NSTimer *timer;
@property(nonatomic,strong) UIButton *fallback;
@property(nonatomic,weak) UIWindow *fallbackWindow;
@property(nonatomic) BOOL debugPresented;
@property(nonatomic) BOOL installing;
@property(nonatomic,copy) NSString *lastState;
@property(nonatomic,weak) UIViewController *settingsHost;
@property(nonatomic,strong) UIBarButtonItem *settingsItem;
+ (instancetype)shared;
- (void)start;
@end
@implementation MWCoordinator
+ (instancetype)shared { static MWCoordinator *c; static dispatch_once_t once; dispatch_once(&once,^{c=[MWCoordinator new];});return c; }
- (void)start {
    MWReport(@"startup",@"Objective-C / UIKit; no Orion or Swift in main target");
    [[NSNotificationCenter defaultCenter] addObserver:self selector:@selector(activated:) name:UIApplicationDidBecomeActiveNotification object:nil];
    [[NSNotificationCenter defaultCenter] addObserver:self selector:@selector(deactivated:) name:UIApplicationWillResignActiveNotification object:nil];
    [self activated:nil];
}
- (void)activated:(NSNotification *)note { if (self.timer) return; self.timer=[NSTimer timerWithTimeInterval:1.5 target:self selector:@selector(tick:) userInfo:nil repeats:YES]; [[NSRunLoop mainRunLoop] addTimer:self.timer forMode:NSRunLoopCommonModes]; [self tick:nil]; }
- (void)deactivated:(NSNotification *)note { [self.timer invalidate]; self.timer=nil; }
- (void)close:(id)sender { [MWVisible(MWWindow().rootViewController) dismissViewControllerAnimated:YES completion:nil]; }
- (void)openWave:(id)sender { [self presentWave:NO]; }
- (void)openSettings:(id)sender { [self presentWave:YES]; }
- (void)presentWave:(BOOL)prefs {
    UIWindow *w=MWWindow(); UIViewController *host=MWVisible(w.rootViewController); if (!host || [host isKindOfClass:MWScreen.class] || host.isBeingDismissed || [host isKindOfClass:UIAlertController.class]) return;
    MWScreen *wave=[MWScreen new]; wave.openPreferencesOnLoad=prefs;
    wave.navigationItem.leftBarButtonItem=[[UIBarButtonItem alloc] initWithBarButtonSystemItem:UIBarButtonSystemItemClose target:self action:@selector(close:)];
    UINavigationController *nav=[[UINavigationController alloc] initWithRootViewController:wave]; nav.overrideUserInterfaceStyle=UIUserInterfaceStyleDark; nav.modalPresentationStyle=UIModalPresentationFullScreen;
    [host presentViewController:nav animated:YES completion:^{ MWReport(@"screen",@"MyWave opened independently"); }];
}
- (BOOL)attachTab:(UITabBarController *)tabs {
    if (!tabs || self.installing) return NO;
    NSArray<UIViewController *> *controllers=tabs.viewControllers;
    for (UIViewController *v in controllers) if ([v isKindOfClass:MWTabNavigation.class] || [v.tabBarItem.accessibilityIdentifier isEqual:@"mywave.tab"]) return YES;
    if (controllers.count<2 || controllers.count>4) return NO;
    NSMutableArray *hints=[NSMutableArray array];
    for (UIViewController *v in controllers) { UIViewController *first=[v isKindOfClass:UINavigationController.class]?((UINavigationController *)v).viewControllers.firstObject:v; [hints addObject:[NSString stringWithFormat:@"%@ %@ %@ %@",v.tabBarItem.title?:@"",v.tabBarItem.accessibilityIdentifier?:@"",first.title?:@"",NSStringFromClass(first.class)?:@""]]; }
    if (!MWHint(hints,@[@"home",@"главная",@"главное",@"inicio",@"accueil",@"startseite",@"hem",@"ホーム",@"首页"]) || !MWHint(hints,@[@"search",@"поиск",@"buscar",@"rechercher",@"suche",@"sök",@"検索",@"搜索"])) return NO;
    self.installing=YES; UIViewController *selected=tabs.selectedViewController; NSArray *custom=tabs.customizableViewControllers;
    MWTabNavigation *nav=[[MWTabNavigation alloc] initWithRootViewController:[MWScreen new]]; nav.overrideUserInterfaceStyle=UIUserInterfaceStyleDark; nav.navigationBar.tintColor=[UIColor colorWithRed:30.0/255 green:215.0/255 blue:96.0/255 alpha:1];
    nav.tabBarItem=[[UITabBarItem alloc] initWithTitle:@"Моя волна" image:[UIImage systemImageNamed:@"waveform"] selectedImage:[UIImage systemImageNamed:@"waveform"]]; nav.tabBarItem.accessibilityIdentifier=@"mywave.tab";
    [tabs setViewControllers:[controllers arrayByAddingObject:nav] animated:NO]; if (selected && tabs.selectedViewController!=selected) tabs.selectedViewController=selected; tabs.customizableViewControllers=custom; self.installing=NO;
    MWReport(@"tab",NSStringFromClass(tabs.class)); return YES;
}
- (void)attachSettings:(UIViewController *)visible {
    // Only append a UIKit button on a recognizable settings screen. Never hook private row methods.
    NSString *name=NSStringFromClass(visible.class).lowercaseString; BOOL candidate=([name containsString:@"settings"] && ![name hasPrefix:@"mw"] && visible.navigationController!=nil);
    if (self.settingsHost && self.settingsHost!=visible) { UINavigationItem *old=self.settingsHost.navigationItem; NSMutableArray *items=[old.rightBarButtonItems mutableCopy]; [items removeObjectIdenticalTo:self.settingsItem]; old.rightBarButtonItems=items; self.settingsHost=nil; self.settingsItem=nil; }
    if (!candidate || self.settingsHost==visible) return;
    UIBarButtonItem *item=[[UIBarButtonItem alloc] initWithTitle:@"MyWave" style:UIBarButtonItemStylePlain target:self action:@selector(openSettings:)]; item.accessibilityIdentifier=@"mywave.settings";
    NSArray *previous=visible.navigationItem.rightBarButtonItems?:@[]; visible.navigationItem.rightBarButtonItems=[previous arrayByAddingObject:item]; self.settingsHost=visible; self.settingsItem=item; MWReport(@"settings",NSStringFromClass(visible.class));
}
- (void)updateFallback:(UIWindow *)w enabled:(BOOL)enabled {
    if (!enabled || self.fallbackWindow!=w) { [self.fallback removeFromSuperview]; self.fallback=nil; self.fallbackWindow=nil; }
    if (!enabled || !w || self.fallback) return;
    UIButton *b=[UIButton buttonWithType:UIButtonTypeSystem]; [b setTitle:@"  MyWave  " forState:UIControlStateNormal]; [b setTitleColor:UIColor.blackColor forState:UIControlStateNormal]; b.backgroundColor=[UIColor colorWithRed:30.0/255 green:215.0/255 blue:96.0/255 alpha:1]; b.layer.cornerRadius=15; b.titleLabel.font=[UIFont systemFontOfSize:13 weight:UIFontWeightSemibold]; b.accessibilityIdentifier=@"mywave.fallback"; [b addTarget:self action:@selector(openWave:) forControlEvents:UIControlEventTouchUpInside]; b.translatesAutoresizingMaskIntoConstraints=NO; [w addSubview:b];
    [NSLayoutConstraint activateConstraints:@[[b.topAnchor constraintEqualToAnchor:w.safeAreaLayoutGuide.topAnchor constant:8],[b.trailingAnchor constraintEqualToAnchor:w.safeAreaLayoutGuide.trailingAnchor constant:-12],[b.heightAnchor constraintEqualToConstant:30],[b.widthAnchor constraintGreaterThanOrEqualToConstant:80]]]; self.fallback=b; self.fallbackWindow=w;
}
- (void)tick:(NSTimer *)timer {
    UIWindow *w=MWWindow(); if (!w || UIApplication.sharedApplication.applicationState!=UIApplicationStateActive) return;
    UIViewController *visible=MWVisible(w.rootViewController); if (!visible || !visible.viewIfLoaded.window || [visible isKindOfClass:UIAlertController.class]) return;
    UITabBarController *tabs=MWTabs(w.rootViewController); BOOL installed=[self attachTab:tabs];
    [self attachSettings:visible]; BOOL isWave=[visible isKindOfClass:MWScreen.class]; [self updateFallback:w enabled:!installed && !isWave];
    NSString *state=[NSString stringWithFormat:@"root=%@ visible=%@ tab=%@ attached=%@ assets=%@ driver=%@",NSStringFromClass(w.rootViewController.class),NSStringFromClass(visible.class),tabs?NSStringFromClass(tabs.class):@"none",installed?@"YES":@"NO",MWAssetFolder()?@"YES":@"NO",MWBridge.shared.identity.length?@"YES":@"NO"];
    if (![state isEqual:self.lastState]) { self.lastState=state; MWReport(@"ui",state); }
    if (!self.debugPresented && !visible.presentedViewController && !visible.isBeingPresented && !visible.isBeingDismissed && !isWave) {
        self.debugPresented=YES; UIAlertController *a=[UIAlertController alertControllerWithTitle:@"MyWave 0.1.6 — загружен" message:[NSString stringWithFormat:@"Objective-C без Orion.\nВкладка: %@\nРесурсы: %@\nДрайвер Spotify: %@",installed?@"подключена":@"не найдена (резервная кнопка)",MWAssetFolder()?@"найдены":@"не найдены",MWBridge.shared.identity.length?@"подключён":@"не подключён"] preferredStyle:UIAlertControllerStyleAlert];
        [a addAction:[UIAlertAction actionWithTitle:@"Открыть MyWave" style:UIAlertActionStyleDefault handler:^(UIAlertAction *action){ dispatch_after(dispatch_time(DISPATCH_TIME_NOW,NSEC_PER_SEC/2),dispatch_get_main_queue(),^{ [self presentWave:NO]; }); }]];
        [a addAction:[UIAlertAction actionWithTitle:@"Скопировать отчёт" style:UIAlertActionStyleDefault handler:^(UIAlertAction *action){ UIPasteboard.generalPasteboard.string=[NSString stringWithContentsOfFile:MWReportPath() encoding:NSUTF8StringEncoding error:nil]?:state; }]];
        [a addAction:[UIAlertAction actionWithTitle:@"Закрыть" style:UIAlertActionStyleCancel handler:nil]]; [visible presentViewController:a animated:YES completion:^{ MWReport(@"alert",@"presented"); }];
    }
}
@end
__attribute__((constructor)) static void MyWaveStart(void) {
    @autoreleasepool {
        if (![NSBundle.mainBundle.bundleIdentifier isEqualToString:@"com.spotify.client"]) return;
        MWReport(@"constructor",[NSString stringWithFormat:@"MyWave %@ PID=%d Spotify=%@",MWVersion,(int)getpid(),[NSBundle.mainBundle objectForInfoDictionaryKey:@"CFBundleShortVersionString"]?:@"?"]);
        dispatch_async(dispatch_get_main_queue(),^{ [MWCoordinator.shared start]; });
    }
}
