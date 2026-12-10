// Adapted from EeveeSpotifyReborn 6.2.2 (whoeevee and contributors), GPL-3.0.
// Changes: independent MyWave names and navigation. See LICENSES.
import SwiftUI

struct MyWaveNavigationSectionView: View {
    var color: Color
    var title: String
    var imageSystemName: String
    
    var body: some View {
        HStack(spacing: 15) {
            ZStack {
                RoundedRectangle(cornerRadius: 8, style: .continuous)
                    .foregroundColor(color)
                
                Image(systemName: imageSystemName)
                    .foregroundColor(.white)
                    .font(.system(size: 16, weight: .medium))
            }
            .frame(width: 30, height: 30)
            
            Text(title)
                .foregroundColor(.white)
            
            Spacer()
            
            MyWaveChevronRightView()
        }
    }
}

