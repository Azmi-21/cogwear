import SwiftUI

enum AppSheet: String, Hashable {
    case log, map, closet
}

struct RootTabView: View {
    @State private var sheet: AppSheet?

    var body: some View {
        GeometryReader { geo in
            ZStack(alignment: .bottom) {
                SpinView(onAdd: { sheet = .closet }, showsChrome: true)
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                    .padding(.bottom, 46)

                if sheet != nil {
                    Color.black.opacity(0.28)
                        .ignoresSafeArea()
                        .onTapGesture { sheet = nil }
                        .transition(.opacity)
                }

                if let sheet {
                    sheetContent(sheet)
                        .frame(maxWidth: .infinity)
                        .frame(maxHeight: geo.size.height * 0.72, alignment: .top)
                        .background(CogColor.paper)
                        .overlay(alignment: .top) {
                            Rectangle().fill(CogColor.ink).frame(height: 1.5)
                        }
                        .padding(.bottom, 46)
                        .transition(.move(edge: .bottom).combined(with: .opacity))
                }

                InstrumentTabBar(sheet: $sheet)
            }
            .background(CogColor.paper.ignoresSafeArea())
            .animation(.easeOut(duration: 0.22), value: sheet)
            .background {
                ShakeInstaller()
                    .frame(width: 0, height: 0)
                    .accessibilityHidden(true)
            }
        }
    }

    @ViewBuilder
    private func sheetContent(_ sheet: AppSheet) -> some View {
        switch sheet {
        case .log:
            LogView()
        case .map:
            MapView()
        case .closet:
            ClosetView()
        }
    }
}

struct InstrumentTabBar: View {
    @Binding var sheet: AppSheet?

    var body: some View {
        HStack(spacing: 0) {
            tabButton("Log", selected: sheet == .log) {
                sheet = sheet == .log ? nil : .log
            }
            tabButton("Wear Map", selected: sheet == .map) {
                sheet = sheet == .map ? nil : .map
            }
            tabButton("Closet", selected: sheet == .closet) {
                sheet = sheet == .closet ? nil : .closet
            }
        }
        .frame(height: 46)
        .overlay(alignment: .top) {
            Rectangle().fill(CogColor.hairline).frame(height: 1)
        }
        .background(CogColor.paper)
    }

    private func tabButton(_ title: String, selected: Bool, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Text(title)
                .font(CogFont.label(11))
                .tracking(2)
                .textCase(.uppercase)
                .foregroundStyle(selected ? CogColor.paper : CogColor.ink)
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                .background(selected ? CogColor.ink : Color.clear)
                .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .accessibilityAddTraits(selected ? .isSelected : [])
    }
}
