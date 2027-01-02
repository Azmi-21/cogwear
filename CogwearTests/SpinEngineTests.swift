import XCTest
@testable import Cogwear

final class SpinEngineTests: XCTestCase {
    func testPickSkipsCurrentAndDirty() {
        let pieces = [
            snap(id: id(1), kind: .top, dirty: false),
            snap(id: id(2), kind: .top, dirty: false),
            snap(id: id(3), kind: .top, dirty: true)
        ]
        var rng = SeededGenerator(seed: 42)
        let pick = SpinEngine.pickRandom(
            pieces: pieces,
            kind: .top,
            currentID: id(1),
            held: false,
            generator: &rng
        )
        XCTAssertEqual(pick.pieceID, id(2))
        XCTAssertEqual(pick.reason, .none)
    }

    func testHoldKeepsCurrent() {
        let pieces = [
            snap(id: id(1), kind: .bottom, dirty: false),
            snap(id: id(2), kind: .bottom, dirty: false)
        ]
        var rng = SeededGenerator(seed: 1)
        let pick = SpinEngine.pickRandom(
            pieces: pieces,
            kind: .bottom,
            currentID: id(1),
            held: true,
            generator: &rng
        )
        XCTAssertEqual(pick.pieceID, id(1))
        XCTAssertEqual(pick.reason, .held)
    }

    func testInsufficientPieces() {
        let pieces = [snap(id: id(1), kind: .top, dirty: false)]
        var rng = SeededGenerator(seed: 1)
        let pick = SpinEngine.pickRandom(
            pieces: pieces,
            kind: .top,
            currentID: id(1),
            held: false,
            generator: &rng
        )
        XCTAssertEqual(pick.reason, .insufficientPieces)
    }

    func testAllOtherDirty() {
        let pieces = [
            snap(id: id(1), kind: .top, dirty: false),
            snap(id: id(2), kind: .top, dirty: true)
        ]
        var rng = SeededGenerator(seed: 1)
        let pick = SpinEngine.pickRandom(
            pieces: pieces,
            kind: .top,
            currentID: id(1),
            held: false,
            generator: &rng
        )
        XCTAssertEqual(pick.reason, .allOtherDirty)
        XCTAssertTrue(SpinEngine.canSpin(pieces: pieces, kind: .top, held: false))
    }

    func testAllDirtyBothKinds() {
        let pieces = [
            snap(id: id(1), kind: .top, dirty: true),
            snap(id: id(2), kind: .top, dirty: true),
            snap(id: id(3), kind: .bottom, dirty: true),
            snap(id: id(4), kind: .bottom, dirty: true)
        ]
        var rng = SeededGenerator(seed: 1)
        let top = SpinEngine.pickRandom(
            pieces: pieces, kind: .top, currentID: id(1), held: false, generator: &rng
        )
        let bottom = SpinEngine.pickRandom(
            pieces: pieces, kind: .bottom, currentID: id(3), held: false, generator: &rng
        )
        XCTAssertEqual(top.reason, .allOtherDirty)
        XCTAssertEqual(bottom.reason, .allOtherDirty)
        XCTAssertTrue(SpinEngine.activePieces(pieces, kind: .top).allSatisfy(\.isDirty))
        XCTAssertTrue(SpinEngine.activePieces(pieces, kind: .bottom).allSatisfy(\.isDirty))
    }

    private func id(_ value: Int) -> UUID {
        UUID(uuidString: String(format: "00000000-0000-0000-0000-%012d", value))!
    }

    private func snap(id: UUID, kind: PieceKind, dirty: Bool) -> PieceSnapshot {
        PieceSnapshot(
            id: id,
            kind: kind,
            isDirty: dirty,
            isArchived: false
        )
    }
}

struct SeededGenerator: RandomNumberGenerator {
    private var state: UInt64
    init(seed: UInt64) { state = seed }
    mutating func next() -> UInt64 {
        state &+= 0x9E3779B97F4A7C15
        var z = state
        z = (z ^ (z >> 30)) &* 0xBF58476D1CE4E5B9
        z = (z ^ (z >> 27)) &* 0x94D049BB133111EB
        return z ^ (z >> 31)
    }
}
