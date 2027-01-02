import PhotosUI
import SwiftData
import SwiftUI
import UIKit

struct AddPieceFlowView: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(\.modelContext) private var modelContext
    @Query private var allPieces: [Piece]

    /// Called after the sheet should close. `didSave` is true when at least one piece was saved.
    var onFinished: (_ didSave: Bool) -> Void = { _ in }

    @State private var pickerItems: [PhotosPickerItem] = []
    @State private var queue: [UIImage] = []
    @State private var showCamera = false
    @State private var cameraImage: UIImage?
    @State private var draft: ReviewDraft?
    @State private var isProcessing = false
    @State private var permissionMessage: String?
    @State private var openLibrary = false
    @State private var savedCount = 0
    @State private var cutOutError: String?

    var body: some View {
        NavigationStack {
            ZStack {
                CogColor.paper.ignoresSafeArea()
                if let draft {
                    ReviewPieceView(
                        draft: draft,
                        existingCodes: allPieces.map(\.code),
                        onSave: { saved in
                            save(saved)
                            savedCount += 1
                            self.draft = nil
                            advanceQueue()
                        },
                        onSkip: {
                            self.draft = nil
                            advanceQueue()
                        }
                    )
                } else {
                    intake
                }
            }
            .navigationTitle(draft == nil ? "Add" : "Review")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Close") { finish(didSave: savedCount > 0) }
                }
            }
            .photosPicker(
                isPresented: $openLibrary,
                selection: $pickerItems,
                maxSelectionCount: 12,
                matching: .images
            )
            .onChange(of: pickerItems) { _, items in
                Task { await loadPickerItems(items) }
            }
            .fullScreenCover(isPresented: $showCamera) {
                CameraPicker(image: $cameraImage)
                    .ignoresSafeArea()
            }
            .onChange(of: cameraImage) { _, image in
                guard let image else { return }
                queue.append(image)
                cameraImage = nil
                advanceQueue()
            }
            .alert(
                "Permission needed",
                isPresented: Binding(
                    get: { permissionMessage != nil },
                    set: { if !$0 { permissionMessage = nil } }
                )
            ) {
                Button("Open Settings") {
                    if let url = URL(string: UIApplication.openSettingsURLString) {
                        UIApplication.shared.open(url)
                    }
                }
                Button("Cancel", role: .cancel) {}
            } message: {
                Text(permissionMessage ?? "")
            }
            .overlay {
                if isProcessing {
                    ProgressView("Cutting out")
                        .padding(20)
                        .background(CogColor.panel)
                        .overlay(Rectangle().stroke(CogColor.hairline, lineWidth: 1))
                }
            }
        }
        .interactiveDismissDisabled(isProcessing)
    }

    private var intake: some View {
        VStack(spacing: 20) {
            Text("Photograph a garment on a clear background, or pick several from your library.")
                .font(CogFont.mono(14))
                .foregroundStyle(CogColor.secondary)
                .multilineTextAlignment(.center)
                .padding(.horizontal, 24)

            if let cutOutError {
                Text(cutOutError)
                    .font(CogFont.mono(12))
                    .foregroundStyle(CogColor.signal)
                    .multilineTextAlignment(.center)
                    .padding(.horizontal, 24)
            }

            Button("Take photo") {
                if UIImagePickerController.isSourceTypeAvailable(.camera) {
                    showCamera = true
                } else {
                    permissionMessage = "Camera is unavailable on this device. Pick from the library instead."
                }
            }
            .buttonStyle(SignalButtonStyle())
            .padding(.horizontal, 24)

            Button("Choose from library") {
                openLibrary = true
            }
            .buttonStyle(PanelButtonStyle())
            .padding(.horizontal, 24)

            Spacer()
        }
        .padding(.top, 40)
    }

    private func finish(didSave: Bool) {
        dismiss()
        onFinished(didSave)
    }

    private func loadPickerItems(_ items: [PhotosPickerItem]) async {
        isProcessing = false
        var images: [UIImage] = []
        for item in items {
            if let data = try? await item.loadTransferable(type: Data.self),
               let image = UIImage(data: data) {
                images.append(image)
            }
        }
        await MainActor.run {
            queue.append(contentsOf: images)
            pickerItems = []
            advanceQueue()
        }
    }

    private func advanceQueue() {
        guard draft == nil else { return }
        guard !queue.isEmpty else {
            if savedCount > 0 {
                finish(didSave: true)
            }
            return
        }
        let next = queue.removeFirst()
        Task { await process(next) }
    }

    private func process(_ image: UIImage) async {
        await MainActor.run {
            isProcessing = true
            cutOutError = nil
        }
        let original = image.normalizedOrientation()
        var cut = original
        var usedOriginal = false
        do {
            cut = try await BackgroundRemover.cutOut(from: original)
        } catch {
            usedOriginal = true
            cut = original
            await MainActor.run {
                cutOutError = "Couldn't cut out the background on that photo. You can still save the full image."
            }
        }
        let analysis = GarmentAnalyzer.analyze(cut)
        let draft = ReviewDraft(
            original: original,
            cutOut: cut,
            usedOriginal: usedOriginal,
            kind: analysis.kind,
            name: "",
            brand: "",
            centerLineX: analysis.centerLineX,
            spanWidth: analysis.spanWidth,
            hemY: analysis.hemY,
            dominantColorHex: analysis.dominantColorHex,
            lightness: analysis.lightness
        )
        await MainActor.run {
            isProcessing = false
            self.draft = draft
        }
    }

    private func save(_ draft: ReviewDraft) {
        let code = CodeAllocator.nextCode(kind: draft.kind, existingCodes: allPieces.map(\.code))
        let cutName = ImageStore.makeFileName(prefix: "cut")
        let originalName = ImageStore.makeFileName(prefix: "orig")
        try? ImageStore.save(draft.cutOut, fileName: cutName)
        try? ImageStore.save(draft.original, fileName: originalName)
        let brand = draft.brand.trimmingCharacters(in: .whitespacesAndNewlines)
        let name = draft.name.trimmingCharacters(in: .whitespacesAndNewlines)
        let piece = Piece(
            kind: draft.kind,
            code: code,
            name: name.isEmpty ? code : name,
            brand: brand.isEmpty ? nil : brand,
            cutOutFileName: cutName,
            originalFileName: originalName,
            dominantColorHex: draft.dominantColorHex,
            lightness: draft.lightness,
            centerLineX: draft.centerLineX,
            spanWidth: draft.spanWidth,
            hemY: draft.hemY
        )
        modelContext.insert(piece)
        try? modelContext.save()
    }
}

struct ReviewDraft {
    var original: UIImage
    var cutOut: UIImage
    var usedOriginal: Bool
    var kind: PieceKind
    var name: String
    var brand: String
    var centerLineX: Double
    var spanWidth: Double
    var hemY: Double
    var dominantColorHex: Int
    var lightness: Double
}

private extension UIImage {
    func normalizedOrientation() -> UIImage {
        guard imageOrientation != .up else { return self }
        let format = UIGraphicsImageRendererFormat()
        format.scale = scale
        format.opaque = false
        let renderer = UIGraphicsImageRenderer(size: size, format: format)
        return renderer.image { _ in
            draw(in: CGRect(origin: .zero, size: size))
        }
    }
}
