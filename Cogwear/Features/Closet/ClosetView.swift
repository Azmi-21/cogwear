import SwiftUI
import SwiftData

struct ClosetView: View {
    @Environment(\.modelContext) private var modelContext
    @Query(filter: #Predicate<Piece> { !$0.isArchived }, sort: \Piece.code)
    private var pieces: [Piece]

    @State private var showAdd = false
    @State private var editing: Piece?
    @State private var confirmDelete: Piece?
    @State private var laundryUndoIDs: [UUID] = []
    @State private var showRemovePlaceholders = false

    private var tops: [Piece] { pieces.filter { $0.kind == .top } }
    private var bottoms: [Piece] { pieces.filter { $0.kind == .bottom } }
    private var dirtyCount: Int { pieces.filter(\.isDirty).count }
    private var hasPlaceholders: Bool { pieces.contains(where: \.isPlaceholder) }

    var body: some View {
        VStack(spacing: 0) {
            screenHeader

            List {
                if hasPlaceholders {
                    Section {
                        Button("Remove sample garments") {
                            showRemovePlaceholders = true
                        }
                        .foregroundStyle(CogColor.signal)
                        .font(CogFont.label(11))
                    }
                }

                section(title: PieceKind.top.sectionTitle, items: tops)
                section(title: PieceKind.bottom.sectionTitle, items: bottoms)
            }
            .listStyle(.plain)
            .scrollContentBackground(.hidden)
        }
        .background(CogColor.paper)
        .sheet(isPresented: $showAdd) { AddPieceFlowView() }
        .sheet(item: $editing) { piece in EditPieceView(piece: piece) }
        .confirmationDialog(
            "Delete \(confirmDelete?.code ?? "")?",
            isPresented: Binding(
                get: { confirmDelete != nil },
                set: { if !$0 { confirmDelete = nil } }
            ),
            titleVisibility: .visible
        ) {
            Button("Delete", role: .destructive) {
                if let confirmDelete { delete(confirmDelete) }
            }
            Button("Cancel", role: .cancel) { confirmDelete = nil }
        }
        .confirmationDialog(
            "Remove all sample garments?",
            isPresented: $showRemovePlaceholders,
            titleVisibility: .visible
        ) {
            Button("Remove samples", role: .destructive) {
                try? SampleDataSeeder.removePlaceholders(in: modelContext)
            }
            Button("Cancel", role: .cancel) {}
        }
        .overlay(alignment: .bottom) {
            if !laundryUndoIDs.isEmpty {
                HStack {
                    Text("Cleared \(laundryUndoIDs.count) dirty")
                        .font(CogFont.mono(13))
                    Spacer()
                    Button("Undo") { restoreDirty() }
                        .font(CogFont.label(11))
                        .tracking(2)
                        .textCase(.uppercase)
                        .foregroundStyle(CogColor.signal)
                        .frame(minWidth: 44, minHeight: 44)
                }
                .padding(12)
                .background(CogColor.panel)
                .cogHairlineBorder(1)
                .padding()
            }
        }
    }

    private var screenHeader: some View {
        HStack {
            Text("Closet")
                .font(CogFont.display(32))
                .foregroundStyle(CogColor.ink)
            Spacer()
            Button(dirtyCount == 0 ? "Laundry done" : "Laundry done (\(dirtyCount))") {
                markLaundryDone()
            }
            .buttonStyle(OutlinedInkButtonStyle())
            .disabled(dirtyCount == 0 && laundryUndoIDs.isEmpty)
            Button("+ Add") { showAdd = true }
                .buttonStyle(FilledInkButtonStyle())
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 10)
        .overlay(alignment: .bottom) {
            Rectangle().fill(CogColor.ink).frame(height: 1.5)
        }
    }

    @ViewBuilder
    private func section(title: String, items: [Piece]) -> some View {
        Section {
            if items.isEmpty {
                Text("No \(title.lowercased()) yet")
                    .foregroundStyle(CogColor.secondary)
                    .font(CogFont.mono(14))
            } else {
                ForEach(items, id: \.id) { piece in
                    Button { editing = piece } label: { ClosetRow(piece: piece) }
                        .buttonStyle(.plain)
                        .swipeActions(edge: .trailing, allowsFullSwipe: false) {
                            Button(role: .destructive) { confirmDelete = piece } label: {
                                Label("Delete", systemImage: "trash")
                            }
                            Button {
                                piece.isArchived = true
                                try? modelContext.save()
                            } label: {
                                Label("Archive", systemImage: "archivebox")
                            }
                        }
                        .swipeActions(edge: .leading) {
                            Button {
                                piece.isDirty.toggle()
                                try? modelContext.save()
                            } label: {
                                Label(piece.isDirty ? "Clean" : "Dirty", systemImage: "drop")
                            }
                            .tint(CogColor.signal)
                        }
                }
            }
        } header: {
            Text(title)
                .cogLabelStyle(11)
        }
    }

    private func delete(_ piece: Piece) {
        ImageStore.delete(fileName: piece.cutOutFileName)
        ImageStore.delete(fileName: piece.originalFileName)
        modelContext.delete(piece)
        try? modelContext.save()
        confirmDelete = nil
    }

    private func markLaundryDone() {
        let dirty = pieces.filter(\.isDirty)
        guard !dirty.isEmpty else { return }
        laundryUndoIDs = dirty.map(\.id)
        for piece in dirty { piece.isDirty = false }
        try? modelContext.save()
    }

    private func restoreDirty() {
        let ids = Set(laundryUndoIDs)
        for piece in pieces where ids.contains(piece.id) {
            piece.isDirty = true
        }
        try? modelContext.save()
        laundryUndoIDs = []
    }
}

private struct ClosetRow: View {
    let piece: Piece

    var body: some View {
        HStack(spacing: 14) {
            GarmentImageView(fileName: piece.cutOutFileName)
                .frame(width: 56, height: 68)
                .padding(6)
                .background(CogColor.panel)
                .cogHairlineBorder(1)

            VStack(alignment: .leading, spacing: 4) {
                Text(piece.code)
                    .font(CogFont.display(28))
                    .foregroundStyle(CogColor.ink)
                Text(piece.name)
                    .font(CogFont.mono(14))
                    .foregroundStyle(CogColor.ink)
                HStack(spacing: 8) {
                    Text("Worn \(piece.timesWorn)×")
                        .font(CogFont.label(10))
                        .tracking(1.6)
                        .foregroundStyle(CogColor.secondary)
                    if piece.isDirty {
                        Text("Dirty")
                            .font(CogFont.label(10))
                            .tracking(1.6)
                            .foregroundStyle(CogColor.signal)
                    }
                }
            }
            Spacer()
        }
        .padding(.vertical, 6)
        .accessibilityElement(children: .combine)
        .accessibilityLabel(piece.accessibilityLabel + ", worn \(piece.timesWorn) times")
    }
}
