import SwiftUI

struct WheelPiece: Identifiable, Equatable {
    let id: UUID
    let code: String
    let name: String
    let fileName: String
    let isDirty: Bool
    let spanWidth: Double
    let centerLineX: Double
    let accessibilityLabel: String
}

struct GearWheelView: View {
    let pieces: [WheelPiece]
    let kind: PieceKind
    @Binding var selectedID: UUID?
    var isSpinning: Bool
    var spinTargetID: UUID?
    var spinDuration: TimeInterval
    var reduceMotion: Bool
    var onToothTick: () -> Void
    var onLand: () -> Void
    var onTapEmpty: () -> Void

    @State private var angle: Double = 0
    @State private var dragAngle: Double = 0
    @State private var velocity: Double = 0
    @State private var inertiaTask: Task<Void, Never>?
    @State private var spinTask: Task<Void, Never>?
    @State private var lastTickIndex: Int = 0

    private var stepBase: Double {
        2 * .pi / Double(max(pieces.count, 7))
    }

    var body: some View {
        GeometryReader { geo in
            let pitch = min(geo.size.width * 0.58, geo.size.height * 0.48)
            let toothN = max(pieces.count, 7)
            let radius = CGFloat(toothN) * pitch / (2 * .pi)
            let center = wheelCenter(in: geo.size, radius: radius)

            ZStack {
                GearOutline(center: center, radius: radius, toothCount: toothN * 5)
                    .fill(Color.white.opacity(0.46))
                    .overlay(
                        GearOutline(center: center, radius: radius, toothCount: toothN * 5)
                            .stroke(CogColor.gear, lineWidth: 1)
                    )
                    .allowsHitTesting(false)

                Circle()
                    .stroke(CogColor.gear, style: StrokeStyle(lineWidth: 1, dash: [2, 6]))
                    .frame(width: radius * 2, height: radius * 2)
                    .position(center)
                    .allowsHitTesting(false)

                Circle()
                    .stroke(CogColor.gear, lineWidth: 0.8)
                    .frame(width: max(pitch * 0.4, 28), height: max(pitch * 0.4, 28))
                    .position(center)
                    .allowsHitTesting(false)

                if pieces.isEmpty {
                    emptyHanger
                        .position(x: geo.size.width / 2, y: stageY(in: geo.size))
                } else {
                    ForEach(Array(pieces.enumerated()), id: \.element.id) { index, piece in
                        let delta = normalizedDelta(angleFor(index: index) + angle + dragAngle)
                        if abs(delta) < 1.45 {
                            garment(piece: piece, delta: delta, radius: radius, pitch: pitch, center: center)
                                .onTapGesture {
                                    guard !isSpinning else { return }
                                    select(index: index, animated: true)
                                }
                        }
                    }
                }

                PointerMark()
                    .fill(CogColor.signal)
                    .frame(width: 12, height: 12)
                    .rotationEffect(.degrees(kind == .top ? 90 : -90))
                    .position(
                        x: geo.size.width / 2 + (kind == .top ? -0.44 : 0.44) * pitch,
                        y: stageY(in: geo.size)
                    )
                    .accessibilityHidden(true)
            }
            .contentShape(Rectangle())
            .gesture(dragGesture(radius: radius))
            .accessibilityElement(children: .ignore)
            .accessibilityLabel(kind == .top ? "Tops wheel" : "Bottoms wheel")
            .accessibilityValue(selectedPiece?.accessibilityLabel ?? "Empty")
            .accessibilityAdjustableAction { direction in
                guard !pieces.isEmpty, !isSpinning else { return }
                guard let current = selectedIndex else { return }
                let next = direction == .increment
                    ? (current + 1) % pieces.count
                    : (current - 1 + pieces.count) % pieces.count
                select(index: next, animated: !reduceMotion)
            }
        }
        .onAppear { syncAngleToSelection(animated: false) }
        .onChange(of: selectedID) { _, _ in
            if !isSpinning { syncAngleToSelection(animated: !reduceMotion) }
        }
        .onChange(of: spinTargetID) { _, target in
            guard let target, isSpinning else { return }
            animateSpin(to: target)
        }
        .onChange(of: isSpinning) { _, spinning in
            guard spinning, let target = spinTargetID else { return }
            animateSpin(to: target)
        }
        .onChange(of: pieces.map(\.id)) { _, _ in
            syncAngleToSelection(animated: false)
        }
        .onDisappear {
            inertiaTask?.cancel()
            spinTask?.cancel()
        }
    }

    private var selectedPiece: WheelPiece? {
        pieces.first { $0.id == selectedID } ?? pieces.first
    }

    private var selectedIndex: Int? {
        guard let selectedID else { return pieces.isEmpty ? nil : 0 }
        return pieces.firstIndex { $0.id == selectedID }
    }

    private var emptyHanger: some View {
        Button(action: onTapEmpty) {
            VStack(spacing: 10) {
                Image(systemName: "hanger")
                    .font(.system(size: 34, weight: .light))
                Text("Add")
                    .cogLabelStyle()
            }
            .foregroundStyle(CogColor.secondary)
            .frame(width: 120, height: 120)
            .cogHairlineBorder(1)
        }
        .frame(minWidth: 44, minHeight: 44)
        .accessibilityLabel(kind == .top ? "Add a top" : "Add a bottom")
    }

    private func stageY(in size: CGSize) -> CGFloat {
        kind == .top ? size.height * 0.46 : size.height * 0.54
    }

    private func garment(piece: WheelPiece, delta: Double, radius: CGFloat, pitch: CGFloat, center: CGPoint) -> some View {
        let t = min(1, abs(delta) / 1.15)
        let scale = max(0.42, 1.0 - 0.4 * t)
        let opacity = max(0.18, 1.0 - 0.72 * t)
        let tilt = delta * 0.35
        let itemAngle = rimAngle(delta: delta)
        let span = max(0.35, min(piece.spanWidth, 0.95))
        let width = (kind == .top ? 0.50 : 0.40) * pitch / span
        let height = width * 1.28
        let anchorX = max(0.05, min(piece.centerLineX, 0.95))
        let rimX = center.x + CGFloat(cos(itemAngle)) * radius
        let rimY = center.y + CGFloat(sin(itemAngle)) * radius
        // Tops hang from the hem (bottom of image); bottoms hang from the waist (top of image).
        let x = rimX + (0.5 - anchorX) * width * scale
        let y = kind == .top ? rimY - height * scale * 0.5 : rimY + height * scale * 0.5
        // Match artifact tags: tops above the cut-out, bottoms to the right of it.
        let tagX = kind == .top ? x : x + width * scale * 0.55
        let tagY = kind == .top ? y - height * scale * 0.55 : y - height * scale * 0.35

        return ZStack {
            ZStack {
                GarmentImageView(fileName: piece.fileName, showsShadow: t < 0.22)
                    .frame(width: width, height: height)
                    .opacity(piece.isDirty ? opacity * 0.4 : opacity)

                if piece.isDirty {
                    Text("Dirty")
                        .font(CogFont.display(18))
                        .tracking(2)
                        .textCase(.uppercase)
                        .foregroundStyle(CogColor.signal)
                        .padding(.horizontal, 8)
                        .padding(.vertical, 3)
                        .background(CogColor.paper.opacity(0.88))
                        .overlay(Rectangle().stroke(CogColor.signal, lineWidth: 2))
                        .rotationEffect(.degrees(-10))
                        .opacity(max(0.35, 1 - t * 0.75))
                }
            }
            .scaleEffect(scale)
            .rotationEffect(.radians(tilt))
            .position(x: x, y: y)

            Text(piece.code)
                .font(CogFont.label(8))
                .tracking(0.6)
                .foregroundStyle(
                    (piece.isDirty ? CogColor.signal : CogColor.secondary)
                        .opacity(max(0.35, 1 - t))
                )
                .position(x: tagX, y: tagY)
                .allowsHitTesting(false)
        }
        .accessibilityHidden(true)
    }

    private func rimAngle(delta: Double) -> Double {
        kind == .top ? (.pi / 2 + delta) : (-.pi / 2 + delta)
    }

    private func wheelCenter(in size: CGSize, radius: CGFloat) -> CGPoint {
        if kind == .top {
            return CGPoint(x: size.width / 2, y: stageY(in: size) - radius)
        }
        return CGPoint(x: size.width / 2, y: stageY(in: size) + radius)
    }

    private func angleFor(index: Int) -> Double {
        -Double(index) * stepBase
    }

    private func normalizedDelta(_ value: Double) -> Double {
        var v = value.truncatingRemainder(dividingBy: 2 * Double.pi)
        if v > Double.pi { v -= 2 * Double.pi }
        if v < -Double.pi { v += 2 * Double.pi }
        return v
    }

    private func syncAngleToSelection(animated: Bool) {
        guard let index = selectedIndex else { return }
        applyAngle(-angleFor(index: index), animated: animated)
    }

    private func select(index: Int, animated: Bool) {
        guard pieces.indices.contains(index) else { return }
        selectedID = pieces[index].id
        applyAngle(-angleFor(index: index), animated: animated)
        onLand()
    }

    private func applyAngle(_ target: Double, animated: Bool) {
        if animated && !reduceMotion {
            withAnimation(.easeOut(duration: 0.35)) {
                angle = target
                dragAngle = 0
            }
        } else {
            angle = target
            dragAngle = 0
        }
    }

    private func animateSpin(to targetID: UUID) {
        guard let index = pieces.firstIndex(where: { $0.id == targetID }) else { return }
        inertiaTask?.cancel()
        spinTask?.cancel()

        let baseTarget = -angleFor(index: index)
        let revolutions = kind == .top ? -(.pi * 2.0) : -(.pi * 2.4)
        let target = baseTarget + revolutions
        let start = angle + dragAngle
        dragAngle = 0
        angle = start
        lastTickIndex = Int((start / stepBase).rounded())

        if reduceMotion {
            angle = baseTarget
            selectedID = targetID
            onLand()
            return
        }

        let duration = spinDuration
        spinTask = Task { @MainActor in
            let startDate = Date()
            while !Task.isCancelled {
                let elapsed = Date().timeIntervalSince(startDate)
                let t = min(1, elapsed / duration)
                let eased = 1 - pow(1 - t, 3)
                angle = start + (target - start) * eased

                let tickIndex = Int((angle / stepBase).rounded())
                if tickIndex != lastTickIndex {
                    lastTickIndex = tickIndex
                    onToothTick()
                }

                if t >= 1 {
                    angle = baseTarget
                    selectedID = targetID
                    onLand()
                    break
                }
                try? await Task.sleep(nanoseconds: 16_000_000)
            }
        }
    }

    private func dragGesture(radius: CGFloat) -> some Gesture {
        DragGesture(minimumDistance: 8)
            .onChanged { value in
                guard !isSpinning, !pieces.isEmpty else { return }
                inertiaTask?.cancel()
                dragAngle = Double(value.translation.width / max(radius, 1)) * 1.1
                velocity = Double(value.velocity.width / max(radius, 1))
            }
            .onEnded { _ in
                guard !isSpinning, !pieces.isEmpty else { return }
                angle += dragAngle
                dragAngle = 0
                startInertia()
            }
    }

    private func startInertia() {
        inertiaTask?.cancel()
        var v = velocity
        inertiaTask = Task { @MainActor in
            while !Task.isCancelled {
                angle += v / 60
                v *= 0.94
                if abs(v) < 0.04 {
                    snapToNearest()
                    break
                }
                try? await Task.sleep(nanoseconds: 16_000_000)
            }
        }
    }

    private func snapToNearest() {
        guard !pieces.isEmpty else { return }
        let index = Int(((-angle / stepBase).rounded()))
        let wrapped = ((index % pieces.count) + pieces.count) % pieces.count
        select(index: wrapped, animated: true)
    }
}

private struct GearOutline: Shape {
    var center: CGPoint
    var radius: CGFloat
    var toothCount: Int

    func path(in rect: CGRect) -> Path {
        var path = Path()
        let teeth = max(toothCount, 12)
        let outer = radius
        let inner = radius - 8
        for i in 0..<teeth {
            let a0 = (Double(i) / Double(teeth)) * 2 * Double.pi
            let a1 = (Double(i) + 0.40) / Double(teeth) * 2 * Double.pi
            let a2 = (Double(i) + 0.60) / Double(teeth) * 2 * Double.pi
            let a3 = (Double(i) + 1.0) / Double(teeth) * 2 * Double.pi
            let points: [(CGFloat, Double)] = [
                (outer, a0), (outer, a1), (inner, a1), (inner, a2), (outer, a2), (outer, a3)
            ]
            for (j, item) in points.enumerated() {
                let p = CGPoint(
                    x: center.x + cos(item.1) * item.0,
                    y: center.y + sin(item.1) * item.0
                )
                if i == 0 && j == 0 {
                    path.move(to: p)
                } else {
                    path.addLine(to: p)
                }
            }
        }
        path.closeSubpath()
        return path
    }
}

private struct PointerMark: Shape {
    func path(in rect: CGRect) -> Path {
        var path = Path()
        path.move(to: CGPoint(x: rect.midX, y: rect.minY))
        path.addLine(to: CGPoint(x: rect.maxX, y: rect.maxY))
        path.addLine(to: CGPoint(x: rect.minX, y: rect.maxY))
        path.closeSubpath()
        return path
    }
}
