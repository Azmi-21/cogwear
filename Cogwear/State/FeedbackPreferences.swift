import Foundation
import Observation

@Observable
final class FeedbackPreferences {
    var soundsEnabled: Bool {
        didSet { UserDefaults.standard.set(soundsEnabled, forKey: Keys.sounds) }
    }

    var shakeToSpin: Bool {
        didSet { UserDefaults.standard.set(shakeToSpin, forKey: Keys.shake) }
    }

    init() {
        soundsEnabled = UserDefaults.standard.object(forKey: Keys.sounds) as? Bool ?? true
        shakeToSpin = UserDefaults.standard.object(forKey: Keys.shake) as? Bool ?? true
    }

    private enum Keys {
        static let sounds = "cogwear.soundsEnabled"
        static let shake = "cogwear.shakeToSpin"
    }
}
