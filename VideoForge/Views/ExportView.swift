import SwiftUI

struct ExportView: View {

    @ObservedObject var viewModel: ExportViewModel
    @ObservedObject var timelineVM: TimelineViewModel
    @State private var showShareSheet = false
    @State private var exportedURL: URL?

    var body: some View {
        NavigationView {
            ZStack {
                Color.black.ignoresSafeArea()

                ScrollView {
                    VStack(spacing: 24) {
                        exportCard
                        settingsCard
                        apiInfoCard
                    }
                    .padding()
                }
            }
            .navigationTitle("Export")
            .navigationBarTitleDisplayMode(.inline)
        }
        .sheet(isPresented: $showShareSheet) {
            if let url = exportedURL {
                ShareSheet(activityItems: [url])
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
        .alert("Saved!", isPresented: $viewModel.savedToPhotos) {
            Button("OK") {}
        } message: {
            Text("Your composition was saved to Photos.")
        }
    }

    private var exportCard: some View {
        VStack(spacing: 20) {
            switch viewModel.exportState {
            case .idle:
                VStack(spacing: 12) {
                    Image(systemName: "film.stack.fill")
                        .font(.system(size: 56))
                        .foregroundStyle(LinearGradient(colors: [.orange, .red], startPoint: .top, endPoint: .bottom))

                    Text("Export Composition")
                        .font(.title2.bold())
                        .foregroundColor(.white)

                    Text("Renders your timeline to an MP4 using AVAssetExportSession with your chosen video composition.")
                        .font(.callout)
                        .foregroundColor(.secondary)
                        .multilineTextAlignment(.center)

                    if timelineVM.timelineClips.isEmpty {
                        Text("Build a timeline before exporting.")
                            .font(.callout)
                            .foregroundColor(.orange)
                    } else {
                        Button {
                            viewModel.startExport(clips: timelineVM.timelineClips, transitions: timelineVM.transitions)
                        } label: {
                            Label("Export MP4", systemImage: "square.and.arrow.up")
                                .font(.headline)
                                .foregroundColor(.white)
                                .frame(maxWidth: .infinity)
                                .padding()
                                .background(LinearGradient(colors: [.orange, .red], startPoint: .leading, endPoint: .trailing))
                                .cornerRadius(14)
                        }
                    }
                }

            case .exporting(let progress):
                VStack(spacing: 16) {
                    Image(systemName: "gear.badge")
                        .font(.system(size: 48))
                        .foregroundColor(.orange)
                        .rotationEffect(.degrees(Double(progress) * 360))
                        .animation(.linear(duration: 1).repeatForever(autoreverses: false), value: progress)

                    Text("Exporting…")
                        .font(.headline)
                        .foregroundColor(.white)

                    ProgressView(value: progress)
                        .tint(.orange)
                        .frame(maxWidth: .infinity)

                    Text(String(format: "%.0f%%", progress * 100))
                        .font(.caption.monospacedDigit())
                        .foregroundColor(.secondary)
                }

            case .completed:
                VStack(spacing: 16) {
                    Image(systemName: "checkmark.circle.fill")
                        .font(.system(size: 64))
                        .foregroundColor(.green)

                    Text("Export Complete!")
                        .font(.title2.bold())
                        .foregroundColor(.white)

                    HStack(spacing: 12) {
                        Button {
                            exportedURL = viewModel.exportedURL
                            showShareSheet = true
                        } label: {
                            Label("Share", systemImage: "square.and.arrow.up")
                                .font(.headline)
                                .foregroundColor(.white)
                                .frame(maxWidth: .infinity)
                                .padding()
                                .background(Color.blue)
                                .cornerRadius(12)
                        }

                        Button {
                            viewModel.saveToPhotos()
                        } label: {
                            Label("Save to Photos", systemImage: "photo.badge.plus")
                                .font(.headline)
                                .foregroundColor(.white)
                                .frame(maxWidth: .infinity)
                                .padding()
                                .background(Color.green)
                                .cornerRadius(12)
                        }
                    }

                    Button {
                        viewModel.reset()
                    } label: {
                        Text("Export Again")
                            .font(.callout)
                            .foregroundColor(.secondary)
                    }
                }

            case .failed(let message):
                VStack(spacing: 12) {
                    Image(systemName: "exclamationmark.triangle.fill")
                        .font(.system(size: 48))
                        .foregroundColor(.red)

                    Text("Export Failed")
                        .font(.headline)
                        .foregroundColor(.white)

                    Text(message)
                        .font(.callout)
                        .foregroundColor(.secondary)
                        .multilineTextAlignment(.center)

                    Button {
                        viewModel.reset()
                    } label: {
                        Text("Try Again")
                            .foregroundColor(.orange)
                    }
                }
            }
        }
        .padding(24)
        .background(Color.white.opacity(0.05))
        .cornerRadius(20)
    }

    private var settingsCard: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Export Settings")
                .font(.headline)
                .foregroundColor(.white)

            ExportSettingRow(icon: "film", label: "Container", value: "MPEG-4 (.mp4)")
            ExportSettingRow(icon: "video", label: "Preset", value: "1280×720 (AVAssetExportPreset1280x720)")
            ExportSettingRow(icon: "arrow.triangle.2.circlepath", label: "Encoding", value: "H.264 + AAC")
            ExportSettingRow(icon: "network", label: "Network Optimized", value: "Yes (shouldOptimizeForNetworkUse)")
        }
        .padding()
        .background(Color.white.opacity(0.04))
        .cornerRadius(16)
    }

    private var apiInfoCard: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("AVFoundation APIs")
                .font(.headline)
                .foregroundColor(.orange)

            let apis: [(String, String)] = [
                ("AVMutableComposition", "Multi-track container assembling clips in time"),
                ("AVMutableCompositionTrack", "Individual video/audio timeline tracks"),
                ("AVMutableVideoCompositionInstruction", "Per-segment compositing instruction"),
                ("AVVideoCompositionLayerInstruction", "Per-track opacity/transform ramps for transitions"),
                ("AVAssetExportSession", "Encodes and writes the composition to disk"),
                ("AVAssetWriter + CVPixelBuffer", "Frame-by-frame clip generation"),
                ("AVAssetImageGenerator", "Extracts thumbnail images from clip assets")
            ]

            ForEach(apis, id: \.0) { api, desc in
                VStack(alignment: .leading, spacing: 2) {
                    Text(api)
                        .font(.caption.bold())
                        .foregroundColor(.white)
                    Text(desc)
                        .font(.caption2)
                        .foregroundColor(.secondary)
                }
                .padding(8)
                .frame(maxWidth: .infinity, alignment: .leading)
                .background(Color.white.opacity(0.04))
                .cornerRadius(8)
            }
        }
        .padding()
        .background(Color.white.opacity(0.04))
        .cornerRadius(16)
    }
}

struct ExportSettingRow: View {
    let icon: String
    let label: String
    let value: String

    var body: some View {
        HStack(spacing: 10) {
            Image(systemName: icon)
                .foregroundColor(.orange)
                .frame(width: 20)
            Text(label)
                .font(.callout)
                .foregroundColor(.secondary)
            Spacer()
            Text(value)
                .font(.caption)
                .foregroundColor(.white)
                .multilineTextAlignment(.trailing)
        }
    }
}

struct ShareSheet: UIViewControllerRepresentable {
    let activityItems: [Any]

    func makeUIViewController(context: Context) -> UIActivityViewController {
        UIActivityViewController(activityItems: activityItems, applicationActivities: nil)
    }

    func updateUIViewController(_ uiViewController: UIActivityViewController, context: Context) {}
}
