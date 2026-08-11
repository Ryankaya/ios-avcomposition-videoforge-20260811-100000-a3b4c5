import Foundation
import AVFoundation
import Combine

@MainActor
final class PreviewViewModel: ObservableObject {

    @Published private(set) var playerItem: AVPlayerItem?
    @Published private(set) var player: AVPlayer?
    @Published private(set) var isBuilding = false
    @Published private(set) var isPlaying = false
    @Published private(set) var currentTime: Double = 0
    @Published private(set) var duration: Double = 0
    @Published var errorMessage: String?

    private let builder = CompositionBuilder()
    private var timeObserver: Any?
    private var cancellables = Set<AnyCancellable>()

    func buildPreview(clips: [VideoClip], transitions: [TimelineTransition]) {
        guard !clips.isEmpty else { return }
        isBuilding = true
        errorMessage = nil

        Task {
            do {
                let result = try await builder.build(clips: clips, transitions: transitions)

                let item = AVPlayerItem(asset: result.composition)
                item.videoComposition = result.videoComposition
                item.audioMix = result.audioMix

                setupPlayer(with: item, duration: result.totalDuration.seconds)
            } catch {
                errorMessage = error.localizedDescription
            }
            isBuilding = false
        }
    }

    private func setupPlayer(with item: AVPlayerItem, duration dur: Double) {
        cleanupPlayer()

        let newPlayer = AVPlayer(playerItem: item)
        newPlayer.isMuted = false

        timeObserver = newPlayer.addPeriodicTimeObserver(
            forInterval: CMTime(seconds: 0.1, preferredTimescale: 600),
            queue: .main
        ) { [weak self] time in
            Task { @MainActor [weak self] in
                self?.currentTime = time.seconds
            }
        }

        NotificationCenter.default.addObserver(
            forName: .AVPlayerItemDidPlayToEndTime,
            object: item,
            queue: .main
        ) { [weak self] _ in
            Task { @MainActor [weak self] in
                self?.isPlaying = false
                self?.player?.seek(to: .zero)
            }
        }

        playerItem = item
        player = newPlayer
        self.duration = dur
        isPlaying = false
    }

    func togglePlayback() {
        guard let player else { return }
        if isPlaying {
            player.pause()
        } else {
            if currentTime >= duration - 0.1 {
                player.seek(to: .zero)
            }
            player.play()
        }
        isPlaying = !isPlaying
    }

    func seek(to fraction: Double) {
        guard let player else { return }
        let time = CMTime(seconds: fraction * duration, preferredTimescale: 600)
        player.seek(to: time, toleranceBefore: .zero, toleranceAfter: .zero)
    }

    func reset() {
        cleanupPlayer()
        playerItem = nil
        player = nil
        isBuilding = false
        isPlaying = false
        currentTime = 0
        duration = 0
    }

    private func cleanupPlayer() {
        player?.pause()
        if let observer = timeObserver {
            player?.removeTimeObserver(observer)
        }
        timeObserver = nil
        NotificationCenter.default.removeObserver(self, name: .AVPlayerItemDidPlayToEndTime, object: playerItem)
    }

}
