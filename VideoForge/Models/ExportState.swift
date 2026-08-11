import Foundation

enum ExportState: Equatable {
    case idle
    case exporting(progress: Float)
    case completed(url: URL)
    case failed(message: String)

    static func == (lhs: ExportState, rhs: ExportState) -> Bool {
        switch (lhs, rhs) {
        case (.idle, .idle): return true
        case (.exporting(let a), .exporting(let b)): return a == b
        case (.completed(let a), .completed(let b)): return a == b
        case (.failed(let a), .failed(let b)): return a == b
        default: return false
        }
    }

    var isExporting: Bool {
        if case .exporting = self { return true }
        return false
    }

    var completedURL: URL? {
        if case .completed(let url) = self { return url }
        return nil
    }
}
