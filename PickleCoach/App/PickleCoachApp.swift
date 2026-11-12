import Observation
import SwiftData
import SwiftUI

@Observable
final class AppState {
    let content: AppContent
    let coach: CoachModel
    let ruleIndex: KnowledgeBase
    let narrator = AudioNarrator()

    init(content: AppContent) {
        self.content = content
        coach = CoachModel(knowledge: KnowledgeBase(content: content))
        ruleIndex = KnowledgeBase(documents: content.allRuleTopics.map {
            KnowledgeDocument(id: $0.id, title: $0.title, reference: $0.refLabel,
                              body: ([$0.summary] + $0.points + $0.keywords).joined(separator: " "),
                              source: .rule(topicId: $0.id))
        })
    }
}

@main
struct PickleCoachApp: App {
    private let loadResult: Result<AppState, Error>

    init() {
        loadResult = Result { AppState(content: try ContentLoader.loadBundled()) }
    }

    var body: some Scene {
        WindowGroup {
            switch loadResult {
            case .success(let state):
                RootView()
                    .environment(state)
                    .modelContainer(for: [CompletedItem.self, QuizAttempt.self])
            case .failure(let error):
                ContentUnavailableView("Couldn't Load Content", systemImage: "exclamationmark.triangle",
                                       description: Text(error.localizedDescription))
            }
        }
    }
}

struct RootView: View {
    var body: some View {
        TabView {
            Tab("Learn", systemImage: "figure.pickleball") { LearnView() }
            Tab("Rules", systemImage: "book.closed") { RulesView() }
            Tab("Coach", systemImage: "sparkles") { CoachView() }
            Tab("Practice", systemImage: "stopwatch") { PracticeView() }
            Tab("Score", systemImage: "number.square") { ScoreKeeperView() }
        }
    }
}
