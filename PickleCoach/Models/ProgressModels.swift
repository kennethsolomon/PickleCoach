import Foundation
import SwiftData

@Model
final class CompletedItem {
    enum Kind: String, Codable {
        case skill
        case lesson
        case drill
    }

    @Attribute(.unique) var key: String
    var kindRaw: String
    var itemId: String
    var completedAt: Date

    init(kind: Kind, itemId: String, completedAt: Date = .now) {
        self.key = Self.key(kind: kind, itemId: itemId)
        self.kindRaw = kind.rawValue
        self.itemId = itemId
        self.completedAt = completedAt
    }

    static func key(kind: Kind, itemId: String) -> String { "\(kind.rawValue):\(itemId)" }
}

@Model
final class QuizAttempt {
    var date: Date
    var correct: Int
    var total: Int

    init(date: Date = .now, correct: Int, total: Int) {
        self.date = date
        self.correct = correct
        self.total = total
    }
}
