import Foundation
import AVFoundation
import UIKit

final class BackgroundKeepAliveManager {
    static let shared = BackgroundKeepAliveManager()
    private var audioPlayer: AVAudioPlayer?
    private var bgTask: UIBackgroundTaskIdentifier = .invalid

    private init() {}

    func start() {
        startAudioKeepAlive()
        beginBackgroundTaskIfNeeded()
    }

    func stop() {
        audioPlayer?.stop()
        audioPlayer = nil
        endBackgroundTask()
    }

    func beginBackgroundTaskIfNeeded() {
        guard bgTask == .invalid else { return }
        bgTask = UIApplication.shared.beginBackgroundTask(withName: "AirTransferServer") { [weak self] in
            self?.endBackgroundTask()
        }
    }

    func endBackgroundTask() {
        if bgTask != .invalid {
            UIApplication.shared.endBackgroundTask(bgTask)
            bgTask = .invalid
        }
    }

    private func startAudioKeepAlive() {
        guard audioPlayer == nil else {
            audioPlayer?.play()
            return
        }
        do {
            let session = AVAudioSession.sharedInstance()
            try session.setCategory(.playback, mode: .default, options: [.mixWithOthers])
            try session.setActive(true)
            let wavData = Self.makeSilentWavData()
            let player = try AVAudioPlayer(data: wavData)
            player.numberOfLoops = -1
            player.volume = 0.0
            player.prepareToPlay()
            player.play()
            self.audioPlayer = player
        } catch {
            // Audio session failed; backgroundTask still provides short grace window
        }
    }

    /// Generates a tiny 1-second silent PCM WAV header + zeroed samples in memory.
    private static func makeSilentWavData() -> Data {
        let sampleRate: UInt32 = 8000
        let numSamples: UInt32 = 8000
        let dataSize = numSamples * 2
        var data = Data()
        data.append(contentsOf: "RIFF".utf8)
        data.append(uint32LE: 36 + dataSize)
        data.append(contentsOf: "WAVE".utf8)
        data.append(contentsOf: "fmt ".utf8)
        data.append(uint32LE: 16)
        data.append(uint16LE: 1) // PCM
        data.append(uint16LE: 1) // Mono
        data.append(uint32LE: sampleRate)
        data.append(uint32LE: sampleRate * 2)
        data.append(uint16LE: 2)
        data.append(uint16LE: 16)
        data.append(contentsOf: "data".utf8)
        data.append(uint32LE: dataSize)
        data.append(Data(count: Int(dataSize)))
        return data
    }
}

private extension Data {
    mutating func append(uint32LE value: UInt32) {
        var v = value.littleEndian
        Swift.withUnsafeBytes(of: &v) { append(contentsOf: $0) }
    }

    mutating func append(uint16LE value: UInt16) {
        var v = value.littleEndian
        Swift.withUnsafeBytes(of: &v) { append(contentsOf: $0) }
    }
}
