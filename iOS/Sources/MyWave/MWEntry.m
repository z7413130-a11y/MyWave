#import <UIKit/UIKit.h>
#import <os/log.h>
#import <unistd.h>
#import <objc/runtime.h>
#include <limits.h>
#include <stdlib.h>
#import <dispatch/dispatch.h>
#import "MWScreen.h"
#import "MWBridge.h"
#import "MWNativePlayer.h"

static NSString *const MWVersion=@"0.1.9";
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
@property(nonatomic,weak) UIStackView *fallbackStack;
@property(nonatomic) BOOL debugPresented;
@property(nonatomic) BOOL installing;
@property(nonatomic,copy) NSString *lastState;
@property(nonatomic,weak) UIViewController *settingsHost;
@property(nonatomic,strong) UIBarButtonItem *settingsItem;
+ (instancetype)shared;
- (void)start;
- (void)presentWave:(BOOL)prefs;
@end
static BOOL MWViewHint(UIView *view, NSArray<NSString *> *words) {
    NSMutableArray *hints=[NSMutableArray arrayWithObject:view.accessibilityLabel?:@""];
    if ([view isKindOfClass:UILabel.class]) [hints addObject:((UILabel *)view).text?:@""];
    if ([view isKindOfClass:UIButton.class]) [hints addObject:((UIButton *)view).currentTitle?:@""];
    if (MWHint(hints,words)) return YES;
    for (UIView *child in view.subviews) if (!child.hidden && MWViewHint(child,words)) return YES;
    return NO;
}
static UIStackView *MWFindBottomStack(UIView *v, UIWindow *w) {
    if (v.hidden || v.alpha<0.05 || v==nil) return nil;
    if ([v isKindOfClass:UIStackView.class]) {
        UIStackView *st=(UIStackView *)v; CGRect r=[st convertRect:st.bounds toView:w];
        NSArray *items=st.arrangedSubviews;
        if (st.axis==UILayoutConstraintAxisHorizontal && items.count>=3 && items.count<=5 && r.size.width>w.bounds.size.width*0.75 && r.size.height>=30 && r.size.height<=100 && CGRectGetMaxY(r)>CGRectGetHeight(w.bounds)-105 && CGRectGetMaxY(r)<=CGRectGetHeight(w.bounds)+1 && MWViewHint(st,@[@"home",@"главная"]) && MWViewHint(st,@[@"search",@"поиск"]) && MWViewHint(st,@[@"library",@"медиат"])) return st;
    }
    for (UIView *child in v.subviews) { UIStackView *st=MWFindBottomStack(child,w); if (st) return st; }
    return nil;
}
static BOOL MWSettingsHook(void);
static void MWDescribeControllers(UIViewController *v, NSMutableArray *out, NSUInteger depth) {
    if (!v || depth>8 || out.count>=80) return;
    [out addObject:[NSString stringWithFormat:@"%lu:%@",(unsigned long)depth,NSStringFromClass(v.class)]];
    for (UIViewController *child in v.childViewControllers) MWDescribeControllers(child,out,depth+1);
    if (v.presentedViewController) MWDescribeControllers(v.presentedViewController,out,depth+1);
}
// Method signatures only; no tokens, credentials, account contents or request payloads.
static void MWDescribeDataInterfaces(void) {
    unsigned n=0; Class __unsafe_unretained *all=objc_copyClassList(&n); NSMutableArray *out=[NSMutableArray array];
    NSArray *classHints=@[@"library",@"collection",@"playlist",@"search",@"catalog",@"profile",@"currentuser",@"recommendation",@"rootlist"];
    NSArray *methodHints=@[@"search",@"fetch",@"request",@"load",@"playlist",@"track",@"profile",@"currentuser",@"recommend",@"library",@"collection",@"rootlist"];
    for (unsigned i=0;i<n && out.count<150;i++) {
        Class cls=all[i]; NSString *name=NSStringFromClass(cls); NSString *lower=name.lowercaseString;
        if (!MWHint(@[lower],classHints) || !MWHint(@[lower],@[@"spt",@"spotify",@"service",@"repository",@"provider",@"implementation"])) continue;
        unsigned count=0; Method *methods=class_copyMethodList(cls,&count); NSMutableArray *selected=[NSMutableArray array];
        for (unsigned j=0;j<count && selected.count<24;j++) {
            NSString *method=NSStringFromSelector(method_getName(methods[j])); NSString *l=method.lowercaseString;
            if (!MWHint(@[l],methodHints) || MWHint(@[l],@[@"token",@"password",@"credential",@"secret",@"auth",@"payment"])) continue;
            const char *enc=method_getTypeEncoding(methods[j]); [selected addObject:[NSString stringWithFormat:@"%@ %s",method,enc?:""]];
        }
        free(methods); if(selected.count)[out addObject:[NSString stringWithFormat:@"%@ : %@",name,[selected componentsJoinedByString:@" | "]]];
    }
    free(all); [out sortUsingSelector:@selector(compare:)]; MWReport(@"data-interfaces",[out componentsJoinedByString:@"\n"]);
}
static void MWDescribeHost(void) {
    NSMutableArray *controllers=[NSMutableArray array]; MWDescribeControllers(MWWindow().rootViewController,controllers,0);
    MWReport(@"controllers",[controllers componentsJoinedByString:@" | "]);
    MWReport(@"native-player",MWNativePlayerStatus());
    unsigned n=0; Class __unsafe_unretained *classes=objc_copyClassList(&n); NSMutableArray *names=[NSMutableArray array];
    for (unsigned i=0;i<n;i++) { NSString *name=NSStringFromClass(classes[i]); NSString *lower=name.lowercaseString;
        if (([lower hasPrefix:@"spt"]||[lower containsString:@"spotify"]||[lower containsString:@"profile"]||[lower containsString:@"rootsettings"]) && MWHint(@[lower],@[@"player",@"queue",@"account",@"session",@"tabbar",@"navigation",@"settings"])) [names addObject:name];
    }
    free(classes); [names sortUsingSelector:@selector(compare:)]; if (names.count>250) [names removeObjectsInRange:NSMakeRange(250,names.count-250)];
    MWReport(@"host-classes",[names componentsJoinedByString:@" | "]);
    MWDescribeDataInterfaces();
}
@implementation MWCoordinator
+ (instancetype)shared { static MWCoordinator *c; static dispatch_once_t once; dispatch_once(&once,^{c=[MWCoordinator new];});return c; }
- (void)start {
    MWInstallNativePlayerHooks();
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
    NSMutableArray *items=[controllers mutableCopy]; [items insertObject:nav atIndex:MIN((NSUInteger)2,items.count)]; [tabs setViewControllers:items animated:NO]; if (selected && tabs.selectedViewController!=selected) tabs.selectedViewController=selected; tabs.customizableViewControllers=custom; self.installing=NO;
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
// A custom Spotify bar is not a UITabBarController. Only insert into a clearly
// identified horizontal UIKit stack; otherwise use a separate bottom button.
- (void)removeFallback {
    if (self.fallbackStack) [self.fallbackStack removeArrangedSubview:self.fallback];
    [self.fallback removeFromSuperview]; self.fallback=nil; self.fallbackStack=nil; self.fallbackWindow=nil;
}
- (void)updateFallback:(UIWindow *)w enabled:(BOOL)enabled {
    if (!enabled || self.fallbackWindow!=w) [self removeFallback];
    if (!enabled || !w) return;
    UIStackView *stack=self.fallbackStack; if (!stack.window || stack.hidden || !self.fallback || ![stack.arrangedSubviews containsObject:self.fallback]) stack=MWFindBottomStack(w,w);
    if (self.fallback && self.fallback.superview && self.fallbackStack==stack) return;
    [self removeFallback];
    UIButton *b=[UIButton buttonWithType:UIButtonTypeSystem];
    if (@available(iOS 15.0,*)) {
        UIButtonConfiguration *cfg=[UIButtonConfiguration plainButtonConfiguration]; cfg.title=@"Моя волна"; cfg.image=[UIImage systemImageNamed:@"waveform"]; cfg.imagePlacement=NSDirectionalRectEdgeTop; cfg.imagePadding=3; cfg.baseForegroundColor=[UIColor colorWithWhite:0.72 alpha:1]; cfg.contentInsets=NSDirectionalEdgeInsetsMake(2,2,2,2);
        b.configuration=cfg; b.titleLabel.font=[UIFont systemFontOfSize:10];
    } else { [b setTitle:@"Моя волна" forState:UIControlStateNormal]; [b setImage:[UIImage systemImageNamed:@"waveform"] forState:UIControlStateNormal]; b.tintColor=[UIColor colorWithWhite:0.72 alpha:1]; b.titleLabel.font=[UIFont systemFontOfSize:10]; }
    b.accessibilityIdentifier=@"mywave.bottom"; b.accessibilityLabel=@"Моя волна"; [b addTarget:self action:@selector(openWave:) forControlEvents:UIControlEventTouchUpInside]; b.translatesAutoresizingMaskIntoConstraints=NO;
    if (stack) {
        [stack insertArrangedSubview:b atIndex:MIN((NSUInteger)2,stack.arrangedSubviews.count)]; self.fallbackStack=stack; MWReport(@"custom-tab",NSStringFromClass(stack.class));
    } else {
        // Do not cover Spotify's existing tab hit targets. Reserve a separate compact entry above the bar.
        b.backgroundColor=[UIColor colorWithWhite:0.12 alpha:0.97]; b.layer.cornerRadius=9; [w addSubview:b];
        [NSLayoutConstraint activateConstraints:@[[b.centerXAnchor constraintEqualToAnchor:w.centerXAnchor],[b.bottomAnchor constraintEqualToAnchor:w.safeAreaLayoutGuide.bottomAnchor constant:-60],[b.heightAnchor constraintEqualToConstant:44],[b.widthAnchor constraintEqualToConstant:82]]];
        MWReport(@"custom-tab",@"bottom fallback; host stack not identified");
    }
    self.fallback=b; self.fallbackWindow=w;
}
- (void)tick:(NSTimer *)timer {
    MWInstallNativePlayerHooks();
    UIWindow *w=MWWindow(); if (!w || UIApplication.sharedApplication.applicationState!=UIApplicationStateActive) return;
    UIViewController *visible=MWVisible(w.rootViewController); if (!visible || !visible.viewIfLoaded.window || [visible isKindOfClass:UIAlertController.class]) return;
    UITabBarController *tabs=MWTabs(w.rootViewController); BOOL installed=[self attachTab:tabs];
    BOOL settingsHook=MWSettingsHook(); if (!settingsHook) [self attachSettings:visible]; BOOL isWave=[visible isKindOfClass:MWScreen.class]; BOOL isSettings=[NSStringFromClass(visible.class).lowercaseString containsString:@"settings"]; [self updateFallback:w enabled:!installed && !isWave && !isSettings];
    NSString *state=[NSString stringWithFormat:@"root=%@ visible=%@ tab=%@ attached=%@ assets=%@ driver=%@ settingsHook=%@",NSStringFromClass(w.rootViewController.class),NSStringFromClass(visible.class),tabs?NSStringFromClass(tabs.class):@"none",installed?@"YES":@"NO",MWAssetFolder()?@"YES":@"NO",MWBridge.shared.identity.length?@"YES":@"NO",settingsHook?@"YES":@"NO"];
    state=[state stringByAppendingFormat:@" %@",MWNativePlayerStatus()];
    if (![state isEqual:self.lastState]) { self.lastState=state; MWReport(@"ui",state); }
    if (!self.debugPresented && !visible.presentedViewController && !visible.isBeingPresented && !visible.isBeingDismissed && !isWave) {
        self.debugPresented=YES; UIAlertController *a=[UIAlertController alertControllerWithTitle:@"MyWave 0.1.9 — загружен" message:[NSString stringWithFormat:@"Objective-C без Orion.\nВкладка: %@\nРесурсы: %@\nДрайвер Spotify: %@",installed?@"подключена":@"нижний резервный вход",MWAssetFolder()?@"найдены":@"не найдены",MWBridge.shared.identity.length?@"подключён":@"не подключён"] preferredStyle:UIAlertControllerStyleAlert];
        [a addAction:[UIAlertAction actionWithTitle:@"Открыть MyWave" style:UIAlertActionStyleDefault handler:^(UIAlertAction *action){ dispatch_after(dispatch_time(DISPATCH_TIME_NOW,NSEC_PER_SEC/2),dispatch_get_main_queue(),^{ [self presentWave:NO]; }); }]];
        [a addAction:[UIAlertAction actionWithTitle:@"Скопировать отчёт" style:UIAlertActionStyleDefault handler:^(UIAlertAction *action){ MWDescribeHost(); UIPasteboard.generalPasteboard.string=[NSString stringWithContentsOfFile:MWReportPath() encoding:NSUTF8StringEncoding error:nil]?:state; }]];
        [a addAction:[UIAlertAction actionWithTitle:@"Настройки MyWave" style:UIAlertActionStyleDefault handler:^(UIAlertAction *action){ dispatch_after(dispatch_time(DISPATCH_TIME_NOW,NSEC_PER_SEC/2),dispatch_get_main_queue(),^{ [self presentWave:YES]; }); }]];
        [a addAction:[UIAlertAction actionWithTitle:@"Закрыть" style:UIAlertActionStyleCancel handler:nil]]; [visible presentViewController:a animated:YES completion:^{ MWReport(@"alert",@"presented"); }];
    }
}
@end
// Runtime names/signatures observed in the supplied reference. Never replace a
// fixed existing row. Preserve all original calls, including other tweaks' rows.
static NSInteger (*MWOriginalCount)(id,SEL);
static id (*MWOriginalCell)(id,SEL,NSInteger);
static void (*MWOriginalSelect)(id,SEL,NSInteger);
static NSInteger MWCount(id self,SEL cmd) {
    NSInteger n=MWOriginalCount(self,cmd); return n>=0 && n<100?n+1:n;
}
static id MWCell(id self,SEL cmd,NSInteger row) {
    NSInteger n=MWOriginalCount(self,@selector(numberOfRows));
    if (n<0 || n>=100 || row!=n) return MWOriginalCell(self,cmd,row);
    Class cls=NSClassFromString(@"SPTSettingsTableViewCell");
    if (!cls || ![cls isSubclassOfClass:UITableViewCell.class]) cls=UITableViewCell.class;
    UITableViewCell *cell=[[cls alloc] initWithStyle:UITableViewCellStyleDefault reuseIdentifier:@"MyWaveSettingsRow017"];
    cell.textLabel.text=@"MyWave"; cell.textLabel.textColor=UIColor.whiteColor; cell.imageView.image=[UIImage systemImageNamed:@"waveform"]; cell.imageView.tintColor=[UIColor colorWithRed:30.0/255 green:215.0/255 blue:96.0/255 alpha:1]; cell.accessoryType=UITableViewCellAccessoryDisclosureIndicator; cell.accessibilityIdentifier=@"mywave.settings.row"; return cell;
}
static void MWSelect(id self,SEL cmd,NSInteger row) {
    NSInteger n=MWOriginalCount(self,@selector(numberOfRows));
    if (n<0 || n>=100 || row!=n) { MWOriginalSelect(self,cmd,row); return; }
    [MWCoordinator.shared presentWave:YES];
}
static BOOL MWType(Method method, unsigned index, char expected) {
    char *t=index==UINT_MAX?method_copyReturnType(method):method_copyArgumentType(method,index); BOOL ok=t && t[0]==expected; free(t); return ok;
}
static BOOL MWSettingsHook(void) {
    static BOOL installed=NO; if (installed) return YES;
    Class cls=NSClassFromString(@"ProfileSettingsSection"); if (!cls) return NO;
    SEL count=@selector(numberOfRows), cell=NSSelectorFromString(@"cellForRow:"), select=NSSelectorFromString(@"didSelectRow:");
    Method a=class_getInstanceMethod(cls,count), b=class_getInstanceMethod(cls,cell), c=class_getInstanceMethod(cls,select);
    if (!a || !b || !c || method_getNumberOfArguments(a)!=2 || method_getNumberOfArguments(b)!=3 || method_getNumberOfArguments(c)!=3 || !MWType(a,UINT_MAX,'q') || !MWType(b,UINT_MAX,'@') || !MWType(c,UINT_MAX,'v') || !MWType(b,2,'q') || !MWType(c,2,'q')) return NO;
    MWOriginalCount=(NSInteger (*)(id,SEL))method_getImplementation(a); MWOriginalCell=(id (*)(id,SEL,NSInteger))method_getImplementation(b); MWOriginalSelect=(void (*)(id,SEL,NSInteger))method_getImplementation(c);
    class_replaceMethod(cls,cell,(IMP)MWCell,method_getTypeEncoding(b)); class_replaceMethod(cls,select,(IMP)MWSelect,method_getTypeEncoding(c)); class_replaceMethod(cls,count,(IMP)MWCount,method_getTypeEncoding(a));
    installed=YES; MWReport(@"settings-hook",@"ProfileSettingsSection append row"); return YES;
}
__attribute__((constructor)) static void MyWaveStart(void) {
    @autoreleasepool {
        if (![NSBundle.mainBundle.bundleIdentifier isEqualToString:@"com.spotify.client"]) return;
        MWReport(@"constructor",[NSString stringWithFormat:@"MyWave %@ PID=%d Spotify=%@",MWVersion,(int)getpid(),[NSBundle.mainBundle objectForInfoDictionaryKey:@"CFBundleShortVersionString"]?:@"?"]);
        MWInstallNativePlayerHooks();
        dispatch_async(dispatch_get_main_queue(),^{ [MWCoordinator.shared start]; });
    }
}
