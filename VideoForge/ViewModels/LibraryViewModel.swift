import Foundation
import AVFoundation
import UIKit

@MainActor
final class LibraryViewModel: ObservableObject {

    @Published private(set) var clips: [VideoClip] = []
    @Published private(set) var generatingTheme: ClipTheme?
    @Published var errorMessage: String?

    private let generator = ClipGeneratorService()

    init() {
        clips = ClipTheme.allCases.map { VideoClip(theme: $0) }
    }

    func generateClip(for theme: ClipTheme) {
        guard generatingTheme == nil else { return }
        generatingTheme = theme

        Task {
            do {
                let duration = CMTime(seconds: 4, preferredTimescale: 600)
                let url = try await generator.generateClip(theme: theme, duration: duration)
                let thumbnail = await generateThumbnail(url: url)

                if let index = clips.firstIndex(where: { $0.theme == theme }) {
                    var updated = clips[index]
                    updated.fileURL = url
                    updated.thumbnail = thumbnail
                    updated.isGenerated = true
                    clips[index] = updated
                }
            } catch {
                errorMessage = error.localizedDescription
            }
            generatingTheme = nil
        }
    }

    func generateAll() {
        Task {
            for theme in ClipTheme.allCases {
                guard !clips.first(where: { $0.theme == theme })!.isGenerated else { continue }
                generatingTheme = theme
                do {
                    let duration = CMTime(seconds: 4, preferredTimescale: 600)
                    let url = try await generator.generateClip(theme: theme, duration: duration)
                    let thumbnail = await generateThumbnail(url: url)

                    if let index = clips.firstIndex(where: { $0.theme == theme }) {
                        var updated = clips[index]
                        updated.fileURL = url
                        updated.thumbnail = thumbnail
                        updated.isGenerated = true
                        clips[index] = updated
                    }
                } catch {
                    errorMessage = error.localizedDescription
                }
            }
            generatingTheme = nil
        }
    }

    private func generateThumbnail(url: URL) async -> UIImage? {
        return await Task.detached(priority: .utility) {
            let asset = AVURLAsset(url: url)
            let generator = AVAssetImageGenerator(asset: asset)
            generator.appliesPreferredTrackTransform = true
            generator.maximumSize = CGSize(width: 200, height: 356)

            let time = CMTime(seconds: 0.5, preferredTimescale: 600)
            do {
                if #available(iOS 16.0, *) {
                    let (image, _) = try await generator.image(at: time)
                    return UIImage(cgImage: image)
                } else {
                    var actualTime = CMTime.zero
                    let image = try generator.copyCGImage(at: time, actualTime: &actualTime)
                    return UIImage(cgImage: image)
                }
            } catch {
                return nil
            }
        }.value
    }

    func clip(for theme: ClipTheme) -> VideoClip? {
        clips.first { $0.theme == theme }
    }

    var generatedClips: [VideoClip] {
        clips.filter(\.isGenerated)
    }

    var allGenerated: Bool {
        clips.allSatisfy(\.isGenerated)
    }
}
