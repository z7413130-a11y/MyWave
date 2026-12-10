// Adapted from EeveeSpotifyReborn 6.2.2 (whoeevee and contributors), GPL-3.0.
// Changes: independent MyWave names and navigation. See LICENSES.
import Foundation
import UIKit

@objc protocol MyWaveSpotifyDisclosure {
    static func disclosureAccessoryView() -> UIView
}
