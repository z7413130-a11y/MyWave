import UIKit
import Orion

// This integration intentionally uses only UIKit's verified tab controller API.
// A Spotify-specific/custom tab implementation needs its own confirmed adapter.
private final class MyWaveTabController: UINavigationController { }

private enum MyWaveTabNavigation {
    private static let installed = NSHashTable<UITabBarController>.weakObjects()
    private static let inspected = NSHashTable<UITabBarController>.weakObjects()
    private static var installing = false

    private static func belongsToWindowRoot(_ tabs: UITabBarController) -> Bool {
        guard let window = tabs.viewIfLoaded?.window, let root = window.rootViewController,
              !window.isHidden, window.windowLevel == .normal else { return false }
        var node: UIViewController? = tabs
        while let current = node {
            if current.presentingViewController != nil { return false }
            if current === root { return true }
            node = current.parent
        }
        return false
    }

    private static func hint(_ controller: UIViewController) -> String {
        let first = (controller as? UINavigationController)?.viewControllers.first ?? controller
        return [controller.tabBarItem.title ?? "", controller.tabBarItem.accessibilityIdentifier ?? "",
                first.title ?? "", NSStringFromClass(type(of: first))].joined(separator: " ")
    }

    static func installIfSupported(_ tabs: UITabBarController) {
        guard Thread.isMainThread, !installing, !installed.contains(tabs),
              Bundle.main.bundleIdentifier?.hasPrefix("com.spotify.client") == true,
              belongsToWindowRoot(tabs), !tabs.tabBar.isHidden,
              let controllers = tabs.viewControllers else { return }
        let hasMyWave = controllers.contains { $0 is MyWaveTabController }
        if hasMyWave { installed.add(tabs); return }
        let hints = controllers.map(hint)
        guard MyWaveTabPolicy.canAppend(count: controllers.count, containsMyWave: hasMyWave,
                                      isRootRoute: true, hasHomeAndSearch: MyWaveTabPolicy.hasHomeAndSearch(hints)) else {
            if !inspected.contains(tabs) {
                inspected.add(tabs)
                NSLog("[MyWave] UIKit tabs skipped: %@; count=%d; home/search=%@", NSStringFromClass(type(of: tabs)), controllers.count, MyWaveTabPolicy.hasHomeAndSearch(hints) ? "yes" : "no")
            }
            return
        }
        installing = true
        defer { installing = false }
        let selected = tabs.selectedViewController
        let customizable = tabs.customizableViewControllers
        let screen = MyWaveViewController()
        let nav = MyWaveTabController(rootViewController: screen)
        nav.navigationBar.prefersLargeTitles = false
        nav.navigationBar.tintColor = UIColor(red: 30/255, green: 215/255, blue: 96/255, alpha: 1)
        nav.overrideUserInterfaceStyle = .dark
        let item = UITabBarItem(title: "Моя волна", image: UIImage(systemName: "waveform"), selectedImage: UIImage(systemName: "waveform"))
        item.accessibilityIdentifier = "mywave.tab"
        nav.tabBarItem = item
        tabs.setViewControllers(controllers + [nav], animated: false)
        if let selected = selected, tabs.selectedViewController !== selected { tabs.selectedViewController = selected }
        // Preserve the host's customization policy; don't make MyWave reorderable.
        tabs.customizableViewControllers = customizable
        installed.add(tabs)
        NSLog("[MyWave] Native tab attached to %@", NSStringFromClass(type(of: tabs)))
    }
}

class MyWaveUIKitTabBarHook: ClassHook<UITabBarController> {
    static let targetName = "UITabBarController"

    func viewDidAppear(_ animated: Bool) {
        orig.viewDidAppear(animated)
        MyWaveTabNavigation.installIfSupported(target)
    }

    func viewDidLayoutSubviews() {
        orig.viewDidLayoutSubviews()
        MyWaveTabNavigation.installIfSupported(target)
    }
}
