import Foundation
import AVFoundation

@MainActor
final class ExportViewModel: ObservableObject {

    @Published private(set) var exportState: ExportState = .idle
    @Published var showShareSheet = false
    @Published var savedToPhotos = false
    @Published var errorMessage: String?

    private let builder = CompositionBuilder()
    private let exportService = ExportService()

    func startExport(clips: [VideoClip], transitions: [TimelineTransition]) {
        guard case .idle = exportState else { return }
        exportState = .exporting(progress: 0)

        Task {
            do {
                let result = try await builder.build(clips: clips, transitions: transitions)

                let url = try await exportService.export(
                    composition: result.composition,
                    videoComposition: result.videoComposition,
                    audioMix: result.audioMix,
                    progressHandler: { [weak self] progress in
                        Task { @MainActor [weak self] in
                            self?.exportState = .exporting(progress: progress)
                        }
                    }
                )

                exportState = .completed(url: url)
            } catch {
                exportState = .failed(message: error.localizedDescription)
            }
        }
    }

    func saveToPhotos() {
        guard let url = exportState.completedURL else { return }

        Task {
            do {
                try await exportService.saveToPhotoLibrary(url: url)
                savedToPhotos = true
            } catch {
                errorMessage = error.localizedDescription
            }
        }
    }

    func reset() {
        exportState = .idle
        showShareSheet = false
        savedToPhotos = false
        errorMessage = nil
    }

    var exportedURL: URL? {
        exportState.completedURL
    }

    var exportProgress: Float {
        if case .exporting(let p) = exportState { return p }
        return 0
    }
}
