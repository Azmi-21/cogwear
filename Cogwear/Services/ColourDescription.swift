import Foundation

enum ColourDescription {
    static func describe(topLightness: Double, bottomLightness: Double) -> String {
        let topDark = topLightness < 0.45
        let bottomDark = bottomLightness < 0.45
        let delta = abs(topLightness - bottomLightness)

        if topDark && bottomDark {
            return "all dark"
        }
        if !topDark && !bottomDark {
            if delta < 0.12 {
                return "tonal"
            }
            return "all light"
        }
        if !topDark && bottomDark {
            return "light over dark"
        }
        return "dark over light"
    }
}
