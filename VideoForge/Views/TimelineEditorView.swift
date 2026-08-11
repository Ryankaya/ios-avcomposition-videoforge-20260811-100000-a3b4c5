import SwiftUI

struct TimelineView: View {

    @ObservedObject var viewModel: TimelineViewModel
    @ObservedObject var libraryVM: LibraryViewModel
    @State private var showPresetPicker = false

    var body: some View {
        NavigationView {
            ZStack {
                Color.black.ignoresSafeArea()

                if viewModel.timelineClips.isEmpty {
                    emptyState
                } else {
                    ScrollView {
                        VStack(spacing: 0) {
                            durationBadge
                            timelineStrip
                            clipList
                        }
                    }
                }
            }
            .navigationTitle("Timeline")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarLeading) {
                    if !viewModel.timelineClips.isEmpty {
                        Button("Clear") { viewModel.clearTimeline() }
                            .foregroundColor(.red)
                    }
                }
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button {
                        showPresetPicker = true
                    } label: {
                        Image(systemName: "slider.horizontal.3")
                    }
                    .foregroundColor(.orange)
                }
            }
            .sheet(isPresented: $showPresetPicker) {
                PresetPickerSheet(viewModel: viewModel, libraryVM: libraryVM)
                    .presentationDetents([.medium])
            }
        }
    }

    private var emptyState: some View {
        VStack(spacing: 20) {
            Image(systemName: "timeline.selection")
                .font(.system(size: 64))
                .foregroundColor(.orange.opacity(0.5))

            Text("Timeline is empty")
                .font(.title2.bold())
                .foregroundColor(.white)

            Text("Add clips from the Library tab, or load a preset.")
                .font(.callout)
                .foregroundColor(.secondary)
                .multilineTextAlignment(.center)
                .padding(.horizontal, 40)

            Button {
                showPresetPicker = true
            } label: {
                Label("Load Preset", systemImage: "wand.and.stars")
                    .font(.headline)
                    .foregroundColor(.white)
                    .padding(.horizontal, 24)
                    .padding(.vertical, 12)
                    .background(Color.orange)
                    .cornerRadius(12)
            }
        }
    }

    private var durationBadge: some View {
        HStack {
            Label(
                String(format: "%.1fs total", viewModel.totalDuration),
                systemImage: "clock"
            )
            .font(.caption)
            .foregroundColor(.orange)

            Spacer()

            Text("\(viewModel.timelineClips.count) clips · \(viewModel.transitions.count) transitions")
                .font(.caption)
                .foregroundColor(.secondary)
        }
        .padding(.horizontal)
        .padding(.vertical, 8)
    }

    private var timelineStrip: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 0) {
                ForEach(Array(viewModel.timelineClips.enumerated()), id: \.1.id) { idx, clip in
                    HStack(spacing: 0) {
                        TimelineClipThumbnail(clip: clip, isSelected: viewModel.selectedClipIndex == idx) {
                            viewModel.selectedClipIndex = idx == viewModel.selectedClipIndex ? nil : idx
                        }

                        if idx < viewModel.transitions.count {
                            TransitionBadge(
                                transition: viewModel.transitions[idx],
                                isSelected: viewModel.selectedTransitionIndex == idx
                            ) {
                                viewModel.selectedTransitionIndex = idx == viewModel.selectedTransitionIndex ? nil : idx
                            }
                        }
                    }
                }
            }
            .padding(.horizontal)
        }
        .padding(.vertical, 8)
    }

    private var clipList: some View {
        VStack(spacing: 0) {
            if let selIdx = viewModel.selectedClipIndex, viewModel.timelineClips.indices.contains(selIdx) {
                ClipDetailPanel(
                    clip: viewModel.timelineClips[selIdx],
                    index: selIdx,
                    onRemove: { viewModel.removeClip(at: selIdx) }
                )
                .transition(.move(edge: .top).combined(with: .opacity))
            }

            if let selIdx = viewModel.selectedTransitionIndex, viewModel.transitions.indices.contains(selIdx) {
                TransitionDetailPanel(
                    transition: $viewModel.transitions[selIdx],
                    index: selIdx
                )
                .transition(.move(edge: .top).combined(with: .opacity))
            }

            Divider().background(Color.gray.opacity(0.3))

            List {
                ForEach(Array(viewModel.timelineClips.enumerated()), id: \.1.id) { idx, clip in
                    VStack(spacing: 0) {
                        HStack {
                            if let thumb = clip.thumbnail {
                                Image(uiImage: thumb)
                                    .resizable()
                                    .scaledToFill()
                                    .frame(width: 60, height: 45)
                                    .clipShape(RoundedRectangle(cornerRadius: 6))
                            } else {
                                RoundedRectangle(cornerRadius: 6)
                                    .fill(Color(uiColor: clip.theme.colors.first ?? .gray).opacity(0.4))
                                    .frame(width: 60, height: 45)
                            }

                            VStack(alignment: .leading, spacing: 2) {
                                Text(clip.theme.displayName)
                                    .font(.callout.bold())
                                    .foregroundColor(.white)
                                Text(String(format: "%.1fs", clip.duration.seconds))
                                    .font(.caption)
                                    .foregroundColor(.secondary)
                            }

                            Spacer()

                            Text("#\(idx + 1)")
                                .font(.caption2)
                                .foregroundColor(.orange)
                        }
                        .padding(.vertical, 4)

                        if idx < viewModel.transitions.count {
                            HStack {
                                Image(systemName: "arrow.down")
                                    .foregroundColor(.secondary)
                                    .font(.caption2)
                                Label(viewModel.transitions[idx].type.displayName, systemImage: viewModel.transitions[idx].type.iconName)
                                    .font(.caption2)
                                    .foregroundColor(.orange)
                                if viewModel.transitions[idx].type.requiresDuration {
                                    Text("(\(String(format: "%.1fs", viewModel.transitions[idx].duration)))")
                                        .font(.caption2)
                                        .foregroundColor(.secondary)
                                }
                                Spacer()
                            }
                            .padding(.leading, 24)
                            .padding(.bottom, 4)
                        }
                    }
                }
                .onMove { from, to in viewModel.moveClip(from: from, to: to) }
                .onDelete { idx in idx.forEach { viewModel.removeClip(at: $0) } }
                .listRowBackground(Color.white.opacity(0.04))
                .listRowSeparatorTint(Color.gray.opacity(0.2))
            }
            .listStyle(.plain)
            .environment(\.editMode, .constant(.active))
            .frame(minHeight: 300)
        }
    }
}

struct TimelineClipThumbnail: View {
    let clip: VideoClip
    let isSelected: Bool
    let onTap: () -> Void

    var body: some View {
        Button(action: onTap) {
            ZStack(alignment: .bottom) {
                if let thumb = clip.thumbnail {
                    Image(uiImage: thumb)
                        .resizable()
                        .scaledToFill()
                        .frame(width: 64, height: 80)
                        .clipped()
                } else {
                    Rectangle()
                        .fill(Color(uiColor: clip.theme.colors.first ?? .gray).opacity(0.5))
                        .frame(width: 64, height: 80)
                }

                Text(clip.theme.displayName)
                    .font(.system(size: 8, weight: .bold))
                    .foregroundColor(.white)
                    .padding(.bottom, 4)
            }
            .cornerRadius(6)
            .overlay(
                RoundedRectangle(cornerRadius: 6)
                    .stroke(isSelected ? Color.orange : Color.clear, lineWidth: 2)
            )
        }
        .buttonStyle(.plain)
    }
}

struct TransitionBadge: View {
    let transition: TimelineTransition
    let isSelected: Bool
    let onTap: () -> Void

    var body: some View {
        Button(action: onTap) {
            VStack(spacing: 2) {
                Image(systemName: transition.type.iconName)
                    .font(.caption2)
                if transition.type.requiresDuration {
                    Text(String(format: "%.1fs", transition.duration))
                        .font(.system(size: 7))
                }
            }
            .foregroundColor(isSelected ? .orange : .secondary)
            .frame(width: 36, height: 80)
            .background(Color.white.opacity(isSelected ? 0.1 : 0.04))
            .cornerRadius(4)
        }
        .buttonStyle(.plain)
    }
}

struct ClipDetailPanel: View {
    let clip: VideoClip
    let index: Int
    let onRemove: () -> Void

    var body: some View {
        HStack {
            VStack(alignment: .leading, spacing: 4) {
                Text("Clip #\(index + 1): \(clip.theme.displayName)")
                    .font(.headline)
                    .foregroundColor(.white)
                Text("Duration: \(String(format: "%.1f", clip.duration.seconds))s")
                    .font(.caption)
                    .foregroundColor(.secondary)
            }
            Spacer()
            Button(action: onRemove) {
                Image(systemName: "trash")
                    .foregroundColor(.red)
            }
        }
        .padding()
        .background(Color.orange.opacity(0.1))
    }
}

struct TransitionDetailPanel: View {
    @Binding var transition: TimelineTransition
    let index: Int

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Transition #\(index + 1)")
                .font(.headline)
                .foregroundColor(.white)

            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 8) {
                    ForEach(TransitionType.allCases) { type in
                        Button {
                            transition.type = type
                        } label: {
                            HStack(spacing: 4) {
                                Image(systemName: type.iconName)
                                Text(type.displayName)
                                    .font(.caption)
                            }
                            .padding(.horizontal, 10)
                            .padding(.vertical, 6)
                            .background(transition.type == type ? Color.orange : Color.white.opacity(0.1))
                            .foregroundColor(transition.type == type ? .white : .secondary)
                            .cornerRadius(8)
                        }
                        .buttonStyle(.plain)
                    }
                }
            }

            if transition.type.requiresDuration {
                HStack {
                    Text("Duration: \(String(format: "%.1fs", transition.duration))")
                        .font(.caption)
                        .foregroundColor(.secondary)
                    Slider(value: $transition.duration, in: 0.2...2.0, step: 0.1)
                        .tint(.orange)
                }
            }
        }
        .padding()
        .background(Color.blue.opacity(0.1))
    }
}

struct PresetPickerSheet: View {
    @ObservedObject var viewModel: TimelineViewModel
    @ObservedObject var libraryVM: LibraryViewModel
    @Environment(\.dismiss) var dismiss

    var body: some View {
        NavigationView {
            VStack(spacing: 16) {
                Text("Load a preset arrangement to quickly assemble your clips.")
                    .font(.callout)
                    .foregroundColor(.secondary)
                    .multilineTextAlignment(.center)
                    .padding(.horizontal)

                if libraryVM.generatedClips.isEmpty {
                    Text("Generate clips in the Library tab first.")
                        .foregroundColor(.orange)
                        .padding()
                } else {
                    ForEach(TimelineViewModel.TimelinePreset.allCases) { preset in
                        Button {
                            viewModel.loadPreset(preset, from: libraryVM.clips)
                            dismiss()
                        } label: {
                            HStack {
                                Image(systemName: "film.stack")
                                    .foregroundColor(.orange)
                                Text(preset.displayName)
                                    .font(.headline)
                                    .foregroundColor(.white)
                                Spacer()
                                Image(systemName: "chevron.right")
                                    .foregroundColor(.secondary)
                            }
                            .padding()
                            .background(Color.white.opacity(0.07))
                            .cornerRadius(12)
                        }
                        .buttonStyle(.plain)
                        .padding(.horizontal)
                    }
                }

                Spacer()
            }
            .padding(.top)
            .background(Color.black.ignoresSafeArea())
            .navigationTitle("Presets")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button("Done") { dismiss() }
                }
            }
        }
    }
}
