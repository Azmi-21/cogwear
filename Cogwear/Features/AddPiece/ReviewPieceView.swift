import SwiftUI

struct ReviewPieceView: View {
    @State var draft: ReviewDraft
    let existingCodes: [String]
    var onSave: (ReviewDraft) -> Void
    var onSkip: () -> Void

    var body: some View {
        VStack(spacing: 0) {
            ZStack {
                CogColor.panel
                Image(uiImage: draft.cutOut)
                    .resizable()
                    .scaledToFit()
                    .shadow(color: .black.opacity(0.18), radius: 8, y: 4)
                    .padding(24)

                AlignmentGuideOverlay(
                    centerLineX: $draft.centerLineX,
                    spanWidth: $draft.spanWidth,
                    hemY: $draft.hemY
                )
            }
            .frame(height: 320)
            .overlay(Rectangle().stroke(CogColor.hairline, lineWidth: 1))

            Form {
                if draft.usedOriginal {
                    Text("Cut-out failed. Keeping the full photo.")
                        .font(CogFont.mono(12))
                        .foregroundStyle(CogColor.signal)
                }

                Picker("Type", selection: $draft.kind) {
                    ForEach(PieceKind.allCases) { kind in
                        Text(kind.sectionTitle).tag(kind)
                    }
                }

                TextField("Name (optional)", text: $draft.name)
                TextField("Brand (optional)", text: $draft.brand)

                Text("Suggested \(CodeAllocator.nextCode(kind: draft.kind, existingCodes: existingCodes))")
                    .font(CogFont.mono(12))
                    .foregroundStyle(CogColor.secondary)
            }
            .scrollContentBackground(.hidden)

            HStack(spacing: 10) {
                Button("Skip", action: onSkip)
                    .buttonStyle(PanelButtonStyle())
                Button("Save") { onSave(draft) }
                    .buttonStyle(SignalButtonStyle())
            }
            .padding(16)
        }
        .background(CogColor.paper)
    }
}

private struct AlignmentGuideOverlay: View {
    @Binding var centerLineX: Double
    @Binding var spanWidth: Double
    @Binding var hemY: Double

    var body: some View {
        GeometryReader { geo in
            let cx = geo.size.width * centerLineX
            let half = geo.size.width * spanWidth * 0.5
            let hy = geo.size.height * hemY

            Path { path in
                path.move(to: CGPoint(x: cx, y: 0))
                path.addLine(to: CGPoint(x: cx, y: geo.size.height))
            }
            .stroke(CogColor.signal.opacity(0.7), lineWidth: 1)

            Path { path in
                path.move(to: CGPoint(x: cx - half, y: hy))
                path.addLine(to: CGPoint(x: cx + half, y: hy))
            }
            .stroke(CogColor.ink.opacity(0.35), lineWidth: 1)

            Circle()
                .fill(CogColor.signal)
                .frame(width: 18, height: 18)
                .position(x: cx, y: hy)
                .gesture(
                    DragGesture()
                        .onChanged { value in
                            centerLineX = min(max(value.location.x / geo.size.width, 0.1), 0.9)
                            hemY = min(max(value.location.y / geo.size.height, 0.4), 0.98)
                        }
                )
                .accessibilityLabel("Alignment anchor")
                .accessibilityHint("Drag to nudge centre line and hem")
        }
        .allowsHitTesting(true)
    }
}
