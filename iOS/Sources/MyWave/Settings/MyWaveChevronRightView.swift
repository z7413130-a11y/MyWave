// Adapted from EeveeSpotifyReborn 6.2.2 (whoeevee and contributors), GPL-3.0.
// Changes: independent MyWave names and navigation. See LICENSES.
import SwiftUI

struct MyWaveChevronRightView: View {
    var body: some View {
        Image(systemName: "chevron.right")
            .font(.system(size: 14, weight: .bold))
            .foregroundColor(Color(UIColor.tertiaryLabel))
    }
}

