import SwiftUI

struct WheelPiece: Identifiable, Equatable {
    let id: UUID
    let code: String
    let fileName: String
    let isDirty: Bool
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
    var isHeld: Bool = false
    var onToothTick: () -> Void
    var onLand: () -> Void
    var onTapEmpty: () -> Void

    @State private var angle: Double = 0
    @State private var dragAngle: Double = 0
    @State private var velocity: Double = 0
    @State private var lastDragSample: (time: Date, translation: CGFloat)?
    @State private var inertiaTask: Task<Void, Never>?
    @State private var spinTask: Task<Void, Never>?
    @State private var lastTickIndex: Int = 0
    @State private var isDragging = false

    private var stepBase: Double {
        2 * .pi / Double(max(pieces.count, 7))
    }

    var body: some View {
        GeometryReader { geo in
            let pitch = min(geo.size.width * 0.72, max(geo.size.height * 0.85, 180))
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
                        if abs(delta) < 1.55 {
                            garment(piece: piece, delta: delta, radius: radius, pitch: pitch, center: center)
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
                    .allowsHitTesting(false)
                    .accessibilityHidden(true)
            }
            .contentShape(Rectangle())
            .gesture(dragGesture(radius: radius, center: center))
            .accessibilityElement(children: .ignore)
            .accessibilityLabel(kind == .top ? "Tops wheel" : "Bottoms wheel")
            .accessibilityValue(selectedPiece?.accessibilityLabel ?? "Empty")
            .accessibilityAdjustableAction { direction in
                guard !pieces.isEmpty, !isSpinning, !isHeld else { return }
                guard let current = selectedIndex else { return }
                let next = direction == .increment
                    ? (current + 1) % pieces.count
                    : (current - 1 + pieces.count) % pieces.count
                select(index: next, animated: !reduceMotion)
            }
        }
        .clipped()
        .onAppear { syncAngleToSelection(animated: false) }
        .onChange(of: selectedID) { _, _ in
            guard !isSpinning, !isDragging else { return }
            syncAngleToSelection(animated: !reduceMotion)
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
        .onChange(of: isHeld) { _, held in
            if held {
                inertiaTask?.cancel()
                syncAngleToSelection(animated: !reduceMotion)
            }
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
        kind == .top ? size.height * 0.90 : size.height * 0.10
    }

    private func garment(piece: WheelPiece, delta: Double, radius: CGFloat, pitch: CGFloat, center: CGPoint) -> some View {
        let t = min(1, abs(delta) / 1.15)
        let scale = max(0.42, 1.0 - 0.4 * t)
        let opacity = max(0.18, 1.0 - 0.72 * t)
        let tilt = delta * 0.28
        let itemAngle = rimAngle(delta: delta)
        let boxW = (kind == .top ? 0.78 : 0.62) * pitch
        let boxH = (kind == .top ? 1.02 : 1.22) * pitch
        let anchorX = max(0.05, min(piece.centerLineX, 0.95))
        let rimX = center.x + CGFloat(cos(itemAngle)) * radius
        let rimY = center.y + CGFloat(sin(itemAngle)) * radius
        let x = rimX + (0.5 - anchorX) * boxW * scale * 0.35
        let y = kind == .top ? rimY - boxH * scale * 0.5 : rimY + boxH * scale * 0.5
        let tagX = kind == .top ? x : x + boxW * scale * 0.52
        let tagY = kind == .top ? y - boxH * scale * 0.52 : y - boxH * scale * 0.34

        return ZStack {
            ZStack {
                GarmentImageView(fileName: piece.fileName, showsShadow: t < 0.22)
                    .frame(width: boxW, height: boxH)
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
        }
        .allowsHitTesting(false)
        .accessibilityHidden(true)
    }

    private var swipeSign: Double { kind == .top ? -1 : 1 }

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
        let id = pieces[index].id
        let alreadyShowing = id == selectedID
        selectedID = id
        applyAngle(-angleFor(index: index), animated: animated)
        if !alreadyShowing {
            onLand()
        }
    }

    private func applyAngle(_ target: Double, animated: Bool) {
        if animated && !reduceMotion {
            withAnimation(.interpolatingSpring(stiffness: 170, damping: 22)) {
                angle = target
                dragAngle = 0
            }
        } else {
            var transaction = Transaction()
            transaction.disablesAnimations = true
            withTransaction(transaction) {
                angle = target
                dragAngle = 0
            }
        }
    }

    private func animateSpin(to targetID: UUID) {
        guard let index = pieces.firstIndex(where: { $0.id == targetID }) else { return }
        inertiaTask?.cancel()
        spinTask?.cancel()

        let baseTarget = -angleFor(index: index)
        let start = angle + dragAngle
        dragAngle = 0
        angle = start
        lastTickIndex = Int((start / stepBase).rounded())

        // Extra turns must be whole revolutions so the eased end matches the selected piece.
        let extraTurns = kind == .top ? 1.0 : 2.0
        var target = baseTarget
        while target > start {
            target -= 2 * .pi
        }
        target -= extraTurns * 2 * .pi

        if reduceMotion {
            angle = baseTarget
            selectedID = targetID
            onLand()
            return
        }

        let duration = max(spinDuration, 0.8)
        spinTask = Task { @MainActor in
            let startDate = Date()
            while !Task.isCancelled {
                let elapsed = Date().timeIntervalSince(startDate)
                let t = min(1, elapsed / duration)
                let eased = 1 - pow(1 - t, 4)
                angle = start + (target - start) * eased

                let tickIndex = Int((angle / stepBase).rounded())
                if tickIndex != lastTickIndex {
                    lastTickIndex = tickIndex
                    onToothTick()
                }

                if t >= 1 {
                    withAnimation(.interpolatingSpring(stiffness: 190, damping: 24)) {
                        angle = baseTarget
                    }
                    selectedID = targetID
                    onLand()
                    break
                }
                try? await Task.sleep(nanoseconds: 8_000_000)
            }
        }
    }

    private func indexNear(point: CGPoint, center: CGPoint) -> Int? {
        guard !pieces.isEmpty else { return nil }
        let dx = Double(point.x - center.x)
        let dy = Double(point.y - center.y)
        guard hypot(dx, dy) > 8 else { return nil }
        let touchAngle = atan2(dy, dx)

        var bestIndex = 0
        var bestDelta = Double.greatestFiniteMagnitude
        for index in pieces.indices {
            let delta = normalizedDelta(angleFor(index: index) + angle + dragAngle)
            let pieceAngle = rimAngle(delta: delta)
            let gap = abs(normalizedDelta(touchAngle - pieceAngle))
            if gap < bestDelta {
                bestDelta = gap
                bestIndex = index
            }
        }
        return bestDelta < 0.65 ? bestIndex : nil
    }

    private func dragGesture(radius: CGFloat, center: CGPoint) -> some Gesture {
        DragGesture(minimumDistance: 0)
            .onChanged { value in
                guard !isSpinning, !pieces.isEmpty else { return }
                let travel = hypot(value.translation.width, value.translation.height)
                guard travel > 6 else { return }

                isDragging = true
                inertiaTask?.cancel()
                spinTask?.cancel()

                var transaction = Transaction()
                transaction.disablesAnimations = true
                withTransaction(transaction) {
                    dragAngle = swipeSign * Double(value.translation.width / max(radius, 1)) * 1.25
                }

                let now = Date()
                if let last = lastDragSample {
                    let dt = now.timeIntervalSince(last.time)
                    if dt > 0.008 {
                        let dx = value.translation.width - last.translation
                        velocity = swipeSign * Double(dx / max(radius, 1) / dt)
                        lastDragSample = (now, value.translation.width)
                    }
                } else {
                    lastDragSample = (now, value.translation.width)
                }
            }
            .onEnded { value in
                guard !isSpinning else { return }
                if pieces.isEmpty {
                    let travel = hypot(value.translation.width, value.translation.height)
                    if travel < 10 { onTapEmpty() }
                    return
                }

                let travel = hypot(value.translation.width, value.translation.height)
                if travel < 10 {
                    dragAngle = 0
                    lastDragSample = nil
                    isDragging = false
                    if isHeld {
                        syncAngleToSelection(animated: true)
                        return
                    }
                    if let index = indexNear(point: value.location, center: center) {
                        select(index: index, animated: true)
                    }
                    return
                }

                if isHeld {
                    angle += dragAngle
                    dragAngle = 0
                    lastDragSample = nil
                    isDragging = false
                    syncAngleToSelection(animated: true)
                    return
                }

                let predicted = value.predictedEndTranslation.width
                let flick = swipeSign * Double((predicted - value.translation.width) / max(radius, 1)) * 2.2
                if abs(flick) > abs(velocity) {
                    velocity = flick
                }
                velocity = max(min(velocity, 18), -18)

                angle += dragAngle
                dragAngle = 0
                lastDragSample = nil
                startInertia()
            }
    }

    private func startInertia() {
        inertiaTask?.cancel()
        var v = velocity
        let friction = 0.965
        let stop = 0.08
        inertiaTask = Task { @MainActor in
            var lastTick = Date()
            while !Task.isCancelled {
                let now = Date()
                let dt = min(max(now.timeIntervalSince(lastTick), 1.0 / 240.0), 1.0 / 30.0)
                lastTick = now

                angle += v * dt
                v *= pow(friction, dt * 60)

                let tickIndex = Int((angle / stepBase).rounded())
                if tickIndex != lastTickIndex {
                    lastTickIndex = tickIndex
                    onToothTick()
                }

                if abs(v) < stop {
                    snapToNearest()
                    break
                }
                try? await Task.sleep(nanoseconds: 8_000_000)
            }
            isDragging = false
        }
    }

    private func snapToNearest() {
        guard !pieces.isEmpty else { return }
        if isHeld {
            isDragging = false
            syncAngleToSelection(animated: true)
            return
        }
        var bestIndex = 0
        var bestDelta = Double.greatestFiniteMagnitude
        for index in pieces.indices {
            let delta = abs(normalizedDelta(angle + angleFor(index: index)))
            if delta < bestDelta {
                bestDelta = delta
                bestIndex = index
            }
        }
        isDragging = false
        select(index: bestIndex, animated: true)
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
