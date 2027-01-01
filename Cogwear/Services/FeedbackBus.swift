import AVFoundation
import UIKit

final class FeedbackBus {
    static let shared = FeedbackBus()

    private let light = UIImpactFeedbackGenerator(style: .light)
    private let medium = UIImpactFeedbackGenerator(style: .medium)
    private var tickPlayer: AVAudioPlayer?
    private var landPlayer: AVAudioPlayer?
    private var didPrepareAudio = false

    var soundsEnabled = true

    private init() {
        light.prepare()
        medium.prepare()
    }

    func toothTick() {
        light.impactOccurred(intensity: 0.55)
        play(tickPlayer)
    }

    func landTap() {
        medium.impactOccurred(intensity: 0.9)
        play(landPlayer)
    }

    private func play(_ player: AVAudioPlayer?) {
        guard soundsEnabled else { return }
        prepareAudioIfNeeded()
        player?.currentTime = 0
        player?.play()
    }

    private func prepareAudioIfNeeded() {
        guard !didPrepareAudio else { return }
        didPrepareAudio = true
        tickPlayer = makePlayer(frequency: 880, duration: 0.018, volume: 0.18)
        landPlayer = makePlayer(frequency: 220, duration: 0.05, volume: 0.28)
        DispatchQueue.global(qos: .utility).async {
            try? AVAudioSession.sharedInstance().setCategory(.ambient, mode: .default)
            try? AVAudioSession.sharedInstance().setActive(true)
        }
    }

    private func makePlayer(frequency: Double, duration: Double, volume: Float) -> AVAudioPlayer? {
        let sampleRate = 22050.0
        let count = Int(sampleRate * duration)
        let dataSize = count * 2
        var data = Data()
        data.append(contentsOf: Array("RIFF".utf8))
        appendUInt32(&data, UInt32(36 + dataSize))
        data.append(contentsOf: Array("WAVEfmt ".utf8))
        appendUInt32(&data, 16)
        appendUInt16(&data, 1)
        appendUInt16(&data, 1)
        appendUInt32(&data, UInt32(sampleRate))
        appendUInt32(&data, UInt32(sampleRate * 2))
        appendUInt16(&data, 2)
        appendUInt16(&data, 16)
        data.append(contentsOf: Array("data".utf8))
        appendUInt32(&data, UInt32(dataSize))

        for i in 0..<count {
            let t = Double(i) / sampleRate
            let envelope = 1 - (Double(i) / Double(max(count, 1)))
            let sample = sin(2 * Double.pi * frequency * t) * envelope
            let value = Int16((max(-1.0, min(1.0, sample)) * Double(Int16.max) * 0.6).rounded())
            var le = value.littleEndian
            withUnsafeBytes(of: &le) { data.append(contentsOf: $0) }
        }

        let player = try? AVAudioPlayer(data: data)
        player?.volume = volume
        player?.prepareToPlay()
        return player
    }

    private func appendUInt16(_ data: inout Data, _ value: UInt16) {
        var le = value.littleEndian
        withUnsafeBytes(of: &le) { data.append(contentsOf: $0) }
    }

    private func appendUInt32(_ data: inout Data, _ value: UInt32) {
        var le = value.littleEndian
        withUnsafeBytes(of: &le) { data.append(contentsOf: $0) }
    }
}
