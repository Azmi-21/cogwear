import Foundation
import Observation

@Observable
final class SpinSession {
    var selectedTopID: UUID?
    var selectedBottomID: UUID?
    var holdTop = false
    var holdBottom = false
    var lastSkipMessage: String?
    var undoWear: WearLogUndo?

    func select(topID: UUID?, bottomID: UUID?) {
        if let topID { selectedTopID = topID }
        if let bottomID { selectedBottomID = bottomID }
    }

    func clearUndo() {
        undoWear = nil
    }
}
