import Foundation

enum CodeAllocator {
    static func nextCode(kind: PieceKind, existingCodes: [String]) -> String {
        let prefix = kind.codePrefix
        let numbers = existingCodes.compactMap { code -> Int? in
            let parts = code.split(separator: "-")
            guard parts.count == 2, parts[0] == prefix else { return nil }
            return Int(parts[1])
        }
        let next = (numbers.max() ?? 0) + 1
        return String(format: "%@-%02d", prefix, next)
    }
}
