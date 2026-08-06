import Foundation

enum InsightInitialEntry: Identifiable, Equatable {
    case text(id: UUID, text: String)
    case voice(id: UUID)

    var id: UUID {
        switch self {
        case .text(let id, _), .voice(let id):
            return id
        }
    }
}
