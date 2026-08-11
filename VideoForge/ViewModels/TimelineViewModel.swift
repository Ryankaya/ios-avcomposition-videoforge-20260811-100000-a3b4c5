import Foundation
import CoreMedia
import SwiftUI

@MainActor
final class TimelineViewModel: ObservableObject {

    @Published var timelineClips: [VideoClip] = []
    @Published var transitions: [TimelineTransition] = []
    @Published var selectedClipIndex: Int?
    @Published var selectedTransitionIndex: Int?

    var totalDuration: Double {
        let clipDurations = timelineClips.reduce(0.0) { $0 + $1.duration.seconds }
        let transitionDurations = transitions.reduce(0.0) { $0 + ($1.type.requiresDuration ? $1.duration : 0) }
        return max(0, clipDurations - transitionDurations)
    }

    func addClip(_ clip: VideoClip) {
        timelineClips.append(clip)
        if timelineClips.count > 1 {
            transitions.append(TimelineTransition())
        }
    }

    func removeClip(at index: Int) {
        guard timelineClips.indices.contains(index) else { return }
        timelineClips.remove(at: index)

        if !transitions.isEmpty {
            let transIndex = min(index, transitions.count - 1)
            if transitions.indices.contains(transIndex) {
                transitions.remove(at: transIndex)
            }
        }

        if selectedClipIndex == index { selectedClipIndex = nil }
    }

    func moveClip(from source: IndexSet, to destination: Int) {
        timelineClips.move(fromOffsets: source, toOffset: destination)
        rebuildTransitions()
    }

    func setTransition(_ type: TransitionType, at index: Int) {
        guard transitions.indices.contains(index) else { return }
        transitions[index].type = type
    }

    func setTransitionDuration(_ duration: Double, at index: Int) {
        guard transitions.indices.contains(index) else { return }
        transitions[index].duration = min(duration, timelineClips[index].duration.seconds * 0.8)
    }

    func clearTimeline() {
        timelineClips = []
        transitions = []
        selectedClipIndex = nil
        selectedTransitionIndex = nil
    }

    func loadPreset(_ preset: TimelinePreset, from library: [VideoClip]) {
        clearTimeline()
        let generated = library.filter(\.isGenerated)
        guard !generated.isEmpty else { return }

        switch preset {
        case .quickMontage:
            let selection = Array(generated.prefix(4))
            selection.forEach { addClip($0) }
            for i in transitions.indices {
                transitions[i].type = .crossDissolve
                transitions[i].duration = 0.5
            }

        case .cinematicFlow:
            let selection = Array(generated.prefix(3))
            selection.forEach { addClip($0) }
            let types: [TransitionType] = [.pushLeft, .fadeToBlack]
            for (i, type) in types.enumerated() where i < transitions.count {
                transitions[i].type = type
                transitions[i].duration = 1.2
            }

        case .dynamicCuts:
            let selection = Array(generated.prefix(5))
            selection.forEach { addClip($0) }
            for i in transitions.indices {
                transitions[i].type = [.none, .zoomIn, .none, .crossDissolve][i % 4]
                transitions[i].duration = 0.4
            }
        }
    }

    private func rebuildTransitions() {
        let needed = max(0, timelineClips.count - 1)
        while transitions.count < needed { transitions.append(TimelineTransition()) }
        while transitions.count > needed { transitions.removeLast() }
    }

    enum TimelinePreset: String, CaseIterable, Identifiable {
        case quickMontage, cinematicFlow, dynamicCuts
        var id: String { rawValue }
        var displayName: String {
            switch self {
            case .quickMontage:  return "Quick Montage"
            case .cinematicFlow: return "Cinematic Flow"
            case .dynamicCuts:   return "Dynamic Cuts"
            }
        }
    }
}
