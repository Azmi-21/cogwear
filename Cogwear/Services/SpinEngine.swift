import Foundation

struct PieceSnapshot: Equatable, Identifiable, Sendable {
    let id: UUID
    let kind: PieceKind
    let code: String
    let name: String
    let isDirty: Bool
    let isArchived: Bool
    let lightness: Double
    let dominantColorHex: Int
}

enum SpinSkipReason: Equatable, Sendable {
    case none
    case allOtherDirty
    case insufficientPieces
    case held
}

struct SpinPick: Equatable, Sendable {
    let pieceID: UUID?
    let reason: SpinSkipReason
}

enum SpinEngine {
    static func activePieces(_ pieces: [PieceSnapshot], kind: PieceKind) -> [PieceSnapshot] {
        pieces.filter { $0.kind == kind && !$0.isArchived }
    }

    static func cleanPieces(_ pieces: [PieceSnapshot], kind: PieceKind) -> [PieceSnapshot] {
        activePieces(pieces, kind: kind).filter { !$0.isDirty }
    }

    static func cleanCombinationCount(tops: [PieceSnapshot], bottoms: [PieceSnapshot]) -> Int {
        cleanPieces(tops, kind: .top).count * cleanPieces(bottoms, kind: .bottom).count
    }

    /// Spin is offered when the wheel has at least two active pieces and is not held.
    static func canSpin(pieces: [PieceSnapshot], kind: PieceKind, held: Bool) -> Bool {
        if held { return false }
        return activePieces(pieces, kind: kind).count >= 2
    }

    static func canHold(pieces: [PieceSnapshot], kind: PieceKind) -> Bool {
        activePieces(pieces, kind: kind).count >= 2
    }

    /// Picks a random clean piece other than `currentID` when possible.
    static func pickRandom(
        pieces: [PieceSnapshot],
        kind: PieceKind,
        currentID: UUID?,
        held: Bool,
        generator: inout some RandomNumberGenerator
    ) -> SpinPick {
        if held {
            return SpinPick(pieceID: currentID, reason: .held)
        }

        let active = activePieces(pieces, kind: kind)
        guard active.count >= 2 else {
            return SpinPick(pieceID: currentID, reason: .insufficientPieces)
        }

        let cleanAlternatives = active.filter { !$0.isDirty && $0.id != currentID }
        if cleanAlternatives.isEmpty {
            let others = active.filter { $0.id != currentID }
            if !others.isEmpty, others.allSatisfy(\.isDirty) {
                return SpinPick(pieceID: currentID, reason: .allOtherDirty)
            }
            return SpinPick(pieceID: currentID, reason: .insufficientPieces)
        }

        let choice = cleanAlternatives.randomElement(using: &generator)!
        return SpinPick(pieceID: choice.id, reason: .none)
    }
}
