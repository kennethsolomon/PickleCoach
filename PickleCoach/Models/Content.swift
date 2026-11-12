import Foundation

struct RuleCategory: Codable, Identifiable, Hashable {
    let id: String
    let title: String
    let symbol: String
    let topics: [RuleTopic]
}

struct RuleTopic: Codable, Identifiable, Hashable {
    let id: String
    let title: String
    let refs: [String]
    let summary: String
    let points: [String]
    let diagram: String?
    let keywords: [String]

    var refLabel: String {
        refs.isEmpty ? "" : "Rule " + refs.joined(separator: ", ")
    }
}

struct SkillLevel: Codable, Identifiable, Hashable {
    let id: String
    let rating: String
    let name: String
    let summary: String
    let skills: [Skill]
}

struct Skill: Codable, Identifiable, Hashable {
    let id: String
    let title: String
    let detail: String
}

struct Lesson: Codable, Identifiable, Hashable {
    let id: String
    let levelId: String
    let title: String
    let category: String
    let summary: String
    let diagrams: [String]
    let steps: [String]
    let cues: [String]
    let mistakes: [String]
    let drillIds: [String]
}

struct DrillTimer: Codable, Hashable {
    let rounds: Int
    let workSeconds: Int
    let restSeconds: Int
}

struct Drill: Codable, Identifiable, Hashable {
    let id: String
    let levelId: String
    let title: String
    let focus: String
    let players: String
    let setup: String
    let steps: [String]
    let goal: String
    let diagrams: [String]
    let timer: DrillTimer

    var totalMinutes: Int {
        let seconds = timer.rounds * timer.workSeconds + max(timer.rounds - 1, 0) * timer.restSeconds
        return Int((Double(seconds) / 60).rounded(.up))
    }
}

struct QuizQuestion: Codable, Identifiable, Hashable {
    let id: String
    let question: String
    let options: [String]
    let answerIndex: Int
    let explanation: String
    let ruleTopicId: String
}

struct AppContent {
    let ruleCategories: [RuleCategory]
    let levels: [SkillLevel]
    let lessons: [Lesson]
    let drills: [Drill]
    let quiz: [QuizQuestion]
    let narration: NarrationManifest

    var allRuleTopics: [RuleTopic] { ruleCategories.flatMap(\.topics) }

    func ruleTopic(id: String) -> RuleTopic? { allRuleTopics.first { $0.id == id } }
    func level(id: String) -> SkillLevel? { levels.first { $0.id == id } }
    func lessons(forLevel levelId: String) -> [Lesson] { lessons.filter { $0.levelId == levelId } }
    func drills(forLevel levelId: String) -> [Drill] { drills.filter { $0.levelId == levelId } }
    func drill(id: String) -> Drill? { drills.first { $0.id == id } }
    func lesson(id: String) -> Lesson? { lessons.first { $0.id == id } }
}
