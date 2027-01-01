import SwiftUI
import SwiftData

struct SpinView: View {
    var onAdd: () -> Void = {}
    var showsChrome = true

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
        VStack(spacing: 0) {
            if showsChrome {
                SpinHeaderBar(
                    topCount: tops.count,
                    bottomCount: bottoms.count,
                    dirtyCount: pieces.filter(\.isDirty).count,
                    soundsEnabled: Binding(
                        get: { feedback.soundsEnabled },
                        set: { feedback.soundsEnabled = $0 }
                    ),
                    onAdd: { showAdd = true },
                    onLaundry: markLaundryDone
                )
            }

            ZStack(alignment: .topLeading) {
                wheels
                    .frame(maxWidth: .infinity, maxHeight: .infinity)

                cleanFitsBadge
                    .padding(.leading, 14)
                    .padding(.top, 10)

                if let skipBanner {
                    Text(skipBanner)
                        .font(CogFont.mono(12))
                        .foregroundStyle(CogColor.signal)
                        .padding(8)
                        .background(CogColor.panel)
                        .cogHairlineBorder(1)
                        .frame(maxWidth: .infinity)
                        .padding(.horizontal, 14)
                        .padding(.top, 72)
                }
            }

            outfitPlate
        }
        .background(CogColor.paper)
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
    }

    private var cleanFitsBadge: some View {
        VStack(alignment: .leading, spacing: 0) {
            Text("\(cleanComboCount)")
                .font(CogFont.display(64))
                .foregroundStyle(CogColor.ink)
                .lineLimit(1)
                .minimumScaleFactor(0.5)
            Text("Clean fits")
                .cogLabelStyle(11)
                .foregroundStyle(CogColor.secondary)
        }
        .accessibilityElement(children: .combine)
        .accessibilityLabel("\(cleanComboCount) clean fits")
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
                    if let topSpinTarget { session.selectedTopID = topSpinTarget }
                    spinningTop = false
                    FeedbackBus.shared.landTap()
                },
                onTapEmpty: { showAdd = true }
            )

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
                    if let bottomSpinTarget { session.selectedBottomID = bottomSpinTarget }
                    spinningBottom = false
                    FeedbackBus.shared.landTap()
                    announceResult()
                },
                onTapEmpty: { showAdd = true }
            )
        }
        .clipped()
    }

    private var outfitPlate: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack(alignment: .firstTextBaseline, spacing: 12) {
                (
                    Text((selectedTop?.code) ?? "—")
                        .font(CogFont.display(28))
                        .foregroundStyle(CogColor.ink)
                    + Text(" × ")
                        .font(CogFont.display(28))
                        .foregroundStyle(CogColor.secondary)
                    + Text((selectedBottom?.code) ?? "—")
                        .font(CogFont.display(28))
                        .foregroundStyle(CogColor.ink)
                )
                .accessibilityLabel("Outfit \(codeLine)")

                Text(colourLine)
                    .font(CogFont.label(10))
                    .tracking(1.2)
                    .textCase(.uppercase)
                    .foregroundStyle(CogColor.secondary)
                Spacer(minLength: 0)
            }

            nameRow(piece: selectedTop, kind: .top)
            nameRow(piece: selectedBottom, kind: .bottom)

            HStack(spacing: 8) {
                Button(action: spin) {
                    HStack(spacing: 8) {
                        Text("Spin")
                            .font(CogFont.display(26))
                            .foregroundStyle(.white)
                        Text("Shake")
                            .font(CogFont.label(9))
                            .tracking(1.6)
                            .textCase(.uppercase)
                            .foregroundStyle(.white.opacity(0.85))
                    }
                }
                .buttonStyle(SignalBlockButtonStyle())
                .frame(maxWidth: .infinity)
                .frame(height: 42)
                .disabled(!canSpinAny)
                .accessibilityIdentifier("spinButton")

                Button("3D") { show3D = true }
                    .buttonStyle(OutlinedInkButtonStyle())
                    .frame(height: 42)
                    .disabled(selectedTop == nil || selectedBottom == nil)

                Button("Wear today") { logWear() }
                    .buttonStyle(FilledInkButtonStyle())
                    .frame(height: 42)
                    .disabled(selectedTop == nil || selectedBottom == nil)
            }
        }
        .padding(10)
        .background(CogColor.panel)
        .overlay(Rectangle().stroke(CogColor.hairline, lineWidth: 1))
        .padding(.horizontal, 10)
        .padding(.bottom, 8)
    }

    private func nameRow(piece: Piece?, kind: PieceKind) -> some View {
        let held = kind == .top ? session.holdTop : session.holdBottom
        let dirty = piece?.isDirty ?? false
        return HStack(spacing: 6) {
            if let piece {
                (Text(piece.code + " ").font(CogFont.label(11)).foregroundStyle(CogColor.ink)
                 + Text(pieceDetail(piece)).font(CogFont.mono(12)).foregroundStyle(CogColor.secondary))
                    .lineLimit(1)
            } else {
                Text(kind == .top ? "No tops yet · add one" : "No bottoms yet · add one")
                    .font(CogFont.mono(12))
                    .foregroundStyle(CogColor.muted)
            }
            Spacer(minLength: 0)
            Button(held ? "Held" : "Hold") {
                bindingHold(kind).wrappedValue.toggle()
            }
            .buttonStyle(OutlinedInkButtonStyle(active: held))
            .disabled(piece == nil || !SpinEngine.canHold(pieces: snapshots, kind: kind) || isBusy)

            Button(dirty ? "Dirty" : "Mark dirty") {
                piece?.isDirty.toggle()
                try? modelContext.save()
            }
            .buttonStyle(OutlinedInkButtonStyle(active: dirty, signalWhenActive: true))
            .disabled(piece == nil || isBusy)
        }
    }

    private func pieceDetail(_ piece: Piece) -> String {
        if let brand = piece.brand, !brand.isEmpty {
            return piece.name + " — " + brand
        }
        return piece.name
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

    private var colourLine: String {
        guard let top = selectedTop, let bottom = selectedBottom else { return "—" }
        return ColourDescription.describe(topLightness: top.lightness, bottomLightness: bottom.lightness)
    }

    private func wheelPiece(_ piece: Piece) -> WheelPiece {
        WheelPiece(
            id: piece.id,
            code: piece.code,
            name: piece.name,
            fileName: piece.cutOutFileName,
            isDirty: piece.isDirty,
            spanWidth: piece.spanWidth,
            centerLineX: piece.centerLineX,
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

    private func markLaundryDone() {
        let dirty = pieces.filter(\.isDirty)
        guard !dirty.isEmpty else { return }
        for piece in dirty { piece.isDirty = false }
        try? modelContext.save()
    }

    private func announceResult() {
        guard let top = selectedTop, let bottom = selectedBottom else { return }
        AccessibilityNotification.Announcement("Outfit \(top.code) and \(bottom.code), \(colourLine)").post()
    }
}

struct SpinHeaderBar: View {
    let topCount: Int
    let bottomCount: Int
    let dirtyCount: Int
    @Binding var soundsEnabled: Bool
    var onAdd: () -> Void
    var onLaundry: () -> Void

    private var fits: Int { topCount * bottomCount }

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack(alignment: .top, spacing: 10) {
                VStack(alignment: .leading, spacing: 0) {
                    Text("Hunting Tooth")
                        .font(CogFont.display(26))
                        .foregroundStyle(CogColor.ink)
                    Text("Closet movement")
                        .font(CogFont.label(9))
                        .tracking(1.6)
                        .textCase(.uppercase)
                        .foregroundStyle(CogColor.secondary)
                }

                Spacer(minLength: 4)

                VStack(alignment: .trailing, spacing: 4) {
                    Text("\(topCount) tops × \(bottomCount) bottoms = \(fits) fits")
                        .font(CogFont.label(8))
                        .tracking(0.8)
                        .textCase(.uppercase)
                        .foregroundStyle(CogColor.ink)
                        .multilineTextAlignment(.trailing)
                    HStack(spacing: 6) {
                        Circle().fill(CogColor.signal).frame(width: 7, height: 7)
                        Text("Spin for one")
                            .font(CogFont.label(8))
                            .tracking(1.2)
                            .textCase(.uppercase)
                            .foregroundStyle(CogColor.signal)
                    }
                }
            }

            HStack(spacing: 6) {
                Button("+ Add clothes", action: onAdd)
                    .buttonStyle(FilledInkButtonStyle())
                Button(dirtyCount == 0 ? "Laundry done" : "Laundry done (\(dirtyCount))", action: onLaundry)
                    .buttonStyle(OutlinedInkButtonStyle())
                    .disabled(dirtyCount == 0)
                Button(soundsEnabled ? "Sound on" : "Sound off") {
                    soundsEnabled.toggle()
                }
                .buttonStyle(OutlinedInkButtonStyle(active: soundsEnabled))
            }
        }
        .padding(.horizontal, 12)
        .padding(.top, 8)
        .padding(.bottom, 8)
        .overlay(alignment: .bottom) {
            Rectangle().fill(CogColor.ink).frame(height: 1.5)
        }
    }
}
