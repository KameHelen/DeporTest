
import Foundation

public enum QuestionBankLoaderError: Error {
    case resourceNotFound
    case decodingFailed
    case encodingFailed
    case writeFailed
    case readFailed
}

public final class QuestionBankLoader {
    public static let shared = QuestionBankLoader()
    private init() {}

    private let decoder: JSONDecoder = {
        let d = JSONDecoder()
        d.dateDecodingStrategy = .iso8601
        return d
    }()

    private let encoder: JSONEncoder = {
        let e = JSONEncoder()
        e.dateEncodingStrategy = .iso8601
        e.outputFormatting = [.prettyPrinted, .sortedKeys]
        return e
    }()

    // MARK: - Paths
    private func documentsURL() throws -> URL {
        let urls = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)
        guard let url = urls.first else { throw QuestionBankLoaderError.readFailed }
        return url
    }

    private func fileURL(fileName: String) throws -> URL {
        try documentsURL().appendingPathComponent(fileName)
    }

    // MARK: - Load seed questions
    public func loadQuestions(resource: String, withExtension: String = "json") throws -> [Question] {
        guard let url = Bundle.main.url(forResource: resource, withExtension: withExtension) else {
            throw QuestionBankLoaderError.resourceNotFound
        }
        let data = try Data(contentsOf: url)
        do {
            return try decoder.decode([Question].self, from: data)
        } catch {
            print("Decoding error: \(error)")
            throw QuestionBankLoaderError.decodingFailed
        }
    }

    // MARK: - Contenido opcional (señales, normativa)

    /// Si el archivo no existe devuelve una lista vacía: es contenido opcional.
    private func loadOptionalList<T: Decodable>(resource: String) -> [T] {
        guard let url = Bundle.main.url(forResource: resource, withExtension: "json") else { return [] }
        do {
            let data = try Data(contentsOf: url)
            return try decoder.decode([T].self, from: data)
        } catch {
            print("No se pudo leer \(resource).json: \(error)")
            return []
        }
    }

    public func loadSignals(resource: String) -> [RefereeSignal] {
        loadOptionalList(resource: resource)
    }

    public func loadRuleUpdates(resource: String) -> [RuleUpdate] {
        loadOptionalList(resource: resource)
    }

    // MARK: - Progress persistence
    public func loadTestsProgress() -> [String: TestProgress] {
        do {
            let url = try fileURL(fileName: "tests_progress.json")
            guard FileManager.default.fileExists(atPath: url.path) else { return [:] }
            let data = try Data(contentsOf: url)
            return try decoder.decode([String: TestProgress].self, from: data)
        } catch {
            return [:]
        }
    }

    public func saveTestsProgress(_ progress: [String: TestProgress]) {
        do {
            let url = try fileURL(fileName: "tests_progress.json")
            let data = try encoder.encode(progress)
            try data.write(to: url, options: .atomic)
        } catch {
            print("Failed to save tests progress: \(error)")
        }
    }

    public func loadExtremeProgress() -> ExtremeProgress {
        do {
            let url = try fileURL(fileName: "extreme_progress.json")
            guard FileManager.default.fileExists(atPath: url.path) else { return ExtremeProgress() }
            let data = try Data(contentsOf: url)
            return try decoder.decode(ExtremeProgress.self, from: data)
        } catch {
            return ExtremeProgress()
        }
    }

    public func saveExtremeProgress(_ progress: ExtremeProgress) {
        do {
            let url = try fileURL(fileName: "extreme_progress.json")
            let data = try encoder.encode(progress)
            try data.write(to: url, options: .atomic)
        } catch {
            print("Failed to save extreme progress: \(error)")
        }
    }

    // MARK: - Profile persistence
    public func loadProfile() -> UserProfile {
        do {
            let url = try fileURL(fileName: "profile.json")
            guard FileManager.default.fileExists(atPath: url.path) else { return UserProfile() }
            let data = try Data(contentsOf: url)
            return try decoder.decode(UserProfile.self, from: data)
        } catch {
            return UserProfile()
        }
    }

    public func saveProfile(_ profile: UserProfile) {
        do {
            let url = try fileURL(fileName: "profile.json")
            let data = try encoder.encode(profile)
            try data.write(to: url, options: .atomic)
        } catch {
            print("Failed to save profile: \(error)")
        }
    }
}
