import SwiftUI
import AVFoundation
import AVKit

struct PreviewView: View {

    @ObservedObject var viewModel: PreviewViewModel
    @ObservedObject var timelineVM: TimelineViewModel
    @State private var isScrubbing = false

    var body: some View {
        NavigationView {
            ZStack {
                Color.black.ignoresSafeArea()

                if timelineVM.timelineClips.isEmpty {
                    emptyState
                } else {
                    VStack(spacing: 0) {
                        videoPlayerSection
                        Divider().background(Color.gray.opacity(0.3))
                        controlsSection
                        compositionInfoSection
                    }
                }
            }
            .navigationTitle("Preview")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button {
                        viewModel.buildPreview(clips: timelineVM.timelineClips, transitions: timelineVM.transitions)
                    } label: {
                        Image(systemName: "arrow.clockwise")
                    }
                    .disabled(viewModel.isBuilding || timelineVM.timelineClips.isEmpty)
                }
            }
            .alert("Error", isPresented: Binding(
                get: { viewModel.errorMessage != nil },
                set: { if !$0 { viewModel.errorMessage = nil } }
            )) {
                Button("OK") { viewModel.errorMessage = nil }
            } message: {
                Text(viewModel.errorMessage ?? "")
            }
        }
    }

    private var emptyState: some View {
        VStack(spacing: 16) {
            Image(systemName: "play.rectangle")
                .font(.system(size: 64))
                .foregroundColor(.secondary)
            Text("No Timeline")
                .font(.title2.bold())
                .foregroundColor(.white)
            Text("Build your timeline first, then return here to preview.")
                .font(.callout)
                .foregroundColor(.secondary)
                .multilineTextAlignment(.center)
                .padding(.horizontal, 40)
        }
    }

    private var videoPlayerSection: some View {
        ZStack {
            Color.black

            if viewModel.isBuilding {
                VStack(spacing: 16) {
                    ProgressView()
                        .tint(.orange)
                        .scaleEffect(1.5)
                    Text("Building composition…")
                        .font(.callout)
                        .foregroundColor(.secondary)
                }
            } else if let player = viewModel.player {
                VideoPlayerRepresentable(player: player)
                    .aspectRatio(9/16, contentMode: .fit)
            } else {
                VStack(spacing: 12) {
                    Image(systemName: "film")
                        .font(.system(size: 48))
                        .foregroundColor(.secondary)
                    Text("Tap Rebuild to generate preview")
                        .font(.callout)
                        .foregroundColor(.secondary)
                }
            }
        }
        .frame(maxWidth: .infinity)
        .frame(height: 320)
    }

    private var controlsSection: some View {
        VStack(spacing: 12) {
            HStack {
                Text(formatTime(viewModel.currentTime))
                    .font(.caption.monospacedDigit())
                    .foregroundColor(.secondary)

                GeometryReader { geo in
                    ZStack(alignment: .leading) {
                        Capsule()
                            .fill(Color.white.opacity(0.15))
                            .frame(height: 4)

                        Capsule()
                            .fill(Color.orange)
                            .frame(
                                width: viewModel.duration > 0
                                    ? geo.size.width * CGFloat(viewModel.currentTime / viewModel.duration)
                                    : 0,
                                height: 4
                            )
                    }
                    .contentShape(Rectangle())
                    .gesture(
                        DragGesture(minimumDistance: 0)
                            .onChanged { value in
                                isScrubbing = true
                                let fraction = max(0, min(1, value.location.x / geo.size.width))
                                viewModel.seek(to: fraction)
                            }
                            .onEnded { _ in isScrubbing = false }
                    )
                }
                .frame(height: 24)

                Text(formatTime(viewModel.duration))
                    .font(.caption.monospacedDigit())
                    .foregroundColor(.secondary)
            }
            .padding(.horizontal)
            .padding(.top, 12)

            HStack(spacing: 36) {
                Button {
                    viewModel.seek(to: 0)
                } label: {
                    Image(systemName: "backward.end.fill")
                        .font(.title2)
                        .foregroundColor(viewModel.player != nil ? .white : .secondary)
                }
                .disabled(viewModel.player == nil)

                Button {
                    viewModel.togglePlayback()
                } label: {
                    Image(systemName: viewModel.isPlaying ? "pause.circle.fill" : "play.circle.fill")
                        .font(.system(size: 52))
                        .foregroundColor(viewModel.player != nil ? .orange : .secondary)
                }
                .disabled(viewModel.player == nil || viewModel.isBuilding)

                Button {
                    viewModel.seek(to: 1)
                } label: {
                    Image(systemName: "forward.end.fill")
                        .font(.title2)
                        .foregroundColor(viewModel.player != nil ? .white : .secondary)
                }
                .disabled(viewModel.player == nil)
            }
            .padding(.bottom, 12)
        }
        .background(Color.white.opacity(0.04))
    }

    private var compositionInfoSection: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 12) {
                Text("Composition Details")
                    .font(.headline)
                    .foregroundColor(.white)

                InfoRow(label: "Clips", value: "\(timelineVM.timelineClips.count)")
                InfoRow(label: "Transitions", value: "\(timelineVM.transitions.filter { $0.type != .none }.count)")
                InfoRow(label: "Render Size", value: "720×1280 (9:16)")
                InfoRow(label: "Frame Rate", value: "30 fps")
                InfoRow(label: "Total Duration", value: String(format: "%.1fs", viewModel.duration))

                Divider().background(Color.gray.opacity(0.3))

                Text("AVFoundation APIs Used")
                    .font(.subheadline.bold())
                    .foregroundColor(.orange)

                ForEach([
                    "AVMutableComposition",
                    "AVMutableCompositionTrack",
                    "AVVideoComposition",
                    "AVMutableVideoCompositionInstruction",
                    "AVVideoCompositionLayerInstruction",
                    "AVAssetImageGenerator"
                ], id: \.self) { api in
                    HStack(spacing: 8) {
                        Circle().fill(Color.orange).frame(width: 5, height: 5)
                        Text(api)
                            .font(.caption)
                            .foregroundColor(.secondary)
                    }
                }
            }
            .padding()
        }
    }

    private func formatTime(_ seconds: Double) -> String {
        let s = max(0, seconds)
        let m = Int(s) / 60
        let sec = Int(s) % 60
        let ms = Int((s - floor(s)) * 10)
        return String(format: "%d:%02d.%d", m, sec, ms)
    }
}

struct InfoRow: View {
    let label: String
    let value: String

    var body: some View {
        HStack {
            Text(label)
                .font(.callout)
                .foregroundColor(.secondary)
            Spacer()
            Text(value)
                .font(.callout.bold())
                .foregroundColor(.white)
        }
    }
}

struct VideoPlayerRepresentable: UIViewRepresentable {
    let player: AVPlayer

    func makeUIView(context: Context) -> UIView {
        let view = PlayerView()
        view.player = player
        return view
    }

    func updateUIView(_ uiView: UIView, context: Context) {
        if let playerView = uiView as? PlayerView {
            playerView.player = player
        }
    }
}

final class PlayerView: UIView {
    override class var layerClass: AnyClass { AVPlayerLayer.self }

    var playerLayer: AVPlayerLayer { layer as! AVPlayerLayer }

    var player: AVPlayer? {
        get { playerLayer.player }
        set {
            playerLayer.player = newValue
            playerLayer.videoGravity = .resizeAspect
        }
    }
}
