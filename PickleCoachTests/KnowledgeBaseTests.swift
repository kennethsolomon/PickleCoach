import Testing
@testable import PickleCoach

@MainActor
struct KnowledgeBaseTests {
    private let knowledge: KnowledgeBase

    init() throws {
        knowledge = KnowledgeBase(content: try ContentLoader.loadBundled(from: .main))
    }

    private func topIds(_ query: String) -> [String] {
        knowledge.search(query, limit: 3).map(\.document.id)
    }

    @Test(arguments: [
        ("Can I stand in the kitchen?", "rule:kitchen"),
        ("What is the non-volley zone?", "rule:kitchen"),
        ("How do I call the score in doubles?", "rule:calling-score"),
        ("is a let serve replayed if it hits the net", "rule:serve-placement"),
        ("what makes a volley serve legal", "rule:volley-serve"),
        ("how does the double bounce rule work", "rule:two-bounce"),
        ("how do I hit a third shot drop", "lesson:third-shot-drop"),
        ("partners disagree on a line call", "rule:line-call-ethics"),
        ("can I hit around the post", "rule:ball-and-net"),
    ])
    func findsRelevantDocument(query: String, expectedPrefix: String) {
        let ids = topIds(query)
        #expect(ids.contains { $0.hasPrefix(expectedPrefix) }, "Query '\(query)' returned \(ids)")
    }

    @Test func emptyQueryReturnsNothing() {
        #expect(knowledge.search("   ").isEmpty)
        #expect(knowledge.search("the and of").isEmpty)
    }

    @Test func promptIncludesNotesAndQuestion() {
        let docs = knowledge.search("kitchen volley", limit: 2).map(\.document)
        let prompt = CoachModel.prompt(question: "Can I volley in the kitchen?", sources: docs)
        #expect(prompt.contains("Reference notes:"))
        #expect(prompt.contains("Player question: Can I volley in the kitchen?"))
        #expect(prompt.contains(docs[0].title))
    }
}
