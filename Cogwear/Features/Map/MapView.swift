import SwiftUI
import SwiftData

struct MapView: View {
    @Environment(SpinSession.self) private var session
    @Environment(\.modelContext) private var modelContext
    @Query(filter: #Predicate<Piece> { !$0.isArchived }, sort: \Piece.code)
    private var pieces: [Piece]
    @Query private var wears: [WearEntry]

    private let cell: CGFloat = 44
    private let header: CGFloat = 56

    private var tops: [Piece] { pieces.filter { $0.kind == .top } }
    private var bottoms: [Piece] { pieces.filter { $0.kind == .bottom } }

    private var wornPairs: Set<PairKey> {
        Set(wears.compactMap { entry in
            guard let t = entry.top?.id, let b = entry.bottom?.id else { return nil }
            return PairKey(top: t, bottom: b)
        })
    }

    private var todayPair: PairKey? {
        let day = DayKey.startOfDay(.now)
        guard let entry = wears.first(where: { $0.day == day }),
              let t = entry.top?.id,
              let b = entry.bottom?.id else { return nil }
        return PairKey(top: t, bottom: b)
    }

    var body: some View {
        NavigationStack {
            ZStack {
                CogColor.paper.ignoresSafeArea()
                if tops.isEmpty || bottoms.isEmpty {
                    Text("Add tops and bottoms to fill the map")
                        .font(CogFont.mono(14))
                        .foregroundStyle(CogColor.secondary)
                        .padding()
                } else {
                    ScrollView([.horizontal, .vertical]) {
                        LazyVStack(alignment: .leading, spacing: 0, pinnedViews: [.sectionHeaders]) {
                            Section {
                                ForEach(tops, id: \.id) { top in
                                    HStack(spacing: 0) {
                                        rowHeader(top)
                                            .frame(width: header, height: cell)
                                        ForEach(bottoms, id: \.id) { bottom in
                                            cellView(top: top, bottom: bottom)
                                                .frame(width: cell, height: cell)
                                        }
                                    }
                                }
                            } header: {
                                HStack(spacing: 0) {
                                    Color.clear.frame(width: header, height: header)
                                    ForEach(bottoms, id: \.id) { bottom in
                                        columnHeader(bottom)
                                            .frame(width: cell, height: header)
                                    }
                                }
                                .background(CogColor.paper)
                            }
                        }
                    }
                }
            }
            .navigationTitle("Map")
            .navigationBarTitleDisplayMode(.inline)
        }
    }

    private func rowHeader(_ top: Piece) -> some View {
        VStack(spacing: 2) {
            Circle().fill(top.dominantColor).frame(width: 12, height: 12)
            Text(top.code)
                .font(CogFont.label(8))
                .tracking(0.8)
                .foregroundStyle(CogColor.ink)
                .lineLimit(1)
                .minimumScaleFactor(0.6)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(CogColor.panel)
        .overlay(Rectangle().stroke(CogColor.hairline, lineWidth: 1))
        .accessibilityLabel("Top \(top.code)")
    }

    private func columnHeader(_ bottom: Piece) -> some View {
        VStack(spacing: 2) {
            Circle().fill(bottom.dominantColor).frame(width: 12, height: 12)
            Text(bottom.code)
                .font(CogFont.label(8))
                .tracking(0.8)
                .foregroundStyle(CogColor.ink)
                .lineLimit(1)
                .minimumScaleFactor(0.6)
                .rotationEffect(.degrees(-60))
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(CogColor.panel)
        .overlay(Rectangle().stroke(CogColor.hairline, lineWidth: 1))
        .accessibilityLabel("Bottom \(bottom.code)")
    }

    private func cellView(top: Piece, bottom: Piece) -> some View {
        let key = PairKey(top: top.id, bottom: bottom.id)
        let worn = wornPairs.contains(key)
        let isToday = todayPair == key
        let isCurrent = session.selectedTopID == top.id && session.selectedBottomID == bottom.id
        let dirty = top.isDirty || bottom.isDirty

        return Button {
            session.select(topID: top.id, bottomID: bottom.id)
        } label: {
            ZStack {
                HStack(spacing: 0) {
                    top.dominantColor
                    bottom.dominantColor
                }
                .opacity(dirty ? 0.28 : 1)

                if worn {
                    Circle()
                        .fill(CogColor.ink)
                        .frame(width: 6, height: 6)
                        .accessibilityHidden(true)
                }
            }
            .overlay {
                if isToday {
                    Rectangle().stroke(CogColor.signal, lineWidth: 2)
                } else if isCurrent {
                    Rectangle().stroke(CogColor.ink, lineWidth: 2)
                } else {
                    Rectangle().stroke(CogColor.hairline, lineWidth: 1)
                }
            }
        }
        .buttonStyle(.plain)
        .accessibilityLabel(cellLabel(top: top, bottom: bottom, worn: worn, isToday: isToday, dirty: dirty))
        .accessibilityAddTraits(isCurrent ? .isSelected : [])
    }

    private func cellLabel(top: Piece, bottom: Piece, worn: Bool, isToday: Bool, dirty: Bool) -> String {
        var parts = ["\(top.code) with \(bottom.code)"]
        if worn { parts.append("worn before") }
        if isToday { parts.append("today") }
        if dirty { parts.append("includes dirty piece") }
        return parts.joined(separator: ", ")
    }
}

private struct PairKey: Hashable {
    let top: UUID
    let bottom: UUID
}
