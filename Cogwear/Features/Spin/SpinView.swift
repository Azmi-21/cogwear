import SwiftUI
import SwiftData

struct SpinView: View {
    @Environment(\.modelContext) private var modelContext
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(SpinSession.self) private var session
    @Environment(FeedbackPreferences.self) private var feedback
    @Query(filter: #Predicate<Piece> { !$0.isArchived }, sort: \Piece.code)
    private var pieces: [Piece]

    @State private var showAdd = false
    @State private var spinningTop = false
    @State private var spinningBottom = false
    @State private var topSpinTarget: UUID?
    @State private var bottomSpinTarget: UUID?
    @State private var skipBanner: String?
    @State private var show3D = false

    private var tops: [Piece] { pieces.filter { $0.kind == .top } }
    private var bottoms: [Piece] { pieces.filter { $0.kind == .bottom } }

    private var selectedTop: Piece? {
        tops.first { $0.id == session.selectedTopID } ?? tops.first
    }

    private var selectedBottom: Piece? {
        bottoms.first { $0.id == session.selectedBottomID } ?? bottoms.first
    }

    var body: some View {
        NavigationStack {
            VStack(spacing: 0) {
                Text("Spin")
                    .cogLabelStyle()
                    .padding(.top, 8)

                wheels
                    .frame(maxWidth: .infinity)
                    .frame(height: 420)
                    .clipped()

                Spacer(minLength: 0)
                bottomPlate
            }
            .background(CogColor.paper.ignoresSafeArea())
            .overlay(alignment: .top) {
                if let skipBanner {
                    Text(skipBanner)
                        .font(CogFont.mono(13))
                        .foregroundStyle(CogColor.signal)
                        .padding(10)
                        .frame(maxWidth: .infinity)
                        .background(CogColor.panel)
                        .overlay(Rectangle().stroke(CogColor.hairline, lineWidth: 1))
                        .padding()
                }
            }
            .overlay(alignment: .bottom) {
                if session.undoWear != nil {
                    UndoWearBanner { undoWear() }
                        .padding()
                        .padding(.bottom, 8)
                }
            }
            .onAppear {
                ensureSelection()
                FeedbackBus.shared.soundsEnabled = feedback.soundsEnabled
            }
            .onChange(of: feedback.soundsEnabled) { _, enabled in
                FeedbackBus.shared.soundsEnabled = enabled
            }
            .onReceive(NotificationCenter.default.publisher(for: .cogwearDidShake)) { _ in
                guard feedback.shakeToSpin, canSpinAny, !isBusy else { return }
                spin()
            }
            .sheet(isPresented: $showAdd) { AddPieceFlowView() }
            .fullScreenCover(isPresented: $show3D) {
                Outfit3DView(top: selectedTop, bottom: selectedBottom)
            }
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Menu {
                        Toggle("Sounds", isOn: Binding(
                            get: { feedback.soundsEnabled },
                            set: { feedback.soundsEnabled = $0 }
                        ))
                        Toggle("Shake to spin", isOn: Binding(
                            get: { feedback.shakeToSpin },
                            set: { feedback.shakeToSpin = $0 }
                        ))
                    } label: {
                        Image(systemName: "ellipsis")
                            .foregroundStyle(CogColor.ink)
                            .frame(minWidth: 44, minHeight: 44)
                    }
                    .accessibilityLabel("Spin settings")
                }
            }
        }
    }

    private var wheels: some View {
        ZStack {
            GearWheelView(
                pieces: tops.map(wheelPiece),
                kind: .top,
                selectedID: Binding(
                    get: { session.selectedTopID },
                    set: { session.selectedTopID = $0 }
                ),
                isSpinning: spinningTop,
                spinTargetID: topSpinTarget,
                spinDuration: 1.5,
                reduceMotion: reduceMotion,
                onToothTick: { FeedbackBus.shared.toothTick() },
                onLand: {
                    if let topSpinTarget {
                        session.selectedTopID = topSpinTarget
                    }
                    spinningTop = false
                    FeedbackBus.shared.landTap()
                },
                onTapEmpty: { showAdd = true }
            )
            .offset(y: -70)

            GearWheelView(
                pieces: bottoms.map(wheelPiece),
                kind: .bottom,
                selectedID: Binding(
                    get: { session.selectedBottomID },
                    set: { session.selectedBottomID = $0 }
                ),
                isSpinning: spinningBottom,
                spinTargetID: bottomSpinTarget,
                spinDuration: 2.2,
                reduceMotion: reduceMotion,
                onToothTick: { FeedbackBus.shared.toothTick() },
                onLand: {
                    if let bottomSpinTarget {
                        session.selectedBottomID = bottomSpinTarget
                    }
                    spinningBottom = false
                    FeedbackBus.shared.landTap()
                    announceResult()
                },
                onTapEmpty: { showAdd = true }
            )
            .offset(y: 110)
        }
    }

    private var bottomPlate: some View {
        VStack(alignment: .leading, spacing: 12) {
            Hairline()
            HStack(alignment: .firstTextBaseline) {
                Text(codeLine)
                    .font(CogFont.display(36))
                    .foregroundStyle(CogColor.ink)
                    .accessibilityLabel("Outfit \(codeLine)")
                Spacer()
                Text("\(cleanComboCount)")
                    .font(CogFont.display(28))
                    .foregroundStyle(CogColor.secondary)
                    .accessibilityLabel("\(cleanComboCount) clean combinations")
            }

            Text(colourLine)
                .font(CogFont.mono(13))
                .foregroundStyle(CogColor.secondary)

            Text(nameLine)
                .font(CogFont.mono(15))
                .foregroundStyle(CogColor.ink)

            HStack(spacing: 12) {
                holdDirtyControls(for: .top, piece: selectedTop)
                holdDirtyControls(for: .bottom, piece: selectedBottom)
            }

            HStack(spacing: 10) {
                Button("Spin") { spin() }
                    .buttonStyle(SignalButtonStyle())
                    .disabled(!canSpinAny)
                    .accessibilityIdentifier("spinButton")
                    .accessibilityHint("Spins unheld wheels to a random clean piece")

                Button("Wear today") { logWear() }
                    .buttonStyle(PanelButtonStyle())
                    .disabled(selectedTop == nil || selectedBottom == nil)

                Button("3D") { show3D = true }
                    .buttonStyle(PanelButtonStyle())
                    .disabled(selectedTop == nil || selectedBottom == nil)
            }
        }
        .padding(16)
        .padding(.bottom, 64)
        .background(CogColor.panel)
    }

    private func holdDirtyControls(for kind: PieceKind, piece: Piece?) -> some View {
        let held = kind == .top ? session.holdTop : session.holdBottom
        let dirty = piece?.isDirty ?? false
        return VStack(alignment: .leading, spacing: 6) {
            Text(kind.sectionTitle)
                .cogLabelStyle()
            HStack(spacing: 8) {
                Button(held ? "Held" : "Hold") {
                    bindingHold(kind).wrappedValue.toggle()
                }
                .buttonStyle(ChipButtonStyle(active: held, signal: false))
                .disabled(piece == nil || !SpinEngine.canHold(pieces: snapshots, kind: kind) || isBusy)
                .accessibilityLabel(held ? "\(kind.sectionTitle) held" : "Hold \(kind.sectionTitle)")

                Button(dirty ? "Dirty" : "Dirty") {
                    piece?.isDirty.toggle()
                    try? modelContext.save()
                }
                .buttonStyle(ChipButtonStyle(active: dirty, signal: true))
                .disabled(piece == nil || isBusy)
                .accessibilityLabel(dirty ? "\(kind.sectionTitle) dirty" : "Mark \(kind.sectionTitle) dirty")
                .accessibilityAddTraits(dirty ? .isSelected : [])
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    private var isBusy: Bool { spinningTop || spinningBottom }

    private var canSpinAny: Bool {
        SpinEngine.canSpin(pieces: snapshots, kind: .top, held: session.holdTop)
            || SpinEngine.canSpin(pieces: snapshots, kind: .bottom, held: session.holdBottom)
    }

    private func bindingHold(_ kind: PieceKind) -> Binding<Bool> {
        Binding(
            get: { kind == .top ? session.holdTop : session.holdBottom },
            set: { kind == .top ? (session.holdTop = $0) : (session.holdBottom = $0) }
        )
    }

    private var snapshots: [PieceSnapshot] {
        pieces.map {
            PieceSnapshot(
                id: $0.id,
                kind: $0.kind,
                code: $0.code,
                name: $0.name,
                isDirty: $0.isDirty,
                isArchived: $0.isArchived,
                lightness: $0.lightness,
                dominantColorHex: $0.dominantColorHex
            )
        }
    }

    private var cleanComboCount: Int {
        SpinEngine.cleanCombinationCount(tops: snapshots, bottoms: snapshots)
    }

    private var codeLine: String {
        "\((selectedTop?.code) ?? "—") × \((selectedBottom?.code) ?? "—")"
    }

    private var nameLine: String {
        "\((selectedTop?.name) ?? "No top") / \((selectedBottom?.name) ?? "No bottom")"
    }

    private var colourLine: String {
        guard let top = selectedTop, let bottom = selectedBottom else {
            return "Add pieces to spin"
        }
        return ColourDescription.describe(topLightness: top.lightness, bottomLightness: bottom.lightness)
    }

    private func wheelPiece(_ piece: Piece) -> WheelPiece {
        WheelPiece(
            id: piece.id,
            code: piece.code,
            name: piece.name,
            fileName: piece.cutOutFileName,
            isDirty: piece.isDirty,
            accessibilityLabel: piece.accessibilityLabel
        )
    }

    private func ensureSelection() {
        if session.selectedTopID == nil || !tops.contains(where: { $0.id == session.selectedTopID }) {
            session.selectedTopID = tops.first(where: { !$0.isDirty })?.id ?? tops.first?.id
        }
        if session.selectedBottomID == nil || !bottoms.contains(where: { $0.id == session.selectedBottomID }) {
            session.selectedBottomID = bottoms.first(where: { !$0.isDirty })?.id ?? bottoms.first?.id
        }
    }

    private func spin() {
        var rng = SystemRandomNumberGenerator()
        var messages: [String] = []

        let topPick = SpinEngine.pickRandom(
            pieces: snapshots,
            kind: .top,
            currentID: session.selectedTopID,
            held: session.holdTop,
            generator: &rng
        )
        let bottomPick = SpinEngine.pickRandom(
            pieces: snapshots,
            kind: .bottom,
            currentID: session.selectedBottomID,
            held: session.holdBottom,
            generator: &rng
        )

        if topPick.reason == .allOtherDirty {
            messages.append("Every other top is dirty")
        } else if topPick.reason == .insufficientPieces && !session.holdTop {
            messages.append("Need two tops to spin")
        }

        if bottomPick.reason == .allOtherDirty {
            messages.append("Every other bottom is dirty")
        } else if bottomPick.reason == .insufficientPieces && !session.holdBottom {
            messages.append("Need two bottoms to spin")
        }

        if topPick.reason == .none, let id = topPick.pieceID {
            topSpinTarget = id
            spinningTop = true
            Task { @MainActor in
                let delay = reduceMotion ? 0.15 : 1.5
                try? await Task.sleep(nanoseconds: UInt64(delay * 1_000_000_000))
                session.selectedTopID = id
                spinningTop = false
                FeedbackBus.shared.landTap()
            }
        }
        if bottomPick.reason == .none, let id = bottomPick.pieceID {
            bottomSpinTarget = id
            spinningBottom = true
            Task { @MainActor in
                let delay = reduceMotion ? 0.2 : 2.2
                try? await Task.sleep(nanoseconds: UInt64(delay * 1_000_000_000))
                session.selectedBottomID = id
                spinningBottom = false
                FeedbackBus.shared.landTap()
                announceResult()
            }
        }

        if let message = messages.first {
            skipBanner = message
            DispatchQueue.main.asyncAfter(deadline: .now() + 2.4) {
                skipBanner = nil
            }
        }
    }

    private func logWear() {
        guard let top = selectedTop, let bottom = selectedBottom else { return }
        if let undo = try? WearLogService.logToday(top: top, bottom: bottom, context: modelContext) {
            session.undoWear = undo
        }
    }

    private func undoWear() {
        guard let token = session.undoWear else { return }
        let map = Dictionary(uniqueKeysWithValues: pieces.map { ($0.id, $0) })
        try? WearLogService.undo(token, piecesByID: map, context: modelContext)
        session.clearUndo()
    }

    private func announceResult() {
        guard let top = selectedTop, let bottom = selectedBottom else { return }
        AccessibilityNotification.Announcement("Outfit \(top.code) and \(bottom.code), \(colourLine)").post()
    }
}

private struct UndoWearBanner: View {
    var onUndo: () -> Void

    var body: some View {
        HStack {
            Text("Logged for today")
                .font(CogFont.mono(13))
                .foregroundStyle(CogColor.ink)
            Spacer()
            Button("Undo", action: onUndo)
                .font(CogFont.label(11))
                .tracking(2)
                .textCase(.uppercase)
                .foregroundStyle(CogColor.signal)
                .frame(minWidth: 44, minHeight: 44)
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 8)
        .background(CogColor.panel)
        .overlay(Rectangle().stroke(CogColor.hairline, lineWidth: 1))
    }
}

struct SignalButtonStyle: ButtonStyle {
    @Environment(\.isEnabled) private var isEnabled

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(CogFont.label(12))
            .tracking(2.4)
            .textCase(.uppercase)
            .foregroundStyle(.white)
            .frame(maxWidth: .infinity)
            .frame(height: 48)
            .background(CogColor.signal.opacity(!isEnabled ? 0.35 : configuration.isPressed ? 0.85 : 1))
    }
}

struct PanelButtonStyle: ButtonStyle {
    @Environment(\.isEnabled) private var isEnabled

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(CogFont.label(12))
            .tracking(2.4)
            .textCase(.uppercase)
            .foregroundStyle(CogColor.ink.opacity(isEnabled ? 1 : 0.35))
            .frame(maxWidth: .infinity)
            .frame(height: 48)
            .background(CogColor.paper.opacity(configuration.isPressed ? 0.7 : 1))
            .overlay(Rectangle().stroke(CogColor.hairline, lineWidth: 1))
    }
}

struct ChipButtonStyle: ButtonStyle {
    var active: Bool
    var signal: Bool
    @Environment(\.isEnabled) private var isEnabled

    func makeBody(configuration: Configuration) -> some View {
        let ink = signal ? CogColor.signal : CogColor.ink
        return configuration.label
            .font(CogFont.label(10))
            .tracking(1.8)
            .textCase(.uppercase)
            .foregroundStyle(active ? ink : CogColor.secondary.opacity(isEnabled ? 1 : 0.4))
            .padding(.horizontal, 10)
            .frame(height: 36)
            .overlay(Rectangle().stroke(active ? ink : CogColor.hairline, lineWidth: active ? 2 : 1))
            .opacity(configuration.isPressed ? 0.7 : 1)
    }
}
