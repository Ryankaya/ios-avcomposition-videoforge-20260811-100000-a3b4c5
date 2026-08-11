import Foundation
import AVFoundation
import CoreMedia
import UIKit
import CoreText

/// Assembles a list of VideoClips + TimelineTransitions into an AVComposition
/// with per-clip transitions using AVVideoCompositionLayerInstruction.
actor CompositionBuilder {

    struct CompositionResult {
        let composition: AVMutableComposition
        let videoComposition: AVVideoComposition
        let audioMix: AVAudioMix
        let totalDuration: CMTime
    }

    func build(clips: [VideoClip], transitions: [TimelineTransition]) throws -> CompositionResult {
        guard !clips.isEmpty else {
            throw CompositionError.noClips
        }

        let readyClips = clips.filter { $0.fileURL != nil && $0.isGenerated }
        guard !readyClips.isEmpty else {
            throw CompositionError.clipsNotGenerated
        }

        let composition = AVMutableComposition()

        guard let videoTrack = composition.addMutableTrack(
            withMediaType: .video,
            preferredTrackID: kCMPersistentTrackID_Invalid
        ) else { throw CompositionError.trackCreationFailed }

        guard let videoTrack2 = composition.addMutableTrack(
            withMediaType: .video,
            preferredTrackID: kCMPersistentTrackID_Invalid
        ) else { throw CompositionError.trackCreationFailed }

        let audioMixParams: [AVMutableAudioMixInputParameters] = []
        var instructions: [AVVideoCompositionInstruction] = []
        var currentTime = CMTime.zero

        let transitionDuration = { (index: Int) -> CMTime in
            guard index < transitions.count,
                  transitions[index].type.requiresDuration else {
                return .zero
            }
            return CMTime(seconds: transitions[index].duration, preferredTimescale: 600)
        }

        let videoTracks = [videoTrack, videoTrack2]

        for (index, clip) in readyClips.enumerated() {
            guard let url = clip.fileURL else { continue }
            let asset = AVURLAsset(url: url)

            guard let sourceTrack = asset.tracks(withMediaType: .video).first else { continue }

            let trackIndex = index % 2
            let track = videoTracks[trackIndex]

            var insertRange = CMTimeRange(start: currentTime, duration: clip.duration)
            let prevTransDur = index > 0 ? transitionDuration(index - 1) : .zero
            if index > 0 {
                // Overlap with previous clip for transition
                let overlapStart = CMTimeSubtract(currentTime, prevTransDur)
                insertRange = CMTimeRange(start: overlapStart, duration: clip.duration)
            }

            let clipTimeRange = CMTimeRange(start: .zero, duration: clip.duration)
            try track.insertTimeRange(clipTimeRange, of: sourceTrack, at: insertRange.start)

            // Build instruction for this clip segment
            if index == 0 {
                // First clip: pass-through until transition window starts
                let nextTrans = transitionDuration(0)
                let clipEnd = CMTimeAdd(currentTime, clip.duration)
                let passthroughEnd = CMTimeSubtract(clipEnd, nextTrans)
                if CMTimeCompare(passthroughEnd, currentTime) > 0 {
                    let instruction = makePassthroughInstruction(
                        range: CMTimeRange(start: currentTime, duration: CMTimeSubtract(passthroughEnd, currentTime)),
                        trackID: track.trackID
                    )
                    instructions.append(instruction)
                }
            } else {
                let thisTrans = prevTransDur
                let clipStart = CMTimeSubtract(currentTime, thisTrans)
                let transitionEnd = currentTime
                let nextTrans = transitionDuration(index)
                let clipEnd = CMTimeAdd(clipStart, clip.duration)
                let passthroughEnd = CMTimeSubtract(clipEnd, nextTrans)

                // Transition window
                if CMTimeCompare(thisTrans, .zero) > 0 {
                    let transRange = CMTimeRange(start: clipStart, duration: thisTrans)
                    let transType = index - 1 < transitions.count ? transitions[index - 1].type : .crossDissolve
                    let instruction = makeTransitionInstruction(
                        range: transRange,
                        fromTrackID: videoTracks[(index - 1) % 2].trackID,
                        toTrackID: track.trackID,
                        type: transType
                    )
                    instructions.append(instruction)
                }

                // Passthrough for this clip (after transition)
                if CMTimeCompare(passthroughEnd, transitionEnd) > 0 {
                    let instruction = makePassthroughInstruction(
                        range: CMTimeRange(start: transitionEnd, duration: CMTimeSubtract(passthroughEnd, transitionEnd)),
                        trackID: track.trackID
                    )
                    instructions.append(instruction)
                }
            }

            if index == 0 {
                currentTime = CMTimeAdd(currentTime, clip.duration)
            } else {
                currentTime = CMTimeAdd(CMTimeSubtract(currentTime, prevTransDur), clip.duration)
            }
        }

        let totalDuration = composition.duration

        let videoComposition = AVMutableVideoComposition()
        videoComposition.frameDuration = CMTime(value: 1, timescale: 30)
        videoComposition.renderSize = CGSize(width: 720, height: 1280)
        videoComposition.instructions = instructions

        let audioMix = AVMutableAudioMix()
        audioMix.inputParameters = audioMixParams

        return CompositionResult(
            composition: composition,
            videoComposition: videoComposition,
            audioMix: audioMix,
            totalDuration: totalDuration
        )
    }

    private func makePassthroughInstruction(range: CMTimeRange, trackID: CMPersistentTrackID) -> AVMutableVideoCompositionInstruction {
        let instruction = AVMutableVideoCompositionInstruction()
        instruction.timeRange = range

        let layerInstruction = AVMutableVideoCompositionLayerInstruction()
        layerInstruction.trackID = trackID
        instruction.layerInstructions = [layerInstruction]
        return instruction
    }

    private func makeTransitionInstruction(
        range: CMTimeRange,
        fromTrackID: CMPersistentTrackID,
        toTrackID: CMPersistentTrackID,
        type: TransitionType
    ) -> AVMutableVideoCompositionInstruction {
        let instruction = AVMutableVideoCompositionInstruction()
        instruction.timeRange = range

        let fromLayer = AVMutableVideoCompositionLayerInstruction()
        fromLayer.trackID = fromTrackID

        let toLayer = AVMutableVideoCompositionLayerInstruction()
        toLayer.trackID = toTrackID

        switch type {
        case .crossDissolve:
            // From: opacity 1→0, To: opacity 0→1
            fromLayer.setOpacityRamp(fromStartOpacity: 1.0, toEndOpacity: 0.0, timeRange: range)
            toLayer.setOpacityRamp(fromStartOpacity: 0.0, toEndOpacity: 1.0, timeRange: range)

        case .fadeToBlack:
            // Both fade out then in through black
            let halfRange = CMTimeRange(start: range.start, duration: CMTimeMultiplyByFloat64(range.duration, multiplier: 0.5))
            let secondHalf = CMTimeRange(start: CMTimeAdd(range.start, halfRange.duration), duration: halfRange.duration)
            fromLayer.setOpacityRamp(fromStartOpacity: 1.0, toEndOpacity: 0.0, timeRange: halfRange)
            toLayer.setOpacityRamp(fromStartOpacity: 0.0, toEndOpacity: 1.0, timeRange: secondHalf)

        case .pushLeft:
            // From slides left, To comes from right
            let w: CGFloat = 720
            fromLayer.setTransformRamp(
                fromStart: CGAffineTransform.identity,
                toEnd: CGAffineTransform(translationX: -w, y: 0),
                timeRange: range
            )
            toLayer.setTransformRamp(
                fromStart: CGAffineTransform(translationX: w, y: 0),
                toEnd: .identity,
                timeRange: range
            )

        case .pushRight:
            let w: CGFloat = 720
            fromLayer.setTransformRamp(
                fromStart: .identity,
                toEnd: CGAffineTransform(translationX: w, y: 0),
                timeRange: range
            )
            toLayer.setTransformRamp(
                fromStart: CGAffineTransform(translationX: -w, y: 0),
                toEnd: .identity,
                timeRange: range
            )

        case .zoomIn:
            fromLayer.setOpacityRamp(fromStartOpacity: 1.0, toEndOpacity: 0.0, timeRange: range)
            let centerX: CGFloat = 360
            let centerY: CGFloat = 640
            toLayer.setTransformRamp(
                fromStart: CGAffineTransform(scaleX: 2.0, y: 2.0)
                    .translatedBy(x: -centerX, y: -centerY),
                toEnd: .identity,
                timeRange: range
            )
            toLayer.setOpacityRamp(fromStartOpacity: 0.0, toEndOpacity: 1.0, timeRange: range)

        case .none:
            break
        }

        instruction.layerInstructions = [toLayer, fromLayer]
        return instruction
    }
}

enum CompositionError: LocalizedError {
    case noClips
    case clipsNotGenerated
    case trackCreationFailed

    var errorDescription: String? {
        switch self {
        case .noClips: return "No clips to compose."
        case .clipsNotGenerated: return "Generate clips before composing."
        case .trackCreationFailed: return "Failed to create composition tracks."
        }
    }
}
