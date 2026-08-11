import Foundation

enum TransitionType: String, CaseIterable, Identifiable, Codable {
    case none, crossDissolve, pushLeft, pushRight, fadeToBlack, zoomIn

    var id: String { rawValue }

    var displayName: String {
        switch self {
        case .none:         return "Cut"
        case .crossDissolve:return "Cross Dissolve"
        case .pushLeft:     return "Push Left"
        case .pushRight:    return "Push Right"
        case .fadeToBlack:  return "Fade to Black"
        case .zoomIn:       return "Zoom In"
        }
    }

    var iconName: String {
        switch self {
        case .none:          return "scissors"
        case .crossDissolve: return "circle.lefthalf.filled.righthalf.striped.horizontal"
        case .pushLeft:      return "arrow.left"
        case .pushRight:     return "arrow.right"
        case .fadeToBlack:   return "moon.fill"
        case .zoomIn:        return "magnifyingglass"
        }
    }

    var requiresDuration: Bool {
        self != .none
    }
}

struct TimelineTransition: Identifiable, Equatable {
    let id: UUID
    var type: TransitionType
    var duration: Double

    init(type: TransitionType = .crossDissolve, duration: Double = 0.8) {
        self.id = UUID()
        self.type = type
        self.duration = duration
    }
}
