import Foundation
import CoreMedia
import UIKit

enum ClipTheme: String, CaseIterable, Identifiable, Codable {
    case sunset, ocean, aurora, fire, space, neon, forest, storm

    var id: String { rawValue }

    var displayName: String {
        switch self {
        case .sunset: return "Sunset"
        case .ocean: return "Ocean"
        case .aurora: return "Aurora"
        case .fire: return "Fire"
        case .space: return "Space"
        case .neon: return "Neon"
        case .forest: return "Forest"
        case .storm: return "Storm"
        }
    }

    var colors: [UIColor] {
        switch self {
        case .sunset:  return [.systemOrange, UIColor(red:1,green:0.4,blue:0.1,alpha:1), UIColor(red:0.5,green:0.1,blue:0.5,alpha:1)]
        case .ocean:   return [UIColor(red:0,green:0.3,blue:0.8,alpha:1), UIColor(red:0,green:0.7,blue:0.9,alpha:1), UIColor(red:0.1,green:0.9,blue:0.8,alpha:1)]
        case .aurora:  return [UIColor(red:0,green:0.9,blue:0.5,alpha:1), UIColor(red:0.2,green:0.1,blue:0.8,alpha:1), UIColor(red:0.8,green:0,blue:0.9,alpha:1)]
        case .fire:    return [.black, UIColor(red:0.8,green:0.1,blue:0,alpha:1), UIColor(red:1,green:0.6,blue:0,alpha:1)]
        case .space:   return [.black, UIColor(red:0.05,green:0.05,blue:0.2,alpha:1), UIColor(red:0.2,green:0,blue:0.4,alpha:1)]
        case .neon:    return [.black, UIColor(red:0,green:1,blue:0.8,alpha:1), UIColor(red:1,green:0,blue:0.8,alpha:1)]
        case .forest:  return [UIColor(red:0,green:0.3,blue:0.1,alpha:1), UIColor(red:0.1,green:0.6,blue:0.2,alpha:1), UIColor(red:0.5,green:0.9,blue:0.3,alpha:1)]
        case .storm:   return [UIColor(red:0.1,green:0.1,blue:0.1,alpha:1), UIColor(red:0.3,green:0.3,blue:0.5,alpha:1), UIColor(red:0.8,green:0.8,blue:1,alpha:1)]
        }
    }
}

struct VideoClip: Identifiable, Equatable {
    let id: UUID
    let theme: ClipTheme
    let duration: CMTime
    var fileURL: URL?
    var thumbnail: UIImage?
    var isGenerated: Bool

    init(theme: ClipTheme, duration: CMTime = CMTime(seconds: 3, preferredTimescale: 600)) {
        self.id = UUID()
        self.theme = theme
        self.duration = duration
        self.fileURL = nil
        self.thumbnail = nil
        self.isGenerated = false
    }

    static func == (lhs: VideoClip, rhs: VideoClip) -> Bool {
        lhs.id == rhs.id
    }
}
