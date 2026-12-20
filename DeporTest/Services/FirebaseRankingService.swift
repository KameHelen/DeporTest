
import Foundation
import FirebaseAuth
import FirebaseFirestore

/// Ranking real en Firebase.
///
/// Estructura en Firestore (una colección por deporte, un documento por usuario):
///
///     sports/{sportId}/players/{uid}
///         nick: String
///         bestStreak: Int
///         avatarSymbol: String
///         avatarColorIndex: Int
///         updatedAt: Timestamp
///
/// El `uid` lo da Firebase Authentication (acceso anónimo): cada instalación
/// tiene su identificador sin pedir email ni contraseña.
public final class FirebaseRankingService: RankingService {

    public init() {}

    public var isDemo: Bool { false }

    /// Máximo de jugadores que se descargan en el ranking.
    private let maxPlayers = 100

    // Se consulta en cada uso (no se guarda) para no tocar Firestore antes de
    // que FirebaseApp.configure() se haya ejecutado.
    private var db: Firestore { Firestore.firestore() }

    private func players(_ sportId: String) -> CollectionReference {
        db.collection("sports").document(sportId).collection("players")
    }

    /// Devuelve el id del usuario; si aún no tiene, crea la cuenta anónima.
    private func currentUserId() async throws -> String {
        if let user = Auth.auth().currentUser { return user.uid }
        let result = try await Auth.auth().signInAnonymously()
        return result.user.uid
    }

    // MARK: RankingService

    public func fetchRanking(sportId: String) async throws -> [RankingEntry] {
        let uid = try await currentUserId()
        let snapshot = try await players(sportId)
            .order(by: "bestStreak", descending: true)
            .limit(to: maxPlayers)
            .getDocuments()

        return snapshot.documents.compactMap { doc in
            let data = doc.data()
            guard let nick = data["nick"] as? String,
                  let best = data["bestStreak"] as? Int else { return nil }
            return RankingEntry(
                id: doc.documentID,
                name: nick,
                bestStreak: best,
                isCurrentUser: doc.documentID == uid,
                avatarSymbol: data["avatarSymbol"] as? String ?? "volleyball.fill",
                avatarColorIndex: data["avatarColorIndex"] as? Int ?? 0)
        }
    }

    public func submitScore(sportId: String, name: String, streak: Int,
                            avatarSymbol: String, avatarColorIndex: Int) async throws {
        let uid = try await currentUserId()
        let ref = players(sportId).document(uid)

        // Nunca baja la mejor racha ya guardada
        let existing = try await ref.getDocument()
        let previousBest = existing.data()?["bestStreak"] as? Int ?? 0

        let nick = String(name.trimmingCharacters(in: .whitespacesAndNewlines).prefix(20))
        guard !nick.isEmpty else { return }

        try await ref.setData([
            "nick": nick,
            "bestStreak": max(previousBest, streak),
            "avatarSymbol": avatarSymbol,
            "avatarColorIndex": avatarColorIndex,
            "updatedAt": FieldValue.serverTimestamp()
        ])
    }

    public func removeScore(sportId: String) async throws {
        let uid = try await currentUserId()
        try await players(sportId).document(uid).delete()
    }
}
