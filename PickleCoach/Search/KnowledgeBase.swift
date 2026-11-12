import Foundation
import NaturalLanguage

struct KnowledgeDocument: Identifiable, Hashable {
    enum Source: Hashable {
        case rule(topicId: String)
        case lesson(lessonId: String)
    }

    let id: String
    let title: String
    let reference: String
    let body: String
    let source: Source
}

struct KnowledgeHit: Hashable {
    let document: KnowledgeDocument
    let score: Double
}

/// Small keyword index over the app's rules and lessons. Used to ground the on-device model.
struct KnowledgeBase {
    private struct Indexed {
        let document: KnowledgeDocument
        let titleTerms: [String: Int]
        let bodyTerms: [String: Int]
        let length: Int
    }

    private let entries: [Indexed]
    private let idf: [String: Double]
    private let averageLength: Double

    init(documents: [KnowledgeDocument]) {
        let indexed = documents.map { doc in
            let title = Self.terms(in: doc.title)
            let body = Self.terms(in: doc.body)
            return Indexed(document: doc, titleTerms: Self.counts(title), bodyTerms: Self.counts(body), length: body.count + title.count)
        }
        var documentFrequency: [String: Int] = [:]
        for entry in indexed {
            for term in Set(entry.titleTerms.keys).union(entry.bodyTerms.keys) {
                documentFrequency[term, default: 0] += 1
            }
        }
        let n = Double(max(indexed.count, 1))
        idf = documentFrequency.mapValues { log(1 + (n - Double($0) + 0.5) / (Double($0) + 0.5)) }
        averageLength = indexed.isEmpty ? 1 : Double(indexed.map(\.length).reduce(0, +)) / n
        entries = indexed
    }

    init(content: AppContent) {
        var docs: [KnowledgeDocument] = []
        for category in content.ruleCategories {
            for topic in category.topics {
                let body = ([topic.summary] + topic.points + [topic.keywords.joined(separator: " ")]).joined(separator: "\n")
                docs.append(KnowledgeDocument(id: "rule:\(topic.id)", title: topic.title, reference: topic.refLabel,
                                              body: body, source: .rule(topicId: topic.id)))
            }
        }
        for lesson in content.lessons {
            let body = ([lesson.summary] + lesson.steps + lesson.cues + lesson.mistakes.map { "Mistake: \($0)" }).joined(separator: "\n")
            docs.append(KnowledgeDocument(id: "lesson:\(lesson.id)", title: lesson.title, reference: "Technique guide",
                                          body: body, source: .lesson(lessonId: lesson.id)))
        }
        self.init(documents: docs)
    }

    func search(_ query: String, limit: Int = 3) -> [KnowledgeHit] {
        let queryTerms = Set(Self.terms(in: query))
        guard !queryTerms.isEmpty else { return [] }
        let k1 = 1.2
        let b = 0.75
        let hits = entries.compactMap { entry -> KnowledgeHit? in
            var score = 0.0
            for term in queryTerms {
                guard let weight = idf[term] else { continue }
                let tf = Double(entry.bodyTerms[term, default: 0]) + 3 * Double(entry.titleTerms[term, default: 0])
                guard tf > 0 else { continue }
                let norm = tf * (k1 + 1) / (tf + k1 * (1 - b + b * Double(entry.length) / averageLength))
                score += weight * norm
            }
            return score > 0 ? KnowledgeHit(document: entry.document, score: score) : nil
        }
        return Array(hits.sorted { $0.score > $1.score }.prefix(limit))
    }

    // MARK: Text processing

    /// Applied after hyphens become spaces.
    private static let phrases: [(String, String)] = [
        ("non volley zone", "kitchen"), ("nvz", "kitchen"),
        ("two bounce", "twobounce"), ("double bounce", "twobounce"),
        ("side out", "sideout"), ("foot fault", "footfault"), ("around the post", "atp"),
        ("third shot", "thirdshot"), ("3rd shot", "thirdshot"),
        ("drop serve", "dropserve"), ("volley serve", "volleyserve"),
        ("rally scoring", "rallyscoring"), ("time out", "timeout"),
        ("0 0 2", "zerozerotwo"), ("zero zero two", "zerozerotwo"),
    ]

    private static let stopWords: Set<String> = [
        "a", "an", "the", "is", "are", "was", "were", "be", "to", "of", "and", "or", "in", "on", "at", "it", "its",
        "i", "my", "me", "you", "your", "we", "our", "they", "their", "can", "could", "should", "would", "do", "does",
        "did", "what", "when", "where", "how", "why", "which", "who", "if", "that", "this", "with", "for", "from",
        "about", "as", "by", "so", "but", "not", "no", "yes", "any", "there", "than", "then", "have", "has", "will",
        "allowed", "legal", "rule", "rules", "pickleball", "ball", "happens", "mean", "means", "get",
    ]

    static func terms(in text: String) -> [String] {
        var lowered = text.lowercased().replacingOccurrences(of: "-", with: " ")
        for (phrase, token) in phrases {
            lowered = lowered.replacingOccurrences(of: phrase, with: " \(token) ")
        }
        let tagger = NLTagger(tagSchemes: [.lemma])
        tagger.string = lowered
        var result: [String] = []
        tagger.enumerateTags(in: lowered.startIndex..<lowered.endIndex, unit: .word, scheme: .lemma,
                             options: [.omitPunctuation, .omitWhitespace]) { tag, range in
            let word = (tag?.rawValue ?? String(lowered[range])).lowercased()
            if word.count > 1 && !stopWords.contains(word) && word.rangeOfCharacter(from: .alphanumerics) != nil {
                result.append(word)
            }
            return true
        }
        return result
    }

    private static func counts(_ terms: [String]) -> [String: Int] {
        terms.reduce(into: [:]) { $0[$1, default: 0] += 1 }
    }
}
