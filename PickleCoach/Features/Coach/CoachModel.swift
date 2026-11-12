import Foundation
import FoundationModels
import Observation

struct ChatMessage: Identifiable, Equatable {
    enum Role: Equatable {
        case user
        case coach
        case notice
    }

    let id = UUID()
    let role: Role
    var text: String
    var sources: [KnowledgeDocument] = []
    var isError = false
}

@Observable
final class CoachModel {
    private(set) var messages: [ChatMessage] = []
    private(set) var isResponding = false

    private let knowledge: KnowledgeBase
    private let model = SystemLanguageModel.default
    private var session: LanguageModelSession

    static let instructions = """
    You are a friendly pickleball coach and rules expert inside the PickleCoach app.
    Rules follow the 2026 USA Pickleball Official Rulebook.
    Each question comes with reference notes from the app. Base every rules answer on those notes.
    If the notes do not cover the question, say you are not certain and suggest checking the official USA Pickleball rulebook.
    Cite rule numbers from the notes when relevant (for example "Rule 7.C"). Never invent rule numbers.
    Keep answers short and practical: under 150 words unless the player asks for more detail.
    For technique questions, give clear step-by-step tips a recreational player can use right away.
    """

    init(knowledge: KnowledgeBase) {
        self.knowledge = knowledge
        session = LanguageModelSession(instructions: Self.instructions)
    }

    var availability: SystemLanguageModel.Availability { model.availability }

    func prewarm() {
        session.prewarm()
    }

    func clear() {
        messages.removeAll()
        session = LanguageModelSession(instructions: Self.instructions)
    }

    func send(_ question: String) async {
        let trimmed = question.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty, !isResponding else { return }

        let hits = knowledge.search(trimmed, limit: 3)
        let sources = hits.map(\.document)
        messages.append(ChatMessage(role: .user, text: trimmed))
        messages.append(ChatMessage(role: .coach, text: "", sources: sources))
        let replyIndex = messages.count - 1
        isResponding = true
        defer { isResponding = false }

        let prompt = Self.prompt(question: trimmed, sources: sources)
        do {
            try await stream(prompt: prompt, into: replyIndex)
        } catch LanguageModelSession.GenerationError.exceededContextWindowSize {
            session = LanguageModelSession(instructions: Self.instructions)
            messages.insert(ChatMessage(role: .notice, text: "The conversation got too long for the on-device model, so I started a fresh context. Earlier messages are no longer remembered."), at: replyIndex)
            do {
                try await stream(prompt: prompt, into: replyIndex + 1)
            } catch {
                fail(error, at: replyIndex + 1)
            }
        } catch {
            fail(error, at: replyIndex)
        }
    }

    private func stream(prompt: String, into index: Int) async throws {
        let responseStream = session.streamResponse(to: prompt)
        for try await snapshot in responseStream {
            messages[index].text = snapshot.content
        }
    }

    private func fail(_ error: Error, at index: Int) {
        messages[index].isError = true
        messages[index].text = Self.describe(error)
    }

    static func prompt(question: String, sources: [KnowledgeDocument]) -> String {
        guard !sources.isEmpty else {
            return """
            Reference notes: none matched this question.

            Player question: \(question)
            """
        }
        let notes = sources.enumerated().map { index, doc in
            let body = doc.body.count > 700 ? String(doc.body.prefix(700)) + "…" : doc.body
            return "[\(index + 1)] \(doc.title) (\(doc.reference))\n\(body)"
        }.joined(separator: "\n\n")
        return """
        Reference notes:
        \(notes)

        Player question: \(question)
        """
    }

    static func describe(_ error: Error) -> String {
        if let generation = error as? LanguageModelSession.GenerationError {
            switch generation {
            case .guardrailViolation:
                return "Apple Intelligence declined to answer that one. Try rephrasing your question."
            case .unsupportedLanguageOrLocale:
                return "Apple Intelligence doesn't support this language yet. Try asking in English."
            case .assetsUnavailable:
                return "The on-device model isn't ready yet (it may still be downloading). Try again in a few minutes."
            case .rateLimited:
                return "Too many requests right now. Wait a moment and try again."
            default:
                return "The on-device model couldn't answer: \(generation.localizedDescription)"
            }
        }
        return "Something went wrong: \(error.localizedDescription)"
    }
}
