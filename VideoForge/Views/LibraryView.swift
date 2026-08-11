import SwiftUI
import AVFoundation

struct LibraryView: View {

    @ObservedObject var viewModel: LibraryViewModel
    @ObservedObject var timelineVM: TimelineViewModel

    let columns = [GridItem(.flexible()), GridItem(.flexible())]

    var body: some View {
        NavigationView {
            ZStack {
                Color.black.ignoresSafeArea()

                ScrollView {
                    VStack(spacing: 20) {
                        headerBanner

                        if !viewModel.allGenerated {
                            generateAllButton
                        }

                        LazyVGrid(columns: columns, spacing: 12) {
                            ForEach(viewModel.clips) { clip in
                                ClipCell(
                                    clip: clip,
                                    isGenerating: viewModel.generatingTheme == clip.theme,
                                    onGenerate: { viewModel.generateClip(for: clip.theme) },
                                    onAdd: { timelineVM.addClip(clip) }
                                )
                            }
                        }
                        .padding(.horizontal)
                    }
                    .padding(.bottom, 20)
                }
            }
            .navigationTitle("VideoForge")
            .navigationBarTitleDisplayMode(.large)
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

    private var headerBanner: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("AVMutableComposition")
                .font(.caption)
                .foregroundColor(.orange)
                .padding(.horizontal, 8)
                .padding(.vertical, 4)
                .background(Color.orange.opacity(0.15))
                .cornerRadius(6)

            Text("Generate procedural video clips, arrange them on a timeline, apply AVVideoCompositionLayerInstruction transitions, and export via AVAssetExportSession.")
                .font(.footnote)
                .foregroundColor(.secondary)
                .fixedSize(horizontal: false, vertical: true)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(.horizontal)
        .padding(.top, 8)
    }

    private var generateAllButton: some View {
        Button {
            viewModel.generateAll()
        } label: {
            HStack {
                if viewModel.generatingTheme != nil {
                    ProgressView().tint(.white)
                    Text("Generating \(viewModel.generatingTheme?.displayName ?? "")...")
                } else {
                    Image(systemName: "wand.and.stars")
                    Text("Generate All Clips")
                }
            }
            .font(.headline)
            .foregroundColor(.white)
            .frame(maxWidth: .infinity)
            .padding()
            .background(LinearGradient(colors: [.orange, .red], startPoint: .leading, endPoint: .trailing))
            .cornerRadius(14)
        }
        .disabled(viewModel.generatingTheme != nil)
        .padding(.horizontal)
    }
}

struct ClipCell: View {
    let clip: VideoClip
    let isGenerating: Bool
    let onGenerate: () -> Void
    let onAdd: () -> Void

    var body: some View {
        VStack(spacing: 8) {
            ZStack {
                RoundedRectangle(cornerRadius: 12)
                    .fill(Color(uiColor: clip.theme.colors.first ?? .gray).opacity(0.3))

                if let thumb = clip.thumbnail {
                    Image(uiImage: thumb)
                        .resizable()
                        .scaledToFill()
                        .frame(height: 140)
                        .clipped()
                        .cornerRadius(12)
                } else {
                    VStack(spacing: 8) {
                        Image(systemName: "film")
                            .font(.system(size: 32))
                            .foregroundColor(.secondary)
                        Text(clip.theme.displayName)
                            .font(.caption)
                            .foregroundColor(.secondary)
                    }
                }

                if isGenerating {
                    RoundedRectangle(cornerRadius: 12)
                        .fill(Color.black.opacity(0.6))
                    ProgressView()
                        .tint(.orange)
                        .scaleEffect(1.5)
                }

                if clip.isGenerated {
                    VStack {
                        HStack {
                            Spacer()
                            Image(systemName: "checkmark.circle.fill")
                                .foregroundColor(.green)
                                .padding(6)
                        }
                        Spacer()
                    }
                }
            }
            .frame(height: 140)

            HStack(spacing: 6) {
                if !clip.isGenerated {
                    Button(action: onGenerate) {
                        Label("Gen", systemImage: "wand.and.stars")
                            .font(.caption2)
                            .padding(.horizontal, 8)
                            .padding(.vertical, 5)
                            .background(Color.orange.opacity(0.8))
                            .foregroundColor(.white)
                            .cornerRadius(8)
                    }
                    .disabled(isGenerating)
                } else {
                    Button(action: onAdd) {
                        Label("Add", systemImage: "plus")
                            .font(.caption2)
                            .padding(.horizontal, 8)
                            .padding(.vertical, 5)
                            .background(Color.blue.opacity(0.8))
                            .foregroundColor(.white)
                            .cornerRadius(8)
                    }
                }

                Spacer()

                Text(clip.isGenerated ? "4s" : "—")
                    .font(.caption2)
                    .foregroundColor(.secondary)
            }

            Text(clip.theme.displayName)
                .font(.caption)
                .fontWeight(.medium)
                .foregroundColor(.white)
                .frame(maxWidth: .infinity, alignment: .leading)
        }
        .padding(10)
        .background(Color.white.opacity(0.05))
        .cornerRadius(14)
    }
}
