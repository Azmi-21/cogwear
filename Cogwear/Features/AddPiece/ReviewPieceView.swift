import SwiftUI

struct ReviewPieceView: View {
    @State var draft: ReviewDraft
    let existingCodes: [String]
    var onSave: (ReviewDraft) -> Void
    var onSkip: () -> Void

    @FocusState private var focusedField: Field?
    private enum Field { case name, brand }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                preview
                    .frame(maxWidth: .infinity)
                    .frame(height: focusedField == nil ? 240 : 120)
                    .animation(.easeOut(duration: 0.2), value: focusedField)

                if draft.usedOriginal {
                    Text("Cut-out failed. Keeping the full photo — you can still save it.")
                        .font(CogFont.mono(12))
                        .foregroundStyle(CogColor.signal)
                        .fixedSize(horizontal: false, vertical: true)
                }

                VStack(alignment: .leading, spacing: 6) {
                    Text("Type")
                        .cogLabelStyle(10)
                        .foregroundStyle(CogColor.secondary)
                    Picker("Type", selection: $draft.kind) {
                        ForEach(PieceKind.allCases) { kind in
                            Text(kind.sectionTitle).tag(kind)
                        }
                    }
                    .pickerStyle(.segmented)
                }

                fieldBlock(title: "Name", placeholder: "e.g. Zip hoodie") {
                    TextField("Name", text: $draft.name)
                        .focused($focusedField, equals: .name)
                        .textInputAutocapitalization(.words)
                        .submitLabel(.next)
                        .onSubmit { focusedField = .brand }
                }

                fieldBlock(title: "Brand", placeholder: "e.g. Uniqlo") {
                    TextField("Brand", text: $draft.brand)
                        .focused($focusedField, equals: .brand)
                        .textInputAutocapitalization(.words)
                        .submitLabel(.done)
                        .onSubmit { focusedField = nil }
                }

                Text("Will save as \(CodeAllocator.nextCode(kind: draft.kind, existingCodes: existingCodes))")
                    .font(CogFont.mono(12))
                    .foregroundStyle(CogColor.secondary)

                Color.clear.frame(height: 88)
            }
            .padding(16)
        }
        .scrollDismissesKeyboard(.interactively)
        .background(CogColor.paper)
        .safeAreaInset(edge: .bottom) {
            HStack(spacing: 10) {
                Button("Skip") {
                    focusedField = nil
                    onSkip()
                }
                .buttonStyle(PanelButtonStyle())
                Button("Save") {
                    focusedField = nil
                    onSave(draft)
                }
                .buttonStyle(SignalButtonStyle())
            }
            .padding(.horizontal, 16)
            .padding(.vertical, 12)
            .background(CogColor.paper.opacity(0.96))
            .overlay(alignment: .top) {
                Rectangle().fill(CogColor.hairline).frame(height: 1)
            }
        }
        .toolbar {
            ToolbarItemGroup(placement: .keyboard) {
                Spacer()
                Button("Done") { focusedField = nil }
                    .font(CogFont.label(12))
            }
        }
        .onAppear {
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.35) {
                focusedField = .name
            }
        }
    }

    private var preview: some View {
        ZStack {
            CogColor.panel
            Image(uiImage: draft.cutOut)
                .resizable()
                .scaledToFit()
                .shadow(color: .black.opacity(0.18), radius: 8, y: 4)
                .padding(focusedField == nil ? 20 : 12)

            if focusedField == nil {
                AlignmentGuideOverlay(
                    centerLineX: $draft.centerLineX,
                    spanWidth: $draft.spanWidth,
                    hemY: $draft.hemY
                )
            }
        }
        .overlay(Rectangle().stroke(CogColor.hairline, lineWidth: 1))
    }

    private func fieldBlock<Content: View>(
        title: String,
        placeholder: String,
        @ViewBuilder content: () -> Content
    ) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(title)
                .cogLabelStyle(10)
                .foregroundStyle(CogColor.secondary)
            content()
                .font(CogFont.mono(16))
                .foregroundStyle(CogColor.ink)
                .padding(.horizontal, 12)
                .padding(.vertical, 12)
                .frame(maxWidth: .infinity, alignment: .leading)
                .background(CogColor.panel)
                .overlay(Rectangle().stroke(CogColor.ink, lineWidth: 1.5))
                .accessibilityLabel(title)
                .accessibilityHint(placeholder)
        }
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
    }
}
