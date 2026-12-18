
import Foundation
import Combine

// MARK: - Core Models

public struct Sport: Codable, Identifiable, Hashable {
    public let id: String
    public let name: String
    /// Nombre de un SF Symbol para la tarjeta del deporte en la pantalla de inicio
    public var symbol: String = "sportscourt.fill"
}

public struct Topic: Codable, Identifiable, Hashable {
    public let id: String
    public let sportId: String
    public let name: String
    public let order: Int
}

public enum Difficulty: String, Codable, CaseIterable, Hashable {
    case easy
    case medium
    case hard

    public var displayName: String {
        switch self {
        case .easy: return "Fácil"
        case .medium: return "Medio"
        case .hard: return "Difícil"
        }
    }
}

public struct TestSet: Codable, Identifiable, Hashable {
    public let id: String
    public let sportId: String
    public let topicId: String
    public let name: String
    public let order: Int
    public let difficulty: Difficulty
}

public enum QuestionType: String, Codable, Hashable {
    case singleChoice
    case multipleChoice
    case trueFalse
}

public struct QuestionOption: Codable, Identifiable, Hashable {
    public let id: String
    public let text: String
}

public struct Question: Codable, Identifiable, Hashable {
    public let id: String
    public let sportId: String
    public let topicId: String
    public let testSetId: String?
    public let type: QuestionType
    public let prompt: String
    public let options: [QuestionOption]
    public let correctOptionIDs: [String]
    public let explanation: String?
    public let ruleReference: String?
    public let difficulty: Difficulty
    public let tags: [String]

    /// true si la selección coincide exactamente con las opciones correctas
    public func isCorrect(_ selected: Set<String>) -> Bool {
        Set(correctOptionIDs) == selected
    }
}

public struct UserProfile: Codable, Hashable {
    public var name: String
    public var competeInRanking: Bool
    /// SF Symbol de la pelota elegida como avatar
    public var avatarSymbol: String
    /// Índice del color de filtro en `AvatarCatalog.colors`
    public var avatarColorIndex: Int

    // Init público: necesario porque AppState (public) lo usa como valor por defecto
    public init(name: String = "",
                competeInRanking: Bool = false,
                avatarSymbol: String = "volleyball.fill",
                avatarColorIndex: Int = 0) {
        self.name = name
        self.competeInRanking = competeInRanking
        self.avatarSymbol = avatarSymbol
        self.avatarColorIndex = avatarColorIndex
    }

    private enum CodingKeys: String, CodingKey {
        case name, competeInRanking, avatarSymbol, avatarColorIndex
    }

    // Los perfiles guardados antes de añadir el avatar no tienen esas claves:
    // se usan valores por defecto para no perder el nombre ni el opt-in.
    public init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        name = try c.decodeIfPresent(String.self, forKey: .name) ?? ""
        competeInRanking = try c.decodeIfPresent(Bool.self, forKey: .competeInRanking) ?? false
        avatarSymbol = try c.decodeIfPresent(String.self, forKey: .avatarSymbol) ?? "volleyball.fill"
        avatarColorIndex = try c.decodeIfPresent(Int.self, forKey: .avatarColorIndex) ?? 0
    }
}

public struct TestAttempt: Codable, Identifiable, Hashable {
    public let id: String
    public let date: Date
    public let correctCount: Int
    public let total: Int

    public init(id: String = UUID().uuidString, date: Date = Date(), correctCount: Int, total: Int) {
        self.id = id
        self.date = date
        self.correctCount = correctCount
        self.total = total
    }

    public func passed(threshold: Int = 8) -> Bool {
        return total == 10 && correctCount >= threshold
    }
}

public struct TestProgress: Codable, Identifiable, Hashable {
    // id equals testSetId
    public var id: String
    public var attempts: [TestAttempt]
    public var lastStatusGreen: Bool

    public init(id: String, attempts: [TestAttempt] = [], lastStatusGreen: Bool = false) {
        self.id = id
        self.attempts = attempts
        self.lastStatusGreen = lastStatusGreen
    }
}

public struct ExtremeAttempt: Codable, Identifiable, Hashable {
    public let id: String
    public let date: Date
    public let sportId: String
    public let streak: Int

    public init(id: String = UUID().uuidString, date: Date = Date(), sportId: String, streak: Int) {
        self.id = id
        self.date = date
        self.sportId = sportId
        self.streak = streak
    }
}

public struct ExtremeProgress: Codable, Hashable {
    public var bestStreak: Int
    public var history: [ExtremeAttempt]

    public init(bestStreak: Int = 0, history: [ExtremeAttempt] = []) {
        self.bestStreak = bestStreak
        self.history = history
    }
}

// MARK: - Session helpers

public extension Array where Element == Question {
    /// Baraja el orden de las preguntas y, dentro de cada una, el orden de sus opciones.
    /// Los IDs de las opciones no cambian, así que `correctOptionIDs` sigue siendo válido.
    func shuffledForSession() -> [Question] {
        return self.shuffled().map { q in
            Question(
                id: q.id,
                sportId: q.sportId,
                topicId: q.topicId,
                testSetId: q.testSetId,
                type: q.type,
                prompt: q.prompt,
                options: q.options.shuffled(),
                correctOptionIDs: q.correctOptionIDs,
                explanation: q.explanation,
                ruleReference: q.ruleReference,
                difficulty: q.difficulty,
                tags: q.tags
            )
        }
    }
}

// MARK: - App State

public final class AppState: ObservableObject {
    @Published public var profile: UserProfile {
        didSet { QuestionBankLoader.shared.saveProfile(profile) }
    }
    @Published public var testsProgress: [String: TestProgress]
    @Published public var extremeProgress: ExtremeProgress
    @Published public var allQuestions: [Question]
    @Published public var sports: [Sport]
    @Published public var topics: [Topic]
    @Published public var testSets: [TestSet]

    /// Servicio de ranking. Hoy es local (demo); para CloudKit/backend basta con
    /// pasar otra implementación de `RankingService` aquí, sin tocar las vistas.
    public let rankingService: any RankingService

    public init(profile: UserProfile = UserProfile(),
                testsProgress: [String: TestProgress] = [:],
                extremeProgress: ExtremeProgress = ExtremeProgress(),
                allQuestions: [Question] = [],
                sports: [Sport] = [],
                topics: [Topic] = [],
                testSets: [TestSet] = [],
                rankingService: any RankingService = LocalRankingService()) {
        self.rankingService = rankingService
        self.profile = profile
        self.testsProgress = testsProgress
        self.extremeProgress = extremeProgress
        self.allQuestions = allQuestions
        self.sports = sports
        self.topics = topics
        self.testSets = testSets
    }

    /// Carga el seed de Voleibol, sus temas, tests y el progreso guardado.
    /// Para añadir otro deporte: crear otra función análoga (o leer deportes/temas de JSON).
    public func loadVolleyball() throws {
        let loader = QuestionBankLoader.shared
        let questions = try loader.loadQuestions(resource: "volleyball_questions_seed")

        let sportId = "volleyball"
        let volleyballTopics = [
            Topic(id: "voleibol-saque", sportId: sportId, name: "Saque", order: 1),
            Topic(id: "voleibol-rotacion-posiciones", sportId: sportId, name: "Rotación y Posiciones", order: 2),
            Topic(id: "voleibol-toques", sportId: sportId, name: "Toques", order: 3),
            Topic(id: "voleibol-faltas-sanciones", sportId: sportId, name: "Faltas y Sanciones", order: 4)
        ]

        var sets: [TestSet] = []
        for topic in volleyballTopics {
            for (i, diff) in Difficulty.allCases.enumerated() {
                sets.append(TestSet(id: "\(topic.id)-\(diff.rawValue)-t1",
                                    sportId: sportId,
                                    topicId: topic.id,
                                    name: "\(diff.displayName) — Test 1",
                                    order: i + 1,
                                    difficulty: diff))
            }
        }

        allQuestions = questions
        sports = [Sport(id: sportId, name: "Voleibol", symbol: "volleyball.fill")]
        topics = volleyballTopics
        testSets = sets
        testsProgress = loader.loadTestsProgress()
        extremeProgress = loader.loadExtremeProgress()
        profile = loader.loadProfile()
    }
}
