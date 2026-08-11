import Foundation
import AVFoundation
import Photos

actor ExportService {

    func export(
        composition: AVMutableComposition,
        videoComposition: AVVideoComposition,
        audioMix: AVAudioMix,
        progressHandler: @escaping @Sendable (Float) -> Void
    ) async throws -> URL {
        let outputURL = FileManager.default.temporaryDirectory
            .appendingPathComponent("videoforge_export_\(UUID().uuidString).mp4")

        try? FileManager.default.removeItem(at: outputURL)

        guard let session = AVAssetExportSession(
            asset: composition,
            presetName: AVAssetExportPreset1280x720
        ) else {
            throw ExportError.sessionCreationFailed
        }

        session.outputURL = outputURL
        session.outputFileType = .mp4
        session.videoComposition = videoComposition
        session.audioMix = audioMix
        session.shouldOptimizeForNetworkUse = true

        // Poll progress
        let progressTask = Task {
            while !Task.isCancelled {
                try? await Task.sleep(nanoseconds: 100_000_000)
                progressHandler(session.progress)
            }
        }

        await session.export()
        progressTask.cancel()

        switch session.status {
        case .completed:
            return outputURL
        case .failed:
            throw session.error ?? ExportError.unknown
        case .cancelled:
            throw ExportError.cancelled
        default:
            throw ExportError.unknown
        }
    }

    func saveToPhotoLibrary(url: URL) async throws {
        let status = await PHPhotoLibrary.requestAuthorization(for: .addOnly)
        guard status == .authorized || status == .limited else {
            throw ExportError.photoLibraryDenied
        }

        try await PHPhotoLibrary.shared().performChanges {
            PHAssetChangeRequest.creationRequestForAssetFromVideo(atFileURL: url)
        }
    }
}

enum ExportError: LocalizedError {
    case sessionCreationFailed
    case cancelled
    case photoLibraryDenied
    case unknown

    var errorDescription: String? {
        switch self {
        case .sessionCreationFailed: return "Could not create export session."
        case .cancelled: return "Export was cancelled."
        case .photoLibraryDenied: return "Photo library access is required to save."
        case .unknown: return "An unknown export error occurred."
        }
    }
}
