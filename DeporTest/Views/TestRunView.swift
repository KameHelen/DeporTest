
import SwiftUI

struct TestRunView: View {
    enum Source: Equatable {
        case fixed(topicId: String, difficulty: Difficulty, testSetId: String)
        case random(Difficulty)
        case category(QuestionCategory)
    }

    let allQuestions: [Question]
    let quizMode: QuizMode
    let source: Source

    @EnvironmentObject var appState: AppState
    @Environment(\.dismiss) private var dismiss

    @State private var prepared = false
    @State private var sessionQuestions: [Question] = []
    @State private var currentIndex = 0
    /// Respuesta seleccionada en cada pregunta (por posición en la sesión)
    @State private var answers: [Int: Set<String>] = [:]
    /// Modo estudio: preguntas ya confirmadas (con corrección a la vista)
    @State private var confirmed: Set<Int> = []
    @State private var finished = false
    @State private var correctCount = 0

    // MARK: Derivados

    private var difficulty: Difficulty? {
        switch source {
        case let .fixed(_, difficulty, _): return difficulty
        case let .random(difficulty): return difficulty
        case .category: return nil
        }
    }

    private var total: Int { sessionQuestions.count }

    /// Estudio: contestada = confirmada. Examen: contestada = tiene alguna opción marcada.
    private func isAnswered(_ index: Int) -> Bool {
        switch quizMode {
        case .study: return confirmed.contains(index)
        case .exam: return !(answers[index] ?? []).isEmpty
        }
    }

    private var answeredCount: Int {
        sessionQuestions.indices.filter { isAnswered($0) }.count
    }

    private var allAnswered: Bool {
        total > 0 && answeredCount == total
    }

    /// Estudio: verde/rojo según acierto. Examen: todos sin color.
    private var trackerStates: [TrackerState] {
        sessionQuestions.indices.map { index in
            guard quizMode == .study, confirmed.contains(index) else { return .pending }
            return sessionQuestions[index].isCorrect(answers[index] ?? []) ? .correct : .wrong
        }
    }

    private func selectionBinding(_ index: Int) -> Binding<Set<String>> {
        Binding(
            get: { answers[index] ?? [] },
            set: { answers[index] = $0 }
        )
    }

    // MARK: Cuerpo

    var body: some View {
        ScrollViewReader { proxy in
            ScrollView {
                VStack(alignment: .leading, spacing: 16) {
                    if !prepared {
                        ProgressView("Preparando preguntas...")
                            .frame(maxWidth: .infinity)
                    } else if sessionQuestions.isEmpty {
                        Text("No hay preguntas disponibles para este test.")
                            .foregroundStyle(Color.secondary)
                    } else if finished {
                        resultView
                    } else {
                        questionScreen
                    }
                }
                .padding(20)
                .id("top")
            }
            .onChange(of: currentIndex) { _, _ in
                withAnimation { proxy.scrollTo("top", anchor: .top) }
            }
        }
        .appBackground()
        .navigationTitle(quizMode.title)
        .navigationBarTitleDisplayMode(.inline)
        .onAppear {
            if !prepared { startNewSession() }
        }
    }

    // MARK: Sesión

    private func startNewSession() {
        let filtered: [Question]
        let uniqueGroups: Bool
        switch source {
        case let .fixed(topicId, difficulty, testSetId):
            filtered = allQuestions.filter {
                $0.topicId == topicId && $0.difficulty == difficulty && $0.testSetId == testSetId
            }
            uniqueGroups = false
        case let .random(diff):
            filtered = allQuestions.filter { $0.difficulty == diff }
            uniqueGroups = true
        case let .category(category):
            filtered = allQuestions.filter { $0.category == category }
            uniqueGroups = true
        }
        // Se baraja el orden de las preguntas y de las opciones en CADA inicio
        sessionQuestions = Array(filtered.shuffledForSession(uniqueGroups: uniqueGroups).prefix(10))
        currentIndex = 0
        answers = [:]
        confirmed = []
        correctCount = 0
        finished = false
        prepared = true
    }

    // MARK: Pantalla de pregunta

    @ViewBuilder
    private var questionScreen: some View {
        let q = sessionQuestions[currentIndex]
        let locked = quizMode == .study && confirmed.contains(currentIndex)

        HStack(spacing: 8) {
            Text(headerText)
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(Color.secondary)
            Spacer()
            if let difficulty { DifficultyChip(difficulty: difficulty) }
            ModeBadge(mode: quizMode)
        }

        QuestionTracker(states: trackerStates, current: currentIndex) { go(to: $0) }

        QuestionHeader(question: q)

        QuestionOptionsView(question: q, selection: selectionBinding(currentIndex), answered: locked)

        if locked {
            AnswerFeedbackView(question: q,
                               isCorrect: q.isCorrect(answers[currentIndex] ?? []),
                               showExplanation: quizMode.showsExplanations)
        }

        actionArea

        navigationRow
    }

    private var headerText: String {
        var text = "Pregunta \(currentIndex + 1) de \(total)"
        if quizMode == .exam {
            text += " · \(answeredCount) contestadas"
        }
        return text
    }

    @ViewBuilder
    private var actionArea: some View {
        let isLast = currentIndex == total - 1
        if quizMode == .study && !confirmed.contains(currentIndex) {
            Button("Confirmar") { confirmed.insert(currentIndex) }
                .buttonStyle(PrimaryButtonStyle())
                .disabled((answers[currentIndex] ?? []).isEmpty)
        } else if isLast {
            VStack(spacing: 6) {
                Button("Finalizar") { finish() }
                    .buttonStyle(PrimaryButtonStyle())
                    .disabled(!allAnswered)
                if !allAnswered {
                    let missing = total - answeredCount
                    Text("Te \(missing == 1 ? "falta" : "faltan") \(missing) \(missing == 1 ? "pregunta" : "preguntas") por contestar")
                        .font(.footnote)
                        .foregroundStyle(Color.secondary)
                }
            }
        }
    }

    private var navigationRow: some View {
        HStack {
            Button {
                go(to: currentIndex - 1)
            } label: {
                HStack(spacing: 4) {
                    Image(systemName: "chevron.left")
                    Text("Anterior")
                }
            }
            .disabled(currentIndex == 0)

            Spacer()

            Button {
                go(to: currentIndex + 1)
            } label: {
                HStack(spacing: 4) {
                    Text("Siguiente")
                    Image(systemName: "chevron.right")
                }
            }
            .disabled(currentIndex >= total - 1)
        }
        .font(.subheadline.weight(.semibold))
        .padding(.top, 4)
    }

    private func go(to index: Int) {
        guard sessionQuestions.indices.contains(index) else { return }
        withAnimation(.easeInOut(duration: 0.15)) {
            currentIndex = index
        }
    }

    // MARK: Final

    private func finish() {
        correctCount = sessionQuestions.indices
            .filter { sessionQuestions[$0].isCorrect(answers[$0] ?? []) }
            .count
        finished = true
        persistAttempt()
    }

    @ViewBuilder
    private var resultView: some View {
        let passed = TestAttempt(correctCount: correctCount, total: total).passed()
        let color = passed ? AppTheme.success : AppTheme.danger
        VStack(spacing: 18) {
            ModeBadge(mode: quizMode)
            ScoreRing(value: correctCount, total: total, color: color)
                .padding(.top, 4)
            Text(passed ? "¡Aprobado!" : "No aprobado")
                .font(.title.bold())
                .foregroundStyle(color)
            Text(passed ? "Has superado el mínimo de 8 aciertos." : "Necesitas al menos 8 de 10 para aprobar.")
                .font(.subheadline)
                .foregroundStyle(Color.secondary)
            VStack(spacing: 10) {
                Button("Repetir") { startNewSession() }
                    .buttonStyle(PrimaryButtonStyle())
                Button("Volver") { dismiss() }
                    .buttonStyle(SecondaryButtonStyle())
            }
            .padding(.top, 8)
        }
        .frame(maxWidth: .infinity)
    }

    // MARK: Persistencia

    private func persistAttempt() {
        guard case let .fixed(_, _, testSetId) = source else { return }
        let attempt = TestAttempt(correctCount: correctCount, total: total)
        let key = AppState.progressKey(testSetId: testSetId, mode: quizMode)
        var progress = appState.testsProgress[key] ?? TestProgress(id: key)
        progress.attempts.append(attempt)
        progress.lastStatusGreen = attempt.passed()   // se recalcula en cada intento
        appState.testsProgress[key] = progress
        QuestionBankLoader.shared.saveTestsProgress(appState.testsProgress)
    }
}
