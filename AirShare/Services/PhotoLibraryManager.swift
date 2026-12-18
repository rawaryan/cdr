import Foundation
import Photos
import UIKit

struct PhotoPageResponse: Codable {
    let items: [PhotoAssetItem]
    let hasMore: Bool
}

struct PhotoAssetItem: Codable, Identifiable {
    let id: String
    let filename: String
    let isVideo: Bool
    let duration: String
}

final class PhotoLibraryManager {
    static let shared = PhotoLibraryManager()
    private let imageManager = PHCachingImageManager()

    private init() {}

    func requestAuthorizationIfNeeded(completion: @escaping (Bool) -> Void) {
        let status = PHPhotoLibrary.authorizationStatus(for: .readWrite)
        switch status {
        case .authorized, .limited:
            completion(true)
        case .notDetermined:
            PHPhotoLibrary.requestAuthorization(for: .readWrite) { newStatus in
                completion(newStatus == .authorized || newStatus == .limited)
            }
        default:
            completion(false)
        }
    }

    func fetchAssets(offset: Int, limit: Int, completion: @escaping (Result<PhotoPageResponse, Error>) -> Void) {
        requestAuthorizationIfNeeded { granted in
            guard granted else {
                completion(.failure(NSError(
                    domain: "AirShare",
                    code: 403,
                    userInfo: [NSLocalizedDescriptionKey: "Photo Library permission denied. Enable it in iPhone Settings > AirShare > Photos."]
                )))
                return
            }

            let options = PHFetchOptions()
            options.sortDescriptors = [NSSortDescriptor(key: "creationDate", ascending: false)]
            let result = PHAsset.fetchAssets(with: options)
            let total = result.count
            guard offset < total else {
                completion(.success(PhotoPageResponse(items: [], hasMore: false)))
                return
            }

            let end = min(offset + limit, total)
            var items: [PhotoAssetItem] = []
            for idx in offset..<end {
                let asset = result.object(at: idx)
                let resources = PHAssetResource.assetResources(for: asset)
                let filename = resources.first?.originalFilename ?? "media_\(idx)"
                let isVideo = asset.mediaType == .video
                let durStr = isVideo ? Self.formatDuration(asset.duration) : ""
                items.append(PhotoAssetItem(
                    id: asset.localIdentifier,
                    filename: filename,
                    isVideo: isVideo,
                    duration: durStr
                ))
            }
            completion(.success(PhotoPageResponse(items: items, hasMore: end < total)))
        }
    }

    func fetchThumbnail(assetId: String, completion: @escaping (Data?) -> Void) {
        let assets = PHAsset.fetchAssets(withLocalIdentifiers: [assetId], options: nil)
        guard let asset = assets.firstObject else {
            completion(nil)
            return
        }
        let options = PHImageRequestOptions()
        options.deliveryMode = .highQualityFormat
        options.isNetworkAccessAllowed = true
        options.isSynchronous = false

        imageManager.requestImage(
            for: asset,
            targetSize: CGSize(width: 320, height: 320),
            contentMode: .aspectFill,
            options: options
        ) { image, _ in
            completion(image?.jpegData(compressionQuality: 0.78))
        }
    }

    func fetchFullAssetData(assetId: String, completion: @escaping ((Data, String, String)?) -> Void) {
        let assets = PHAsset.fetchAssets(withLocalIdentifiers: [assetId], options: nil)
        guard let asset = assets.firstObject else {
            completion(nil)
            return
        }
        let resources = PHAssetResource.assetResources(for: asset)
        guard let resource = resources.first(where: { $0.type == .photo || $0.type == .video || $0.type == .fullSizePhoto }) ?? resources.first else {
            completion(nil)
            return
        }

        let filename = resource.originalFilename
        let mime = NetworkHelpers.mimeType(for: filename)
        let options = PHAssetResourceRequestOptions()
        options.isNetworkAccessAllowed = true

        var buffer = Data()
        PHAssetResourceManager.default().requestData(for: resource, options: options) { chunk in
            buffer.append(chunk)
        } completionHandler: { error in
            if error != nil {
                completion(nil)
            } else {
                completion((buffer, filename, mime))
            }
        }
    }

    private static func formatDuration(_ seconds: TimeInterval) -> String {
        let s = Int(seconds.rounded())
        return String(format: "%d:%02d", s / 60, s % 60)
    }
}
