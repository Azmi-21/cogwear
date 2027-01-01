import SwiftUI

enum AppTab: Hashable {
    case spin, log, map, closet
}

struct RootTabView: View {
    @State private var tab: AppTab = .spin

    var body: some View {
        VStack(spacing: 0) {
            Group {
                switch tab {
                case .spin:
                    SpinView(onAdd: { tab = .closet }, showsChrome: true)
                case .log:
                    LogView()
                case .map:
                    MapView()
                case .closet:
                    ClosetView()
                }
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)

            InstrumentTabBar(tab: $tab)
        }
        .background(CogColor.paper.ignoresSafeArea())
        .background {
            ShakeInstaller()
                .frame(width: 0, height: 0)
                .accessibilityHidden(true)
        }
    }
}

struct InstrumentTabBar: View {
    @Binding var tab: AppTab

    var body: some View {
        HStack(spacing: 0) {
            tabButton("Log", selected: tab == .log) { tab = .log }
            tabButton("Wear Map", selected: tab == .map) { tab = .map }
            tabButton("Closet", selected: tab == .closet) { tab = .closet }
        }
        .frame(height: 44)
        .overlay(alignment: .top) {
            Rectangle().fill(CogColor.ink).frame(height: 1.5)
        }
        .background(CogColor.paper.opacity(0.96))
    }

    private func tabButton(_ title: String, selected: Bool, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Text(title)
                .font(CogFont.label(11))
                .tracking(2)
                .textCase(.uppercase)
                .foregroundStyle(selected ? CogColor.signal : CogColor.ink)
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                .background(selected ? CogColor.signal.opacity(0.08) : Color.clear)
        }
        .buttonStyle(.plain)
        .frame(minHeight: 44)
        .accessibilityAddTraits(selected ? .isSelected : [])
    }
}
