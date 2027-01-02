import Foundation
import Observation

@Observable
final class SpinSession {
    var selectedTopID: UUID?
    var selectedBottomID: UUID?
    var holdTop = false
    var holdBottom = false

    func select(topID: UUID?, bottomID: UUID?) {
        if let topID { selectedTopID = topID }
        if let bottomID { selectedBottomID = bottomID }
    }
}
