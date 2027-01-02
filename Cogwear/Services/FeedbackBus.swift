import AVFoundation
import UIKit

final class FeedbackBus {
    static let shared = FeedbackBus()

    private let light = UIImpactFeedbackGenerator(style: .light)
    private let medium = UIImpactFeedbackGenerator(style: .medium)
    private var tickPlayer: AVAudioPlayer?
    private var landPlayer: AVAudioPlayer?
    private var laundryPlayer: AVAudioPlayer?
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

    func laundryDone() {
        medium.impactOccurred(intensity: 1.0)
        play(laundryPlayer)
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
        tickPlayer = makePlayer(notes: [(880, 0.018)], volume: 0.18)
        landPlayer = makePlayer(notes: [(220, 0.05)], volume: 0.28)
        laundryPlayer = makePlayer(
            notes: [(523.25, 0.08), (659.25, 0.08), (783.99, 0.10), (1046.5, 0.18)],
            volume: 0.34
        )
        DispatchQueue.global(qos: .utility).async {
            try? AVAudioSession.sharedInstance().setCategory(.ambient, mode: .default)
            try? AVAudioSession.sharedInstance().setActive(true)
        }
    }

    private func makePlayer(notes: [(frequency: Double, duration: Double)], volume: Float) -> AVAudioPlayer? {
        let sampleRate = 22050.0
        let gap = 0.018
        let totalDuration = notes.reduce(0.0) { $0 + $1.duration } + Double(max(notes.count - 1, 0)) * gap
        let count = Int(sampleRate * totalDuration)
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

        var samples = [Int16](repeating: 0, count: count)
        var cursor = 0.0
        for note in notes {
            let start = Int(cursor * sampleRate)
            let length = Int(note.duration * sampleRate)
            for i in 0..<length {
                let idx = start + i
                guard idx < count else { break }
                let t = Double(i) / sampleRate
                let fade = min(1, Double(i) / (sampleRate * 0.01))
                let release = 1 - (Double(i) / Double(max(length, 1)))
                let envelope = fade * pow(release, 0.55)
                let sample = sin(2 * Double.pi * note.frequency * t) * envelope
                samples[idx] = Int16((max(-1.0, min(1.0, sample)) * Double(Int16.max) * 0.62).rounded())
            }
            cursor += note.duration + gap
        }

        for sample in samples {
            var le = sample.littleEndian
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
