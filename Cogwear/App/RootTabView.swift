import SwiftUI

enum AppTab: Hashable {
    case spin, map, closet, log
}

struct RootTabView: View {
    @State private var tab: AppTab = .spin

    var body: some View {
        TabView(selection: $tab) {
            SpinView()
                .tabItem { Label("Spin", systemImage: "arrow.2.circlepath") }
                .tag(AppTab.spin)

            MapView()
                .tabItem { Label("Map", systemImage: "square.grid.3x3") }
                .tag(AppTab.map)

            ClosetView()
                .tabItem { Label("Closet", systemImage: "tshirt") }
                .tag(AppTab.closet)

            LogView()
                .tabItem { Label("Log", systemImage: "calendar") }
                .tag(AppTab.log)
        }
        .tint(CogColor.signal)
        .background {
            ShakeInstaller()
                .frame(width: 0, height: 0)
                .accessibilityHidden(true)
        }
    }
}
