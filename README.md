# VideoForge — AVMutableComposition Demo

A production-quality iOS app demonstrating **AVFoundation video compositing** using `AVMutableComposition`, `AVVideoComposition`, and `AVAssetExportSession`.

## Feature Highlights

VideoForge shows how to programmatically generate video clips frame-by-frame, arrange them on a multi-track composition timeline, apply animated transitions between clips using layer instructions, and export the result to an MP4 file.

### Key AVFoundation APIs Used

| API | Purpose |
|-----|---------|
| `AVAssetWriter` + `CVPixelBuffer` | Frame-by-frame clip generation via CoreGraphics rendering |
| `AVAssetWriterInputPixelBufferAdaptor` | Efficient pixel buffer delivery to the writer |
| `AVMutableComposition` | Multi-track timeline container |
| `AVMutableCompositionTrack` | Individual video tracks for A/B rolling |
| `AVMutableVideoCompositionInstruction` | Per-segment compositing instructions |
| `AVVideoCompositionLayerInstruction` | Per-track opacity and transform ramps for transitions |
| `AVVideoComposition` | Descriptor binding instructions + render size + frame rate |
| `AVAssetExportSession` | Hardware-accelerated encode and mux to disk |
| `AVAssetImageGenerator` | Async thumbnail extraction from assets |
| `AVAudioMix` + `AVMutableAudioMixInputParameters` | Audio level management |

### Transition Types

- **Cut** — hard cut, no overlap
- **Cross Dissolve** — opacity ramp: from 1→0, to 0→1 via `setOpacityRamp`
- **Push Left / Push Right** — transform ramp via `setTransformRamp` (slides clips in/out)
- **Fade to Black** — two-phase opacity through transparent frame
- **Zoom In** — incoming clip scales from 2× to 1× while outgoing fades

## Architecture

Strict MVVM with `@MainActor` ViewModels and `actor`-isolated services:

```
Services/
  ClipGeneratorService  (actor) — renders CoreGraphics frames → AVAssetWriter
  CompositionBuilder    (actor) — assembles AVMutableComposition + instructions
  ExportService         (actor) — drives AVAssetExportSession

ViewModels/
  LibraryViewModel      (@MainActor) — manages clip generation state
  TimelineViewModel     (@MainActor) — clip order, transitions, presets
  PreviewViewModel      (@MainActor) — AVPlayer + time observation
  ExportViewModel       (@MainActor) — export pipeline + save to Photos
```

## Apple Documentation References

- [AVMutableComposition](https://developer.apple.com/documentation/avfoundation/avmutablecomposition)  
- [AVVideoCompositionLayerInstruction](https://developer.apple.com/documentation/avfoundation/avvideocompositionlayerinstruction)  
- [AVAssetExportSession](https://developer.apple.com/documentation/avfoundation/avassetexportsession)  
- [AVAssetWriter](https://developer.apple.com/documentation/avfoundation/avassetwriter)  
- [AVAssetImageGenerator](https://developer.apple.com/documentation/avfoundation/avassetimagegenerator)  

## Requirements

- iOS 16.2+
- Xcode 15+
- No external dependencies (generated with XcodeGen)

## Build

```bash
xcodegen generate
open VideoForge.xcodeproj
```
