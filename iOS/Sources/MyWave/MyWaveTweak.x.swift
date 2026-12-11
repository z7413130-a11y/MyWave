import Foundation
import Orion
struct MyWaveTweak: Tweak {
    init() { NSLog("[MyWave] Orion init entered") }
    func tweakDidActivate() { MyWaveDiagnostics.start() }
    // Missing or changed host selectors are expected in a diagnostic build.
    // Report failed hooks instead of Orion's default process termination.
    static func handleError(_ error: OrionHookError) {
        MyWaveDiagnostics.hookError(String(describing: error))
    }
}
