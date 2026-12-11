// Adapted from EeveeSpotifyReborn's EeveeSettings.x.swift (GPL-3.0).
// Append after the original section instead of replacing its row count/index.
import Orion
import UIKit
import ObjectiveC.runtime

struct MyWaveSettingsGroup: HookGroup {}

enum MyWaveSettingsGate {
    static func tryActivate() {
        guard !MyWaveSettingsGroup.isActive, let cls = NSClassFromString("ProfileSettingsSection") else { return }
        let selectors = ["numberOfRows", "cellForRow:", "didSelectRow:"]
        guard selectors.allSatisfy({ class_getInstanceMethod(cls, NSSelectorFromString($0)) != nil }) else { return }
        MyWaveSettingsGroup().activate()
    }
}


private enum MyWaveSettingsNavigation {
    static func findRoot(_ controller: UIViewController) -> UIViewController? {
        if NSStringFromClass(type(of: controller)).components(separatedBy: ".").last == "RootSettingsViewController", controller.viewIfLoaded?.window != nil { return controller }
        if let presented = controller.presentedViewController, let found = findRoot(presented) { return found }
        for child in controller.children.reversed() { if let found = findRoot(child) { return found } }
        return nil
    }
    static func open() {
        guard Thread.isMainThread else { return }
        let windows = UIApplication.shared.connectedScenes.compactMap { $0 as? UIWindowScene }.filter { $0.activationState == .foregroundActive }.flatMap { $0.windows }
        guard let root = windows.first(where: { $0.isKeyWindow })?.rootViewController,
              let settings = findRoot(root), let nav = settings.navigationController else { return }
        guard !(nav.topViewController is MyWaveSettingsController) else { return }
        nav.pushViewController(MyWaveSettingsController(), animated: true)
    }
}
class MyWaveProfileSettingsSectionHook: ClassHook<NSObject> {
    typealias Group = MyWaveSettingsGroup
    static let targetName = "ProfileSettingsSection"
    func numberOfRows() -> Int { orig.numberOfRows() + 1 }
    func cellForRow(_ row: Int) -> UITableViewCell {
        guard row == orig.numberOfRows() else { return orig.cellForRow(row) }
        let cell: UITableViewCell
        if NSClassFromString("SPTSettingsTableViewCell") != nil {
            let native = Dynamic.SPTSettingsTableViewCell.alloc(interface: MyWaveSpotifyCell.self).initWithStyle(3, reuseIdentifier: "MyWaveSettingsRow")
            cell = Dynamic.convert(native, to: UITableViewCell.self)
        } else {
            cell = UITableViewCell(style: .default, reuseIdentifier: "MyWaveSettingsRow")
        }
        if NSClassFromString("SPTDisclosureAccessoryView") != nil {
            cell.accessoryView = type(of: Dynamic.SPTDisclosureAccessoryView.alloc(interface: MyWaveSpotifyDisclosure.self)).disclosureAccessoryView()
        } else { cell.accessoryType = .disclosureIndicator }
        cell.textLabel?.text = "MyWave"
        cell.imageView?.image = UIImage(systemName: "waveform")
        cell.imageView?.tintColor = UIColor(red: 30/255, green: 215/255, blue: 96/255, alpha: 1)
        cell.accessibilityIdentifier = "mywave.settings.row"
        return cell
    }
    func didSelectRow(_ row: Int) {
        if row == orig.numberOfRows() { MyWaveSettingsNavigation.open(); return }
        orig.didSelectRow(row)
    }
}
