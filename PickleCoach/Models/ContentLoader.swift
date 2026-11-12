import Foundation

enum ContentLoadError: LocalizedError {
    case missingResource(name: String)
    case unreadable(name: String, underlying: Error)
    case invalidJSON(name: String, underlying: Error)

    var errorDescription: String? {
        switch self {
        case .missingResource(let name):
            "Bundled content file '\(name).json' is missing from the app bundle."
        case .unreadable(let name, let underlying):
            "Could not read '\(name).json': \(underlying.localizedDescription)"
        case .invalidJSON(let name, let underlying):
            "Content file '\(name).json' has invalid data: \(underlying)"
        }
    }
}

enum ContentLoader {
    static func loadBundled(from bundle: Bundle = .main) throws -> AppContent {
        AppContent(
            ruleCategories: try decode([RuleCategory].self, named: "rules", in: bundle),
            levels: try decode([SkillLevel].self, named: "levels", in: bundle),
            lessons: try decode([Lesson].self, named: "lessons", in: bundle),
            drills: try decode([Drill].self, named: "drills", in: bundle),
            quiz: try decode([QuizQuestion].self, named: "quiz", in: bundle),
            narration: try decode(NarrationManifest.self, named: "narration", in: bundle)
        )
    }

    private static func decode<T: Decodable>(_ type: T.Type, named name: String, in bundle: Bundle) throws -> T {
        guard let url = bundle.url(forResource: name, withExtension: "json") else {
            throw ContentLoadError.missingResource(name: name)
        }
        let data: Data
        do {
            data = try Data(contentsOf: url)
        } catch {
            throw ContentLoadError.unreadable(name: name, underlying: error)
        }
        do {
            return try JSONDecoder().decode(T.self, from: data)
        } catch {
            throw ContentLoadError.invalidJSON(name: name, underlying: error)
        }
    }
}
