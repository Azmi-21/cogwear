import Foundation

enum PieceKind: String, Codable, CaseIterable, Identifiable, Sendable {
    case top
    case bottom

    var id: String { rawValue }

    var codePrefix: String {
        switch self {
        case .top: "TP"
        case .bottom: "BT"
        }
    }

    var sectionTitle: String {
        switch self {
        case .top: "Tops"
        case .bottom: "Bottoms"
        }
    }
}
