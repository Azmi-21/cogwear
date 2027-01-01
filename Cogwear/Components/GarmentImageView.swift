import SwiftUI

struct GarmentImageView: View {
    let fileName: String
    var showsShadow = true

    var body: some View {
        Group {
            if let image = ImageStore.loadUIImage(fileName: fileName) {
                Image(uiImage: image)
                    .resizable()
                    .scaledToFit()
            } else {
                RoundedRectangle(cornerRadius: 0)
                    .stroke(CogColor.hairline, lineWidth: 1)
                    .overlay {
                        Image(systemName: "hanger")
                            .foregroundStyle(CogColor.secondary)
                    }
            }
        }
        .shadow(color: showsShadow ? .black.opacity(0.18) : .clear, radius: showsShadow ? 8 : 0, y: showsShadow ? 4 : 0)
        .accessibilityHidden(true)
    }
}
