import Foundation
import AVFoundation
import CoreGraphics
import CoreMedia
import UIKit

actor ClipGeneratorService {

    private let videoSize = CGSize(width: 720, height: 1280)
    private let fps: Int32 = 30

    func generateClip(theme: ClipTheme, duration: CMTime) async throws -> URL {
        let outputURL = FileManager.default.temporaryDirectory
            .appendingPathComponent("vf_\(theme.rawValue)_\(UUID().uuidString).mov")

        try? FileManager.default.removeItem(at: outputURL)

        let writer = try AVAssetWriter(outputURL: outputURL, fileType: .mov)

        let videoSettings: [String: Any] = [
            AVVideoCodecKey: AVVideoCodecType.h264,
            AVVideoWidthKey: videoSize.width,
            AVVideoHeightKey: videoSize.height,
            AVVideoCompressionPropertiesKey: [
                AVVideoAverageBitRateKey: 4_000_000,
                AVVideoProfileLevelKey: AVVideoProfileLevelH264HighAutoLevel
            ]
        ]

        let videoInput = AVAssetWriterInput(mediaType: .video, outputSettings: videoSettings)
        videoInput.expectsMediaDataInRealTime = false

        let bufferAttributes: [String: Any] = [
            kCVPixelBufferPixelFormatTypeKey as String: kCVPixelFormatType_32ARGB,
            kCVPixelBufferWidthKey as String: videoSize.width,
            kCVPixelBufferHeightKey as String: videoSize.height
        ]

        let adaptor = AVAssetWriterInputPixelBufferAdaptor(
            assetWriterInput: videoInput,
            sourcePixelBufferAttributes: bufferAttributes
        )

        writer.add(videoInput)
        writer.startWriting()
        writer.startSession(atSourceTime: .zero)

        let frameCount = Int(duration.seconds * Double(fps))
        let frameDuration = CMTime(value: 1, timescale: fps)

        for frameIndex in 0..<frameCount {
            while !videoInput.isReadyForMoreMediaData {
                try await Task.sleep(nanoseconds: 5_000_000)
            }

            let presentationTime = CMTime(value: CMTimeValue(frameIndex), timescale: fps)
            let progress = Float(frameIndex) / Float(frameCount)

            guard let pixelBuffer = createPixelBuffer(
                theme: theme,
                progress: progress,
                frameIndex: frameIndex,
                totalFrames: frameCount
            ) else { continue }

            adaptor.append(pixelBuffer, withPresentationTime: presentationTime)
        }

        await withCheckedContinuation { continuation in
            videoInput.markAsFinished()
            writer.finishWriting {
                continuation.resume()
            }
        }

        if writer.status == .failed {
            throw writer.error ?? NSError(domain: "ClipGenerator", code: -1)
        }

        return outputURL
    }

    private func createPixelBuffer(
        theme: ClipTheme,
        progress: Float,
        frameIndex: Int,
        totalFrames: Int
    ) -> CVPixelBuffer? {
        var pixelBuffer: CVPixelBuffer?
        let attrs: [String: Any] = [
            kCVPixelBufferCGImageCompatibilityKey as String: true,
            kCVPixelBufferCGBitmapContextCompatibilityKey as String: true
        ]

        CVPixelBufferCreate(
            kCFAllocatorDefault,
            Int(videoSize.width),
            Int(videoSize.height),
            kCVPixelFormatType_32ARGB,
            attrs as CFDictionary,
            &pixelBuffer
        )

        guard let buffer = pixelBuffer else { return nil }

        CVPixelBufferLockBaseAddress(buffer, [])
        defer { CVPixelBufferUnlockBaseAddress(buffer, []) }

        guard let baseAddress = CVPixelBufferGetBaseAddress(buffer) else { return nil }

        let bytesPerRow = CVPixelBufferGetBytesPerRow(buffer)
        let colorSpace = CGColorSpaceCreateDeviceRGB()
        guard let context = CGContext(
            data: baseAddress,
            width: Int(videoSize.width),
            height: Int(videoSize.height),
            bitsPerComponent: 8,
            bytesPerRow: bytesPerRow,
            space: colorSpace,
            bitmapInfo: CGImageAlphaInfo.premultipliedFirst.rawValue
        ) else { return nil }

        renderFrame(
            in: context,
            theme: theme,
            progress: progress,
            frameIndex: frameIndex,
            totalFrames: totalFrames,
            size: videoSize
        )

        return buffer
    }

    private func renderFrame(
        in ctx: CGContext,
        theme: ClipTheme,
        progress: Float,
        frameIndex: Int,
        totalFrames: Int,
        size: CGSize
    ) {
        let colors = theme.colors
        let t = Double(progress)

        // Background gradient that shifts over time
        let startColor = interpolateColor(colors[0], colors[1], factor: CGFloat(t))
        let endColor = interpolateColor(colors[1 % colors.count], colors[(2) % colors.count], factor: CGFloat(t))

        drawGradient(ctx: ctx, size: size, startColor: startColor, endColor: endColor, angle: t * .pi)

        // Theme-specific animated elements
        switch theme {
        case .sunset:
            drawSunset(ctx: ctx, size: size, t: t, colors: colors)
        case .ocean:
            drawOceanWaves(ctx: ctx, size: size, t: t, colors: colors)
        case .aurora:
            drawAurora(ctx: ctx, size: size, t: t, colors: colors)
        case .fire:
            drawFire(ctx: ctx, size: size, t: t, colors: colors)
        case .space:
            drawStarField(ctx: ctx, size: size, t: t, colors: colors)
        case .neon:
            drawNeonGrid(ctx: ctx, size: size, t: t, colors: colors)
        case .forest:
            drawForestTrees(ctx: ctx, size: size, t: t, colors: colors)
        case .storm:
            drawStorm(ctx: ctx, size: size, t: t, colors: colors)
        }

        // Theme label overlay
        drawLabel(ctx: ctx, text: theme.displayName, size: size)
    }

    // MARK: - Drawing Helpers

    private func drawGradient(ctx: CGContext, size: CGSize, startColor: UIColor, endColor: UIColor, angle: Double) {
        let colorSpace = CGColorSpaceCreateDeviceRGB()
        guard let gradient = CGGradient(
            colorsSpace: colorSpace,
            colors: [startColor.cgColor, endColor.cgColor] as CFArray,
            locations: [0.0, 1.0]
        ) else { return }

        let center = CGPoint(x: size.width / 2, y: size.height / 2)
        let dx = cos(angle) * size.width / 2
        let dy = sin(angle) * size.height / 2

        ctx.drawLinearGradient(
            gradient,
            start: CGPoint(x: center.x - dx, y: center.y - dy),
            end: CGPoint(x: center.x + dx, y: center.y + dy),
            options: [.drawsBeforeStartLocation, .drawsAfterEndLocation]
        )
    }

    private func drawSunset(ctx: CGContext, size: CGSize, t: Double, colors: [UIColor]) {
        let sunY = size.height * (0.4 + 0.15 * sin(t * .pi))
        let sunRadius: CGFloat = 80 + 20 * CGFloat(sin(t * .pi * 2))
        let sunRect = CGRect(x: size.width/2 - sunRadius, y: sunY - sunRadius, width: sunRadius*2, height: sunRadius*2)

        // Sun glow
        let colorSpace = CGColorSpaceCreateDeviceRGB()
        if let glow = CGGradient(colorsSpace: colorSpace,
                                  colors: [UIColor.yellow.withAlphaComponent(0.6).cgColor,
                                           UIColor.clear.cgColor] as CFArray,
                                  locations: [0, 1]) {
            ctx.drawRadialGradient(glow,
                                   startCenter: CGPoint(x: size.width/2, y: sunY),
                                   startRadius: 0,
                                   endCenter: CGPoint(x: size.width/2, y: sunY),
                                   endRadius: sunRadius * 3,
                                   options: [])
        }

        ctx.setFillColor(UIColor.yellow.cgColor)
        ctx.fillEllipse(in: sunRect)

        // Horizon reflection lines
        ctx.setStrokeColor(UIColor.orange.withAlphaComponent(0.3).cgColor)
        ctx.setLineWidth(2)
        for i in 0..<8 {
            let y = size.height * 0.6 + CGFloat(i) * 30 + CGFloat(t * 10).truncatingRemainder(dividingBy: 30)
            ctx.move(to: CGPoint(x: 0, y: y))
            ctx.addLine(to: CGPoint(x: size.width, y: y))
        }
        ctx.strokePath()
    }

    private func drawOceanWaves(ctx: CGContext, size: CGSize, t: Double, colors: [UIColor]) {
        let path = CGMutablePath()
        path.move(to: CGPoint(x: 0, y: size.height * 0.5))

        let waveCount = 3
        for w in 0..<waveCount {
            let phase = t * .pi * 2 + Double(w) * .pi * 2 / Double(waveCount)
            let amplitude: CGFloat = 60 - CGFloat(w) * 15
            let baseY = size.height * (0.5 + CGFloat(w) * 0.1)

            let segments = 20
            for s in 0...segments {
                let x = size.width * CGFloat(s) / CGFloat(segments)
                let angle = Double(s) / Double(segments) * .pi * 4 + phase
                let y = baseY + amplitude * CGFloat(sin(angle))
                if s == 0 { path.move(to: CGPoint(x: x, y: y)) }
                else { path.addLine(to: CGPoint(x: x, y: y)) }
            }
            path.addLine(to: CGPoint(x: size.width, y: size.height))
            path.addLine(to: CGPoint(x: 0, y: size.height))
            path.closeSubpath()

            let alpha: CGFloat = 0.4 - CGFloat(w) * 0.1
            ctx.setFillColor(colors[1].withAlphaComponent(alpha).cgColor)
            ctx.addPath(path)
            ctx.fillPath()
        }
    }

    private func drawAurora(ctx: CGContext, size: CGSize, t: Double, colors: [UIColor]) {
        let bandCount = 5
        for b in 0..<bandCount {
            let offset = Double(b) / Double(bandCount)
            let path = CGMutablePath()
            let segments = 30

            path.move(to: CGPoint(x: 0, y: size.height * 0.2))

            for s in 0...segments {
                let x = size.width * CGFloat(s) / CGFloat(segments)
                let angle = (Double(s) / Double(segments)) * .pi * 3 + t * .pi + offset * .pi * 2
                let y = size.height * 0.3 + 120 * CGFloat(sin(angle)) + CGFloat(offset) * size.height * 0.4
                if s == 0 { path.move(to: CGPoint(x: x, y: y)) }
                else { path.addLine(to: CGPoint(x: x, y: y)) }
            }
            for s in stride(from: segments, through: 0, by: -1) {
                let x = size.width * CGFloat(s) / CGFloat(segments)
                let angle = (Double(s) / Double(segments)) * .pi * 3 + t * .pi + offset * .pi * 2
                let y = size.height * 0.3 + 80 * CGFloat(sin(angle)) + CGFloat(offset) * size.height * 0.4 + 80
                path.addLine(to: CGPoint(x: x, y: y))
            }
            path.closeSubpath()

            let colorIndex = b % colors.count
            ctx.setFillColor(colors[colorIndex].withAlphaComponent(0.25).cgColor)
            ctx.addPath(path)
            ctx.fillPath()
        }
    }

    private func drawFire(ctx: CGContext, size: CGSize, t: Double, colors: [UIColor]) {
        let flameCount = 8
        for f in 0..<flameCount {
            let baseX = size.width * CGFloat(f) / CGFloat(flameCount) + size.width / CGFloat(flameCount * 2)
            let heightVariation = 0.3 + 0.4 * sin(t * .pi * 2 * Double(f % 3 + 1) + Double(f))
            let flameHeight = size.height * CGFloat(heightVariation)
            let flameWidth: CGFloat = size.width / CGFloat(flameCount) * 0.9

            let path = CGMutablePath()
            path.move(to: CGPoint(x: baseX - flameWidth/2, y: size.height))
            path.addCurve(
                to: CGPoint(x: baseX, y: size.height - flameHeight),
                control1: CGPoint(x: baseX - flameWidth/3, y: size.height - flameHeight * 0.5),
                control2: CGPoint(x: baseX - flameWidth/4, y: size.height - flameHeight * 0.8)
            )
            path.addCurve(
                to: CGPoint(x: baseX + flameWidth/2, y: size.height),
                control1: CGPoint(x: baseX + flameWidth/4, y: size.height - flameHeight * 0.8),
                control2: CGPoint(x: baseX + flameWidth/3, y: size.height - flameHeight * 0.5)
            )
            path.closeSubpath()

            let alpha = CGFloat(0.5 + 0.5 * sin(t * .pi * 4 + Double(f)))
            ctx.setFillColor(colors[2].withAlphaComponent(alpha).cgColor)
            ctx.addPath(path)
            ctx.fillPath()
        }
    }

    private func drawStarField(ctx: CGContext, size: CGSize, t: Double, colors: [UIColor]) {
        let starCount = 80
        var rng = SeededRandom(seed: 42)

        for _ in 0..<starCount {
            let x = CGFloat(rng.next()) * size.width
            let y = CGFloat(rng.next()) * size.height
            let radius: CGFloat = CGFloat(rng.next()) * 3 + 1
            let twinkle = CGFloat(0.5 + 0.5 * sin(t * .pi * 4 * rng.next() + rng.next() * 10))

            ctx.setFillColor(UIColor.white.withAlphaComponent(twinkle).cgColor)
            ctx.fillEllipse(in: CGRect(x: x - radius, y: y - radius, width: radius*2, height: radius*2))
        }

        // Shooting star
        let shootX = size.width * CGFloat(t.truncatingRemainder(dividingBy: 1))
        let shootY = size.height * 0.2 + 100 * CGFloat(sin(t))
        let tailLength: CGFloat = 80

        ctx.setStrokeColor(UIColor.white.withAlphaComponent(0.8).cgColor)
        ctx.setLineWidth(2)
        ctx.move(to: CGPoint(x: shootX, y: shootY))
        ctx.addLine(to: CGPoint(x: shootX - tailLength, y: shootY + tailLength * 0.3))
        ctx.strokePath()
    }

    private func drawNeonGrid(ctx: CGContext, size: CGSize, t: Double, colors: [UIColor]) {
        let lineCount = 12
        let pulse = CGFloat(0.5 + 0.5 * sin(t * .pi * 2))

        // Vertical neon lines
        ctx.setLineWidth(2 + 2 * pulse)
        for i in 0..<lineCount {
            let x = size.width * CGFloat(i) / CGFloat(lineCount) + CGFloat(t * 20).truncatingRemainder(dividingBy: size.width / CGFloat(lineCount))
            let colorIdx = i % 2
            ctx.setStrokeColor(colors[colorIdx + 1].withAlphaComponent(0.6 * pulse).cgColor)
            ctx.move(to: CGPoint(x: x, y: 0))
            ctx.addLine(to: CGPoint(x: x, y: size.height))
            ctx.strokePath()
        }

        // Horizontal lines
        for i in 0..<lineCount {
            let y = size.height * CGFloat(i) / CGFloat(lineCount)
            ctx.setStrokeColor(colors[2].withAlphaComponent(0.4 * pulse).cgColor)
            ctx.move(to: CGPoint(x: 0, y: y))
            ctx.addLine(to: CGPoint(x: size.width, y: y))
            ctx.strokePath()
        }

        // Neon circle
        let radius = 100 + 30 * pulse
        ctx.setStrokeColor(colors[1].withAlphaComponent(0.9).cgColor)
        ctx.setLineWidth(3)
        ctx.strokeEllipse(in: CGRect(
            x: size.width/2 - radius, y: size.height/2 - radius,
            width: radius*2, height: radius*2
        ))
    }

    private func drawForestTrees(ctx: CGContext, size: CGSize, t: Double, colors: [UIColor]) {
        let treeCount = 10
        for i in 0..<treeCount {
            let baseX = size.width * CGFloat(i) / CGFloat(treeCount) + size.width / CGFloat(treeCount * 2)
            let sway = CGFloat(5 * sin(t * .pi * 2 + Double(i) * 0.5))
            let treeHeight: CGFloat = 300 + CGFloat(i % 3) * 80
            let trunkWidth: CGFloat = 20
            let trunkHeight: CGFloat = treeHeight * 0.3

            // Trunk
            ctx.setFillColor(UIColor.brown.cgColor)
            ctx.fill(CGRect(x: baseX - trunkWidth/2 + sway, y: size.height - trunkHeight, width: trunkWidth, height: trunkHeight))

            // Canopy layers
            let canopyColors = [colors[2], colors[1], colors[0]]
            for layer in 0..<3 {
                let layerY = size.height - trunkHeight - CGFloat(layer) * treeHeight * 0.25
                let layerWidth = (size.width / CGFloat(treeCount)) * (1 - CGFloat(layer) * 0.25)
                let path = CGMutablePath()
                path.move(to: CGPoint(x: baseX + sway, y: layerY - treeHeight * 0.4))
                path.addLine(to: CGPoint(x: baseX - layerWidth/2 + sway, y: layerY))
                path.addLine(to: CGPoint(x: baseX + layerWidth/2 + sway, y: layerY))
                path.closeSubpath()
                ctx.setFillColor(canopyColors[layer % 3].withAlphaComponent(0.8).cgColor)
                ctx.addPath(path)
                ctx.fillPath()
            }
        }
    }

    private func drawStorm(ctx: CGContext, size: CGSize, t: Double, colors: [UIColor]) {
        // Lightning bolt
        let flash = CGFloat(max(0, sin(t * .pi * 6)))
        if flash > 0.7 {
            let startX = size.width * 0.4 + CGFloat(t * 30).truncatingRemainder(dividingBy: size.width * 0.2)
            let path = CGMutablePath()
            path.move(to: CGPoint(x: startX, y: 0))
            path.addLine(to: CGPoint(x: startX - 40, y: size.height * 0.4))
            path.addLine(to: CGPoint(x: startX + 20, y: size.height * 0.45))
            path.addLine(to: CGPoint(x: startX - 60, y: size.height))
            ctx.setStrokeColor(UIColor.white.withAlphaComponent(flash).cgColor)
            ctx.setLineWidth(4)
            ctx.addPath(path)
            ctx.strokePath()
        }

        // Rain
        ctx.setStrokeColor(UIColor.white.withAlphaComponent(0.3).cgColor)
        ctx.setLineWidth(1)
        var rng = SeededRandom(seed: 7)
        let rainOffset = CGFloat(t * 200).truncatingRemainder(dividingBy: 40)
        for _ in 0..<60 {
            let x = CGFloat(rng.next()) * size.width
            let y = CGFloat(rng.next()) * size.height + rainOffset
            ctx.move(to: CGPoint(x: x, y: y))
            ctx.addLine(to: CGPoint(x: x - 8, y: y + 20))
        }
        ctx.strokePath()

        // Storm clouds
        for i in 0..<4 {
            let cloudX = size.width * CGFloat(i) / 4 - CGFloat(t * 20).truncatingRemainder(dividingBy: size.width)
            ctx.setFillColor(UIColor.gray.withAlphaComponent(0.5).cgColor)
            for j in 0..<3 {
                let blobX = cloudX + CGFloat(j) * 60
                let blobR: CGFloat = 60 + CGFloat(j) * 10
                ctx.fillEllipse(in: CGRect(x: blobX - blobR, y: 50 + CGFloat(i) * 20 - blobR/2, width: blobR*2, height: blobR))
            }
        }
    }

    private func drawLabel(ctx: CGContext, text: String, size: CGSize) {
        let fontSize: CGFloat = 48
        let font = CTFontCreateWithName("Helvetica-Bold" as CFString, fontSize, nil)
        let attrs: [NSAttributedString.Key: Any] = [
            .font: font,
            .foregroundColor: UIColor.white.withAlphaComponent(0.6).cgColor
        ]
        let attributed = NSAttributedString(string: text, attributes: attrs)
        let line = CTLineCreateWithAttributedString(attributed)
        let bounds = CTLineGetBoundsWithOptions(line, [])

        ctx.saveGState()
        ctx.translateBy(x: (size.width - bounds.width) / 2, y: 80)
        ctx.scaleBy(x: 1, y: -1)
        CTLineDraw(line, ctx)
        ctx.restoreGState()
    }

    private func interpolateColor(_ a: UIColor, _ b: UIColor, factor: CGFloat) -> UIColor {
        var r1: CGFloat = 0, g1: CGFloat = 0, b1: CGFloat = 0, a1: CGFloat = 0
        var r2: CGFloat = 0, g2: CGFloat = 0, b2: CGFloat = 0, a2: CGFloat = 0
        a.getRed(&r1, green: &g1, blue: &b1, alpha: &a1)
        b.getRed(&r2, green: &g2, blue: &b2, alpha: &a2)
        let f = max(0, min(1, factor))
        return UIColor(red: r1 + (r2-r1)*f, green: g1 + (g2-g1)*f, blue: b1 + (b2-b1)*f, alpha: 1)
    }
}

private struct SeededRandom {
    private var state: UInt64

    init(seed: UInt64) {
        state = seed
    }

    mutating func next() -> Double {
        state = state &* 6364136223846793005 &+ 1442695040888963407
        return Double(state >> 33) / Double(1 << 31)
    }
}
