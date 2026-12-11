// Adapted from EeveeSpotifyReborn's EeveeSettingsViewController (GPL-3.0).
// Hosts MyWave-only navigation; settings values remain owned by the original JS engine.
import UIKit
import SwiftUI

private struct MyWaveSettingsHome: View {
    let openWave: () -> Void
    let openPreferences: () -> Void
    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 20) {
                VStack(spacing: 8) {
                    Image(systemName: "waveform").font(.system(size: 44)).foregroundColor(.green)
                    Text("MyWave").font(.title).bold()
                    Text("0.1.4 · Debug").font(.footnote).foregroundColor(.secondary)
                }.frame(maxWidth: .infinity).padding(.vertical, 16)
                Button(action: openWave) {
                    MyWaveNavigationSectionView(color: .green, title: "Моя волна", imageSystemName: "waveform")
                }.buttonStyle(PlainButtonStyle())
                Divider()
                Button(action: openPreferences) {
                    MyWaveNavigationSectionView(color: .gray, title: "Настройки MyWave", imageSystemName: "slider.horizontal.3")
                }.buttonStyle(PlainButtonStyle())
                Text("Оформление, визуализация, ИИ и статистика").font(.footnote).foregroundColor(.secondary)
            }.padding(20)
        }.background(Color(UIColor(white: 0.07, alpha: 1)).edgesIgnoringSafeArea(.all))
        .environment(\.colorScheme, .dark)
    }
}
final class MyWaveSettingsController: MyWavePageViewController {
    override func spt_pageIdentifier() -> String? { "MyWaveSettings" }
    override func viewDidLoad() {
        super.viewDidLoad()
        title = "MyWave"
        overrideUserInterfaceStyle = .dark
        view.backgroundColor = UIColor(white: 0.07, alpha: 1)
        let hosting = UIHostingController(rootView: MyWaveSettingsHome(openWave: { [weak self] in self?.openWave(false) }, openPreferences: { [weak self] in self?.openWave(true) }))
        addChild(hosting)
        hosting.view.translatesAutoresizingMaskIntoConstraints = false
        view.addSubview(hosting.view)
        NSLayoutConstraint.activate([
            hosting.view.leadingAnchor.constraint(equalTo: view.leadingAnchor), hosting.view.trailingAnchor.constraint(equalTo: view.trailingAnchor),
            hosting.view.topAnchor.constraint(equalTo: view.safeAreaLayoutGuide.topAnchor), hosting.view.bottomAnchor.constraint(equalTo: view.safeAreaLayoutGuide.bottomAnchor)
        ])
        hosting.didMove(toParent: self)
    }
    @objc func closeDebugPage() { dismiss(animated: true) }
    private func openWave(_ preferences: Bool) {
        let wave = MyWaveViewController()
        wave.openPreferencesOnLoad = preferences
        navigationController?.pushViewController(wave, animated: true)
    }
}
