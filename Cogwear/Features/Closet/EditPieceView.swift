import SwiftUI
import SwiftData

struct EditPieceView: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(\.modelContext) private var modelContext
    @Bindable var piece: Piece

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    GarmentImageView(fileName: piece.cutOutFileName)
                        .frame(height: 220)
                        .frame(maxWidth: .infinity)
                        .listRowBackground(CogColor.panel)
                }

                Section("Details") {
                    Picker("Type", selection: Binding(
                        get: { piece.kind },
                        set: { piece.kind = $0 }
                    )) {
                        ForEach(PieceKind.allCases) { kind in
                            Text(kind.sectionTitle).tag(kind)
                        }
                    }
                    TextField("Name", text: $piece.name)
                    TextField("Brand", text: Binding(
                        get: { piece.brand ?? "" },
                        set: { piece.brand = $0.isEmpty ? nil : $0 }
                    ))
                    TextField("Code", text: $piece.code)
                        .textInputAutocapitalization(.characters)
                }

                Section("State") {
                    Toggle("Dirty", isOn: $piece.isDirty)
                    Toggle("Archived", isOn: $piece.isArchived)
                }
            }
            .scrollContentBackground(.hidden)
            .background(CogColor.paper)
            .navigationTitle(piece.code)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Done") {
                        try? modelContext.save()
                        dismiss()
                    }
                }
            }
        }
    }
}
