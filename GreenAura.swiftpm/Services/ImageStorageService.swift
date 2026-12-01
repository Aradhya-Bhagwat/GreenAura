import Foundation
import Observation
import UIKit

/// Persists compressed JPEG photos and lightweight thumbnails on disk rather than keeping UIImages in memory.
@Observable
@MainActor
final class ImageStorageService {
    private let fileManager = FileManager.default
    private var memoryCache: [String: UIImage] = [:]

    private var photosDirectory: URL {
        let base = fileManager.urls(for: .applicationSupportDirectory, in: .userDomainMask).first
            ?? fileManager.temporaryDirectory
        let dir = base.appendingPathComponent("GreenAuraPhotos", isDirectory: true)
        if !fileManager.fileExists(atPath: dir.path) {
            try? fileManager.createDirectory(at: dir, withIntermediateDirectories: true)
        }
        return dir
    }

    func saveImage(_ image: UIImage) -> String? {
        let resized = resizeIfNeeded(image, maxDimension: 1200)
        guard let data = resized.jpegData(compressionQuality: 0.8) else {
            GreenAuraLog.persistence.error("Failed encoding JPEG image.")
            return nil
        }

        let filename = "\(UUID().uuidString).jpg"
        let url = photosDirectory.appendingPathComponent(filename)
        do {
            try data.write(to: url, options: .atomic)
            memoryCache[filename] = resized
            return filename
        } catch {
            GreenAuraLog.persistence.error("Failed saving photo to disk: \(error.localizedDescription)")
            return nil
        }
    }

    func loadImage(named filename: String?) -> UIImage? {
        guard let filename, !filename.isEmpty else { return nil }
        if let cached = memoryCache[filename] {
            return cached
        }
        let url = photosDirectory.appendingPathComponent(filename)
        guard let image = UIImage(contentsOfFile: url.path) else { return nil }
        memoryCache[filename] = image
        return image
    }

    func deleteImage(named filename: String?) {
        guard let filename, !filename.isEmpty else { return }
        memoryCache.removeValue(forKey: filename)
        let url = photosDirectory.appendingPathComponent(filename)
        try? fileManager.removeItem(at: url)
    }

    func deleteAllImages() {
        memoryCache.removeAll()
        if fileManager.fileExists(atPath: photosDirectory.path) {
            try? fileManager.removeItem(at: photosDirectory)
        }
    }

    private func resizeIfNeeded(_ image: UIImage, maxDimension: CGFloat) -> UIImage {
        let size = image.size
        let maxSide = max(size.width, size.height)
        guard maxSide > maxDimension, maxSide > 0 else { return image }

        let scale = maxDimension / maxSide
        let targetSize = CGSize(width: size.width * scale, height: size.height * scale)
        let renderer = UIGraphicsImageRenderer(size: targetSize)
        return renderer.image { _ in
            image.draw(in: CGRect(origin: .zero, size: targetSize))
        }
    }
}
