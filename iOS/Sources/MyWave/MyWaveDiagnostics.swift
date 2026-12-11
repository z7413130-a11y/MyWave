import UIKit
import libroot
import ObjectiveC.runtime

// Debug-only, read-only host inspection. No account data, tokens, or network.
enum MyWaveDiagnostics {
    private static var hookErrors = [String]()
    private static var shown = false
    private static var scheduled = false
    private static var observer: NSObjectProtocol?
    private static let build = "0.1.4 Debug"

    static func hookError(_ message: String) {
        NSLog("[MyWave] Orion: %@", message)
        DispatchQueue.main.async { if hookErrors.count < 20 { hookErrors.append(message) } }
    }

    static func start() {
        NSLog("[MyWave] Orion initialized (%@)", build)
        DispatchQueue.main.async {
            guard observer == nil else { return }
            observer = NotificationCenter.default.addObserver(forName: UIApplication.didBecomeActiveNotification, object: nil, queue: .main) { _ in
                schedule()
            }
            schedule()
        }
    }

    private static func schedule() {
        guard !shown, !scheduled else { return }
        scheduled = true
        DispatchQueue.main.asyncAfter(deadline: .now() + 2) { inspect(attempt: 0) }
    }

    private static func root() -> UIViewController? {
        UIApplication.shared.connectedScenes.compactMap { $0 as? UIWindowScene }
            .filter { $0.activationState == .foregroundActive }.flatMap { $0.windows }
            .first { $0.isKeyWindow && !$0.isHidden && $0.windowLevel == .normal }?.rootViewController
    }

    private static func walk(_ root: UIViewController) -> [UIViewController] {
        var result = [UIViewController](), seen = Set<ObjectIdentifier>()
        func visit(_ node: UIViewController) {
            guard result.count < 120, seen.insert(ObjectIdentifier(node)).inserted else { return }
            result.append(node)
            node.children.forEach(visit)
            if let presented = node.presentedViewController { visit(presented) }
        }
        visit(root)
        return result
    }

    private static func top(_ root: UIViewController) -> UIViewController {
        if let presented = root.presentedViewController { return top(presented) }
        if let nav = root as? UINavigationController, let visible = nav.visibleViewController { return top(visible) }
        if let tabs = root as? UITabBarController, let selected = tabs.selectedViewController { return top(selected) }
        return root
    }

    private static func report(_ nodes: [UIViewController]) -> String {
        let bundle = Bundle.main
        let version = bundle.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? "?"
        let number = bundle.object(forInfoDictionaryKey: "CFBundleVersion") as? String ?? "?"
        let classNames = ["ProfileSettingsSection", "RootSettingsViewController", "SPTSettingsTableViewCell", "SPTDisclosureAccessoryView"]
        let classState = classNames.map { "\($0): \(NSClassFromString($0) == nil ? "NO" : "YES")" }
        let section = NSClassFromString("ProfileSettingsSection")
        let selectors = ["numberOfRows", "cellForRow:", "didSelectRow:"]
        let methodState = selectors.map { name -> String in
            let exists = section.map { class_getInstanceMethod($0, NSSelectorFromString(name)) != nil } ?? false
            return "\(name): \(exists ? "YES" : "NO")"
        }
        let tabs = nodes.compactMap { $0 as? UITabBarController }
        let tabState = tabs.map { tab in
            "\(NSStringFromClass(type(of: tab))) count=\(tab.viewControllers?.count ?? 0), MyWave=\(tab.viewControllers?.contains { $0.tabBarItem.accessibilityIdentifier == "mywave.tab" } == true)"
        }
        let installed = jbRootPath("/Library/Application Support/MyWave.bundle/MyWave/index.html")
        let injected = bundle.url(forResource: "MyWave", withExtension: "bundle")?.appendingPathComponent("MyWave/index.html").path
        let installedOK = FileManager.default.fileExists(atPath: installed)
        let injectedOK = injected.map { FileManager.default.fileExists(atPath: $0) } ?? false
        let classes = Array(Set(nodes.map { NSStringFromClass(type(of: $0)) })).sorted()
        var lines: [String] = [
            "MyWave \(build): Orion OK",
            "Spotify \(version) (\(number))",
            "Bundle: \(bundle.bundleIdentifier ?? "?")",
            "iOS: \(UIDevice.current.systemVersion)",
            "Resources: installed=\(installedOK) injected=\(injectedOK)",
            "Resource path: \(installed)",
            "UIKit tab controllers: \(tabs.count)",
            "Settings hook group active: \(MyWaveSettingsGroup.isActive)",
            "Native player driver: \(!MyWaveNativeSpotify.shared.identity.isEmpty)"
        ]
        lines.append(contentsOf: tabState)
        lines.append(contentsOf: classState)
        lines.append(contentsOf: methodState)
        lines.append("Controllers:")
        lines.append(contentsOf: classes)
        lines.append("Orion errors: \(hookErrors.count)")
        lines.append(contentsOf: hookErrors)
        return lines.joined(separator: "\n")
    }

    private static func inspect(attempt: Int) {
        guard !shown else { scheduled = false; return }
        guard let root = root(), root.viewIfLoaded?.window != nil else {
            if attempt < 20 { DispatchQueue.main.asyncAfter(deadline: .now() + 1) { inspect(attempt: attempt + 1) } }
            else { scheduled = false; NSLog("[MyWave] No active host window") }
            return
        }
        MyWaveSettingsGate.tryActivate()
        let nodes = walk(root)
        // Retry the existing safe UIKit route once the real root is visible.
        for tab in nodes.compactMap({ $0 as? UITabBarController }) { MyWaveTabNavigation.installIfSupported(tab) }
        let details = report(walk(root))
        NSLog("[MyWave] %@", details)
        let presenter = top(root)
        guard presenter.viewIfLoaded?.window != nil, !(presenter is UIAlertController), presenter.presentedViewController == nil,
              !presenter.isBeingDismissed, !presenter.isBeingPresented else {
            if attempt < 20 { DispatchQueue.main.asyncAfter(deadline: .now() + 1) { inspect(attempt: attempt + 1) } }
            else { scheduled = false }
            return
        }
        shown = true; scheduled = false
        let alert = UIAlertController(title: "MyWave 0.1.4 — загружен", message: "Твик запущен. Скопируй отчёт для диагностики или открой настройки MyWave напрямую.", preferredStyle: .alert)
        alert.addAction(UIAlertAction(title: "Скопировать отчёт", style: .default) { _ in UIPasteboard.general.string = details })
        alert.addAction(UIAlertAction(title: "Открыть MyWave", style: .default) { _ in
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.6) {
                guard let root = rootForOpen() else { return }
                let host = top(root)
                guard host.presentedViewController == nil, host.viewIfLoaded?.window != nil else { return }
                let settings = MyWaveSettingsController()
                settings.navigationItem.leftBarButtonItem = UIBarButtonItem(barButtonSystemItem: .close, target: settings, action: #selector(MyWaveSettingsController.closeDebugPage))
                let nav = UINavigationController(rootViewController: settings)
                nav.overrideUserInterfaceStyle = .dark
                host.present(nav, animated: true)
            }
        })
        alert.addAction(UIAlertAction(title: "Закрыть", style: .cancel))
        presenter.present(alert, animated: true)
    }

    private static func rootForOpen() -> UIViewController? { root() }
}
