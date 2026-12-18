import Foundation
import AVFoundation
import CryptoKit

final class VideoTranscoder {
    static let shared = VideoTranscoder()
    private let fm = FileManager.default
    private let cacheDir: URL

    private init() {
        cacheDir = fm.temporaryDirectory.appendingPathComponent("AirTransferVideoCache", isDirectory: true)
        try? fm.createDirectory(at: cacheDir, withIntermediateDirectories: true)
    }

    func transcodedMP4URL(for sourceURL: URL, cacheKey: String? = nil, completion: @escaping (URL?) -> Void) {
        let keySource = cacheKey ?? "\(sourceURL.path)_\((try? fm.attributesOfItem(atPath: sourceURL.path)[.size] as? Int64) ?? 0)"
        let digest = SHA256.hash(data: Data(keySource.utf8)).map { String(format: "%02x", $0) }.joined()
        let outURL = cacheDir.appendingPathComponent("\(digest).mp4")

        if fm.fileExists(atPath: outURL.path) {
            completion(outURL)
            return
        }

        let asset = AVURLAsset(url: sourceURL)
        // AVAssetExportPreset1280x720 guarantees H.264 + AAC .mp4 output compatible with all desktop browsers
        let preset = AVAssetExportPreset1280x720
        guard let exporter = AVAssetExportSession(asset: asset, presetName: preset) else {
            completion(nil)
            return
        }

        let tempOut = cacheDir.appendingPathComponent("\(UUID().uuidString).mp4")
        exporter.outputURL = tempOut
        exporter.outputFileType = .mp4
        exporter.shouldOptimizeForNetworkUse = true

        exporter.exportAsynchronously { [weak self] in
            guard let self = self else { return }
            if exporter.status == .completed {
                try? self.fm.removeItem(at: outURL)
                try? self.fm.moveItem(at: tempOut, to: outURL)
                completion(outURL)
            } else {
                try? self.fm.removeItem(at: tempOut)
                completion(nil)
            }
        }
    }
}
