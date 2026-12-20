
import Foundation

// MARK: - Modelos del ranking

public struct RankingEntry: Identifiable, Hashable {
    public let id: String
    public let name: String
    public let bestStreak: Int
    public let isCurrentUser: Bool
    public let avatarSymbol: String
    public let avatarColorIndex: Int

    public init(id: String,
                name: String,
                bestStreak: Int,
                isCurrentUser: Bool = false,
                avatarSymbol: String = "volleyball.fill",
                avatarColorIndex: Int = 0) {
        self.id = id
        self.name = name
        self.bestStreak = bestStreak
        self.isCurrentUser = isCurrentUser
        self.avatarSymbol = avatarSymbol
        self.avatarColorIndex = avatarColorIndex
    }
}

/// Entrada ya colocada en la clasificación (con su puesto).
public struct RankedEntry: Identifiable, Hashable {
    public let position: Int
    public let entry: RankingEntry
    public var id: String { entry.id }
}

// MARK: - Servicio (preparado para CloudKit / backend)

public protocol RankingService {
    /// true mientras los datos no vengan de un servidor real
    var isDemo: Bool { get }
    /// Jugadores que compiten en el ranking del deporte (sin necesidad de incluir al usuario actual)
    func fetchRanking(sportId: String) async throws -> [RankingEntry]
    /// Envía la racha del usuario (el servidor se queda con la mejor) junto con su nick y avatar
    func submitScore(sportId: String, name: String, streak: Int,
                     avatarSymbol: String, avatarColorIndex: Int) async throws
    /// Borra al usuario del ranking (cuando desactiva "Competir en ranking")
    func removeScore(sportId: String) async throws
}

/// Implementación local con jugadores de demostración, hasta conectar un backend real.
public struct LocalRankingService: RankingService {
    public init() {}

    public var isDemo: Bool { true }

    private let demoPlayers: [(String, Int)] = [
        ("Marta", 23), ("Javi", 19), ("Lucía", 17), ("Carlos", 15), ("Paula", 12),
        ("Dani", 10), ("Sofía", 8), ("Álvaro", 6), ("Irene", 4), ("Hugo", 2)
    ]

    public func fetchRanking(sportId: String) async throws -> [RankingEntry] {
        demoPlayers.enumerated().map { index, player in
            RankingEntry(id: "demo-\(player.0)",
                         name: player.0,
                         bestStreak: player.1,
                         avatarSymbol: AvatarCatalog.balls[index % AvatarCatalog.balls.count].symbol,
                         avatarColorIndex: index % AvatarCatalog.colors.count)
        }
    }

    public func submitScore(sportId: String, name: String, streak: Int,
                            avatarSymbol: String, avatarColorIndex: Int) async throws {
        // Sin backend: no hay nada que enviar.
    }

    public func removeScore(sportId: String) async throws {
        // Sin backend: no hay nada que borrar.
    }
}

// MARK: - Clasificación

public enum RankingBuilder {
    /// Ordena por racha (de mayor a menor). Los empates comparten puesto (1, 2, 2, 4...).
    public static func build(others: [RankingEntry], me: RankingEntry?) -> [RankedEntry] {
        var all = others.filter { !$0.isCurrentUser }
        if let me { all.append(me) }

        all.sort { a, b in
            if a.bestStreak != b.bestStreak { return a.bestStreak > b.bestStreak }
            return a.name.localizedCompare(b.name) == .orderedAscending
        }

        var result: [RankedEntry] = []
        var lastScore: Int?
        var lastPosition = 0
        for (index, entry) in all.enumerated() {
            let position = (entry.bestStreak == lastScore) ? lastPosition : index + 1
            result.append(RankedEntry(position: position, entry: entry))
            lastScore = entry.bestStreak
            lastPosition = position
        }
        return result
    }
}
