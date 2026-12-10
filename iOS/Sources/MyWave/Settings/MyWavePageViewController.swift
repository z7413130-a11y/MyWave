// Adapted from EeveeSpotifyReborn 6.2.2 (whoeevee and contributors), GPL-3.0.
// Changes: independent MyWave names and navigation. See LICENSES.
import UIKit

class MyWavePageViewController: UIViewController {
    override func conforms(to aProtocol: Protocol) -> Bool {
        if NSStringFromProtocol(aProtocol) ~= "SPTPageController" {
            return true
        }
        
        return super.conforms(to: aProtocol)
    }

    @objc func spt_pageIdentifier() -> String? {
        return "MyWave"
    }

    @objc func spt_pageURI() -> NSURL? {
        return nil
    }
}

