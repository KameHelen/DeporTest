
import SwiftUI

// MARK: - SportsListView (inicio)

struct SportsListView: View {
    @EnvironmentObject var appState: AppState
    @State private var showProfile = false
    @State private var loadError: String?

    var body: some View {
        NavigationStack {
            GeometryReader { geo in
                ScrollView {
                    VStack(spacing: 32) {
                        Spacer(minLength: 0)
                        heroHeader
                        sportsSection
                        Spacer(minLength: 0)
                    }
                    .padding(.horizontal, 20)
                    .padding(.vertical, 24)
                    // El contenido ocupa como mínimo toda la pantalla: con pocos deportes queda
                    // centrado; al añadir más, crece y pasa a hacer scroll automáticamente.
                    .frame(maxWidth: .infinity, minHeight: geo.size.height)
                }
                .scrollBounceBehavior(.basedOnSize)
            }
            .appBackground()
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button { showProfile = true } label: {
                        AvatarView(symbol: appState.profile.avatarSymbol,
                                   colorIndex: appState.profile.avatarColorIndex,
                                   size: 34)
                    }
                    .accessibilityLabel("Perfil")
                }
            }
            .task { loadSeedIfNeeded() }
            .sheet(isPresented: $showProfile) {
                NavigationStack { ProfileView() }
                    .environmentObject(appState)
            }
            .alert("Error", isPresented: Binding(
                get: { loadError != nil },
                set: { if !$0 { loadError = nil } }
            )) {
                Button("OK", role: .cancel) { }
            } message: {
                Text(loadError ?? "")
            }
        }
    }

    private var heroHeader: some View {
        VStack(spacing: 10) {
            Image(systemName: "volleyball.fill")
                .font(.system(size: 48))
                .foregroundStyle(Color.white)
                .frame(width: 96, height: 96)
                .background(AppTheme.gradient, in: Circle())
                .shadow(color: AppTheme.primary.opacity(0.35), radius: 14, x: 0, y: 8)
            Text("DeporTest")
                .font(.system(size: 36, weight: .heavy, design: .rounded))
            Text("Estudia el reglamento de tu deporte")
                .font(.subheadline)
                .foregroundStyle(Color.secondary)
        }
    }

    private var sportsSection: some View {
        VStack(spacing: 14) {
            if appState.sports.isEmpty && loadError == nil {
                ProgressView()
            }
            ForEach(appState.sports) { sport in
                NavigationLink {
                    SportModeView(sportId: sport.id)
                } label: {
                    SportCard(sport: sport)
                }
                .buttonStyle(.plain)
            }
        }
    }

    private func loadSeedIfNeeded() {
        guard appState.allQuestions.isEmpty else { return }
        do {
            try appState.loadVolleyball()
        } catch QuestionBankLoaderError.resourceNotFound {
            loadError = "No se encuentra volleyball_questions_seed.json en el bundle. Revisa Target Membership y Copy Bundle Resources."
        } catch QuestionBankLoaderError.decodingFailed {
            loadError = "El archivo volleyball_questions_seed.json tiene un formato incorrecto."
        } catch {
            loadError = "No se pudo cargar el banco de preguntas."
        }
    }
}

struct SportCard: View {
    let sport: Sport

    var body: some View {
        HStack(spacing: 16) {
            Image(systemName: sport.symbol)
                .font(.system(size: 32))
                .frame(width: 64, height: 64)
                .background(Color.white.opacity(0.2), in: Circle())
            VStack(alignment: .leading, spacing: 3) {
                Text(sport.name)
                    .font(.title2.bold())
                Text("Tests y reglamento oficial")
                    .font(.subheadline)
                    .opacity(0.9)
            }
            Spacer(minLength: 8)
            Image(systemName: "chevron.right")
                .font(.headline)
                .opacity(0.8)
        }
        .foregroundStyle(Color.white)
        .padding(18)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(AppTheme.gradient, in: RoundedRectangle(cornerRadius: 24, style: .continuous))
        .shadow(color: AppTheme.primary.opacity(0.3), radius: 12, x: 0, y: 6)
    }
}

// MARK: - SportModeView

struct SportModeView: View {
    @EnvironmentObject var appState: AppState
    let sportId: String

    private var sportQuestions: [Question] {
        appState.allQuestions.filter { $0.sportId == sportId }
    }

    var body: some View {
        ScrollView {
            VStack(spacing: 14) {
                SectionHeader("Por temas")
                NavigationLink {
                    TopicsListView(sportId: sportId, showExplanations: true)
                } label: {
                    MenuCard(title: "Modo estudio",
                             subtitle: "Con explicación tras cada respuesta",
                             symbol: "book.fill",
                             color: AppTheme.secondary)
                }
                NavigationLink {
                    TopicsListView(sportId: sportId, showExplanations: false)
                } label: {
                    MenuCard(title: "Modo sin explicación",
                             subtitle: "Solo correcto o incorrecto",
                             symbol: "checklist",
                             color: AppTheme.accent)
                }

                SectionHeader("Aleatorio")
                HStack(spacing: 12) {
                    ForEach(Difficulty.allCases, id: \.self) { diff in
                        NavigationLink {
                            TestRunView(allQuestions: sportQuestions,
                                        showExplanations: false,
                                        mode: .random(diff))
                        } label: {
                            randomTile(diff)
                        }
                    }
                }

                SectionHeader("Competición")
                NavigationLink {
                    ExtremeGlobalView(sportId: sportId)
                } label: {
                    MenuCard(title: "Extremo Global",
                             subtitle: "Racha de aciertos hasta el primer fallo",
                             symbol: "flame.fill",
                             color: AppTheme.primary)
                }
            }
            .buttonStyle(.plain)
            .padding(.horizontal, 20)
            .padding(.bottom, 24)
        }
        .appBackground()
        .navigationTitle(appState.sports.first(where: { $0.id == sportId })?.name ?? "")
        .navigationBarTitleDisplayMode(.large)
    }

    private func randomTile(_ diff: Difficulty) -> some View {
        VStack(spacing: 8) {
            Image(systemName: diff.symbol)
                .font(.title2)
                .foregroundStyle(Color.white)
                .frame(width: 46, height: 46)
                .background(diff.color.gradient, in: Circle())
            Text(diff.displayName)
                .font(.subheadline.bold())
                .foregroundStyle(Color.primary)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 16)
        .cardStyle()
    }
}

// MARK: - TopicsListView

struct TopicsListView: View {
    @EnvironmentObject var appState: AppState
    let sportId: String
    let showExplanations: Bool

    private var topics: [Topic] {
        appState.topics.filter { $0.sportId == sportId }.sorted { $0.order < $1.order }
    }

    private var sportQuestions: [Question] {
        appState.allQuestions.filter { $0.sportId == sportId }
    }

    private let topicSymbols = ["arrow.up.forward.circle.fill",
                                "arrow.triangle.2.circlepath",
                                "hand.tap.fill",
                                "exclamationmark.triangle.fill"]

    var body: some View {
        ScrollView {
            VStack(spacing: 16) {
                ForEach(topics) { topic in
                    topicCard(topic)
                }
            }
            .padding(.horizontal, 20)
            .padding(.bottom, 24)
        }
        .appBackground()
        .navigationTitle(showExplanations ? "Temas · Estudio" : "Temas · Sin explicación")
        .navigationBarTitleDisplayMode(.inline)
    }

    private func topicCard(_ topic: Topic) -> some View {
        let symbol = topicSymbols[(topic.order - 1 + topicSymbols.count) % topicSymbols.count]
        let allDiffs = Difficulty.allCases

        return VStack(alignment: .leading, spacing: 4) {
            HStack(spacing: 10) {
                Image(systemName: symbol)
                    .foregroundStyle(AppTheme.primary)
                Text(topic.name)
                    .font(.headline)
            }
            .padding(.bottom, 4)

            ForEach(allDiffs, id: \.self) { diff in
                let testId = "\(topic.id)-\(diff.rawValue)-t1"
                if diff != allDiffs.first { Divider() }
                NavigationLink {
                    TestRunView(allQuestions: sportQuestions,
                                showExplanations: showExplanations,
                                mode: .fixed(topicId: topic.id, difficulty: diff, testSetId: testId))
                } label: {
                    testRow(diff: diff, testId: testId)
                }
                .buttonStyle(.plain)
            }
        }
        .padding(16)
        .frame(maxWidth: .infinity, alignment: .leading)
        .cardStyle()
    }

    private func testRow(diff: Difficulty, testId: String) -> some View {
        HStack(spacing: 10) {
            DifficultyChip(difficulty: diff)
            Text("Test 1")
                .foregroundStyle(Color.primary)
            Spacer()
            statusView(for: testId)
            Image(systemName: "chevron.right")
                .font(.footnote.weight(.bold))
                .foregroundStyle(.tertiary)
        }
        .padding(.vertical, 6)
        .contentShape(Rectangle())
    }

    @ViewBuilder
    private func statusView(for testId: String) -> some View {
        if let progress = appState.testsProgress[testId], let last = progress.attempts.last {
            let color = progress.lastStatusGreen ? AppTheme.success : AppTheme.danger
            HStack(spacing: 4) {
                Text("\(last.correctCount)/\(last.total)")
                    .font(.subheadline.bold())
                Image(systemName: progress.lastStatusGreen ? "checkmark.circle.fill" : "xmark.circle.fill")
            }
            .foregroundStyle(color)
        } else {
            Image(systemName: "circle")
                .foregroundStyle(.tertiary)
        }
    }
}

// MARK: - Componentes compartidos de preguntas

/// Lista de opciones de una pregunta (la comparten TestRunView y ExtremeGlobalView).
struct QuestionOptionsView: View {
    let question: Question
    @Binding var selection: Set<String>
    let answered: Bool

    private enum OptionState { case idle, selected, correct, wrong, dimmed }

    var body: some View {
        VStack(spacing: 10) {
            ForEach(question.options) { opt in
                let state = optionState(for: opt.id)
                Button {
                    select(opt.id)
                } label: {
                    HStack(alignment: .center, spacing: 12) {
                        Image(systemName: icon(for: state))
                            .font(.title3)
                            .foregroundStyle(tint(for: state))
                        Text(opt.text)
                            .foregroundStyle(Color.primary)
                            .multilineTextAlignment(.leading)
                        Spacer(minLength: 0)
                    }
                    .padding(14)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .background(fill(for: state),
                                in: RoundedRectangle(cornerRadius: 14, style: .continuous))
                    .overlay(
                        RoundedRectangle(cornerRadius: 14, style: .continuous)
                            .stroke(tint(for: state).opacity(state == .idle || state == .dimmed ? 0.0 : 0.9),
                                    lineWidth: 1.5)
                    )
                    .opacity(state == .dimmed ? 0.55 : 1)
                }
                .buttonStyle(.plain)
            }
        }
    }

    private func select(_ id: String) {
        guard !answered else { return }
        switch question.type {
        case .singleChoice, .trueFalse:
            selection = [id]
        case .multipleChoice:
            if selection.contains(id) { selection.remove(id) } else { selection.insert(id) }
        }
    }

    private func optionState(for id: String) -> OptionState {
        let isSelected = selection.contains(id)
        if answered {
            if question.correctOptionIDs.contains(id) { return .correct }
            if isSelected { return .wrong }
            return .dimmed
        }
        return isSelected ? .selected : .idle
    }

    private func icon(for state: OptionState) -> String {
        switch state {
        case .idle, .dimmed: return "circle"
        case .selected: return "checkmark.circle.fill"
        case .correct: return "checkmark.circle.fill"
        case .wrong: return "xmark.circle.fill"
        }
    }

    private func tint(for state: OptionState) -> Color {
        switch state {
        case .idle, .dimmed: return Color.secondary
        case .selected: return AppTheme.selection
        case .correct: return AppTheme.success
        case .wrong: return AppTheme.danger
        }
    }

    private func fill(for state: OptionState) -> Color {
        switch state {
        case .idle, .dimmed: return Color(.secondarySystemGroupedBackground)
        case .selected: return AppTheme.selection.opacity(0.12)
        case .correct: return AppTheme.success.opacity(0.15)
        case .wrong: return AppTheme.danger.opacity(0.15)
        }
    }
}

/// Correcto / incorrecto y, si procede, explicación y referencia al reglamento.
struct AnswerFeedbackView: View {
    let question: Question
    let isCorrect: Bool
    let showExplanation: Bool

    var body: some View {
        let color = isCorrect ? AppTheme.success : AppTheme.danger
        VStack(alignment: .leading, spacing: 6) {
            Label(isCorrect ? "¡Correcto!" : "Incorrecto",
                  systemImage: isCorrect ? "checkmark.circle.fill" : "xmark.circle.fill")
                .font(.headline)
                .foregroundStyle(color)
            if showExplanation {
                if let exp = question.explanation {
                    Text(exp).font(.subheadline)
                }
                if let ref = question.ruleReference {
                    Text("Referencia: \(ref)")
                        .font(.caption)
                        .foregroundStyle(Color.secondary)
                }
            }
        }
        .padding(14)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(color.opacity(0.12), in: RoundedRectangle(cornerRadius: 14, style: .continuous))
    }
}

// MARK: - TestRunView

struct TestRunView: View {
    enum Mode: Equatable {
        case fixed(topicId: String, difficulty: Difficulty, testSetId: String)
        case random(Difficulty)
    }

    let allQuestions: [Question]
    let showExplanations: Bool
    let mode: Mode

    @EnvironmentObject var appState: AppState
    @Environment(\.dismiss) private var dismiss

    @State private var prepared = false
    @State private var sessionQuestions: [Question] = []
    @State private var currentIndex = 0
    @State private var selectedOptionIDs: Set<String> = []
    @State private var answered = false
    @State private var lastCorrect = false
    @State private var correctCount = 0
    @State private var finished = false

    private var difficulty: Difficulty {
        switch mode {
        case let .fixed(_, difficulty, _): return difficulty
        case let .random(difficulty): return difficulty
        }
    }

    var body: some View {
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
                    questionView(sessionQuestions[currentIndex])
                }
            }
            .padding(20)
        }
        .appBackground()
        .navigationTitle("Test")
        .navigationBarTitleDisplayMode(.inline)
        .onAppear {
            if !prepared { startNewSession() }
        }
    }

    // MARK: Sesión

    private func startNewSession() {
        let filtered: [Question]
        switch mode {
        case let .fixed(topicId, difficulty, testSetId):
            filtered = allQuestions.filter {
                $0.topicId == topicId && $0.difficulty == difficulty && $0.testSetId == testSetId
            }
        case let .random(diff):
            filtered = allQuestions.filter { $0.difficulty == diff }
        }
        // Se baraja el orden de las preguntas y de las opciones en CADA inicio
        sessionQuestions = Array(filtered.shuffledForSession().prefix(10))
        currentIndex = 0
        correctCount = 0
        finished = false
        selectedOptionIDs = []
        answered = false
        lastCorrect = false
        prepared = true
    }

    // MARK: Pregunta

    @ViewBuilder
    private func questionView(_ q: Question) -> some View {
        HStack {
            Text("Pregunta \(currentIndex + 1) de \(sessionQuestions.count)")
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(Color.secondary)
            Spacer()
            DifficultyChip(difficulty: difficulty)
        }

        ProgressView(value: Double(currentIndex + (answered ? 1 : 0)),
                     total: Double(max(sessionQuestions.count, 1)))
            .tint(AppTheme.primary)

        Text(q.prompt)
            .font(.title3.weight(.semibold))
            .padding(.vertical, 4)

        QuestionOptionsView(question: q, selection: $selectedOptionIDs, answered: answered)

        if answered {
            AnswerFeedbackView(question: q, isCorrect: lastCorrect, showExplanation: showExplanations)
            Button(currentIndex + 1 >= sessionQuestions.count ? "Ver resultado" : "Siguiente") {
                next()
            }
            .buttonStyle(PrimaryButtonStyle())
        } else {
            Button("Confirmar") { confirm(q) }
                .buttonStyle(PrimaryButtonStyle())
                .disabled(selectedOptionIDs.isEmpty)
        }
    }

    private func confirm(_ q: Question) {
        lastCorrect = q.isCorrect(selectedOptionIDs)
        if lastCorrect { correctCount += 1 }
        answered = true
    }

    private func next() {
        if currentIndex + 1 >= sessionQuestions.count {
            finished = true
            persistAttempt()
        } else {
            currentIndex += 1
            selectedOptionIDs = []
            answered = false
        }
    }

    // MARK: Resultado

    @ViewBuilder
    private var resultView: some View {
        let total = sessionQuestions.count
        let passed = TestAttempt(correctCount: correctCount, total: total).passed()
        let color = passed ? AppTheme.success : AppTheme.danger
        VStack(spacing: 18) {
            ScoreRing(value: correctCount, total: total, color: color)
                .padding(.top, 12)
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
        guard case let .fixed(_, _, testSetId) = mode else { return }
        let attempt = TestAttempt(correctCount: correctCount, total: sessionQuestions.count)
        var progress = appState.testsProgress[testSetId] ?? TestProgress(id: testSetId)
        progress.attempts.append(attempt)
        progress.lastStatusGreen = attempt.passed()   // se recalcula en cada intento
        appState.testsProgress[testSetId] = progress
        QuestionBankLoader.shared.saveTestsProgress(appState.testsProgress)
    }
}

// MARK: - ExtremeGlobalView

struct ExtremeGlobalView: View {
    @EnvironmentObject var appState: AppState
    let sportId: String

    private enum Phase { case idle, playing, ended }

    @State private var phase: Phase = .idle
    @State private var askingName = false
    @State private var pool: [Question] = []
    @State private var index = 0
    @State private var streak = 0
    @State private var selection: Set<String> = []
    @State private var answered = false
    @State private var lastCorrect = false
    @State private var isNewRecord = false

    private var rankingBinding: Binding<Bool> {
        Binding(
            get: { appState.profile.competeInRanking },
            set: { newValue in
                appState.profile.competeInRanking = newValue
                let name = appState.profile.name.trimmingCharacters(in: .whitespacesAndNewlines)
                if newValue && name.isEmpty { askingName = true }
            }
        )
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                switch phase {
                case .idle: idleView
                case .playing: playingView
                case .ended: endedView
                }
            }
            .padding(20)
        }
        .appBackground()
        .navigationTitle("Extremo Global")
        .navigationBarTitleDisplayMode(.inline)
        .sheet(isPresented: $askingName, onDismiss: {
            // Si cierra el modal sin poner nombre, se desactiva el ranking
            let name = appState.profile.name.trimmingCharacters(in: .whitespacesAndNewlines)
            if name.isEmpty { appState.profile.competeInRanking = false }
        }) {
            NamePromptView().environmentObject(appState)
        }
    }

    // MARK: Vistas por fase

    private var settingsCard: some View {
        VStack(alignment: .leading, spacing: 12) {
            Toggle("Competir en ranking", isOn: rankingBinding)
                .tint(AppTheme.primary)
                .font(.headline)

            HStack {
                Label("Mejor racha", systemImage: "flame.fill")
                    .foregroundStyle(AppTheme.primary)
                Spacer()
                Text("\(appState.extremeProgress.bestStreak)")
                    .font(.title3.bold())
            }

            NavigationLink {
                RankingView(sportId: sportId)
            } label: {
                Label("Ver ranking", systemImage: "list.number")
                    .font(.subheadline.weight(.semibold))
            }
        }
        .padding(16)
        .cardStyle()
    }

    @ViewBuilder
    private var idleView: some View {
        VStack(spacing: 8) {
            Image(systemName: "flame.fill")
                .font(.system(size: 40))
                .foregroundStyle(Color.white)
                .frame(width: 84, height: 84)
                .background(AppTheme.gradient, in: Circle())
            Text("¿Hasta dónde llegas?")
                .font(.title2.bold())
            Text("Se usan todas las preguntas del deporte, sin repetir, hasta que falles la primera. Tu puntuación es la racha de aciertos.")
                .font(.subheadline)
                .foregroundStyle(Color.secondary)
                .multilineTextAlignment(.center)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 8)

        settingsCard

        Button("Empezar") { start() }
            .buttonStyle(PrimaryButtonStyle())
    }

    @ViewBuilder
    private var playingView: some View {
        let q = pool[index]
        HStack {
            Label("Racha \(streak)", systemImage: "flame.fill")
                .font(.title3.bold())
                .foregroundStyle(AppTheme.primary)
            Spacer()
            Text("Mejor: \(appState.extremeProgress.bestStreak)")
                .font(.subheadline)
                .foregroundStyle(Color.secondary)
        }

        Text(q.prompt)
            .font(.title3.weight(.semibold))
            .padding(.vertical, 4)

        QuestionOptionsView(question: q, selection: $selection, answered: answered)

        if answered {
            AnswerFeedbackView(question: q, isCorrect: lastCorrect, showExplanation: !lastCorrect)
            Button(lastCorrect && index + 1 < pool.count ? "Siguiente" : "Ver resultado") {
                advance()
            }
            .buttonStyle(PrimaryButtonStyle())
        } else {
            Button("Confirmar") { confirm(q) }
                .buttonStyle(PrimaryButtonStyle())
                .disabled(selection.isEmpty)
        }
    }

    @ViewBuilder
    private var endedView: some View {
        VStack(spacing: 12) {
            Image(systemName: isNewRecord ? "trophy.fill" : "flame.fill")
                .font(.system(size: 44))
                .foregroundStyle(Color.white)
                .frame(width: 90, height: 90)
                .background(AppTheme.gradient, in: Circle())
            Text("Tu racha: \(streak)")
                .font(.system(size: 40, weight: .heavy, design: .rounded))
            Text("Mejor racha: \(appState.extremeProgress.bestStreak)")
                .font(.title3)
                .foregroundStyle(Color.secondary)
            if isNewRecord {
                Text("¡Nuevo récord!")
                    .font(.headline)
                    .foregroundStyle(Color.white)
                    .padding(.horizontal, 14)
                    .padding(.vertical, 6)
                    .background(AppTheme.warning, in: Capsule())
            }
            if !pool.isEmpty && streak == pool.count {
                Text("¡Has respondido todas las preguntas sin fallar!")
                    .font(.subheadline)
            }
        }
        .frame(maxWidth: .infinity)
        .padding(.top, 12)

        VStack(spacing: 10) {
            Button("Jugar de nuevo") { phase = .idle }
                .buttonStyle(PrimaryButtonStyle())
            NavigationLink {
                RankingView(sportId: sportId)
            } label: {
                Label("Ver ranking", systemImage: "list.number")
            }
            .buttonStyle(SecondaryButtonStyle())
        }
        .padding(.top, 8)
    }

    // MARK: Lógica

    private func start() {
        // Pool barajado, sin repetición, con todas las preguntas del deporte
        pool = appState.allQuestions.filter { $0.sportId == sportId }.shuffledForSession()
        guard !pool.isEmpty else { return }
        index = 0
        streak = 0
        selection = []
        answered = false
        lastCorrect = false
        isNewRecord = false
        phase = .playing
    }

    private func confirm(_ q: Question) {
        lastCorrect = q.isCorrect(selection)
        if lastCorrect { streak += 1 }
        answered = true
    }

    private func advance() {
        if lastCorrect && index + 1 < pool.count {
            index += 1
            selection = []
            answered = false
        } else {
            finish()
        }
    }

    private func finish() {
        var progress = appState.extremeProgress
        isNewRecord = streak > progress.bestStreak
        if isNewRecord { progress.bestStreak = streak }
        progress.history.append(ExtremeAttempt(sportId: sportId, streak: streak))
        appState.extremeProgress = progress
        QuestionBankLoader.shared.saveExtremeProgress(progress)
        submitToRanking()
        phase = .ended
    }

    /// Envía la racha al servicio de ranking solo si el usuario ha activado el opt-in.
    private func submitToRanking() {
        let name = appState.profile.name.trimmingCharacters(in: .whitespacesAndNewlines)
        guard appState.profile.competeInRanking, !name.isEmpty, streak > 0 else { return }
        let service = appState.rankingService
        let sport = sportId
        let score = streak
        Task {
            try? await service.submitScore(sportId: sport, name: name, streak: score)
        }
    }
}

// MARK: - NamePromptView

struct NamePromptView: View {
    @EnvironmentObject var appState: AppState
    @Environment(\.dismiss) private var dismiss
    @State private var name = ""

    private var trimmed: String {
        name.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    var body: some View {
        NavigationStack {
            Form {
                Section("Para aparecer en el ranking necesitas un nombre") {
                    TextField("Nombre", text: $name)
                }
            }
            .navigationTitle("Tu nombre")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancelar") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Guardar") {
                        appState.profile.name = trimmed
                        dismiss()
                    }
                    .disabled(trimmed.isEmpty)
                }
            }
        }
        .presentationDetents([.medium])
        .tint(AppTheme.primary)
    }
}

// MARK: - ProfileView

struct ProfileView: View {
    @EnvironmentObject var appState: AppState
    @Environment(\.dismiss) private var dismiss

    private var rankingSportId: String {
        appState.sports.first?.id ?? "volleyball"
    }

    private var passedTests: Int {
        appState.testsProgress.values.filter { $0.lastStatusGreen }.count
    }

    var body: some View {
        Form {
            Section("Avatar") {
                AvatarEditor()
            }

            Section("Perfil") {
                TextField("Nombre", text: $appState.profile.name)
            }

            Section("Competición") {
                Toggle("Competir en ranking", isOn: $appState.profile.competeInRanking)
                NavigationLink {
                    RankingView(sportId: rankingSportId)
                } label: {
                    Label {
                        Text("Ver ranking")
                    } icon: {
                        Image(systemName: "trophy.fill")
                            .foregroundStyle(AppTheme.warning)
                    }
                }
            }

            Section("Estadísticas") {
                statRow("Mejor racha (Extremo)", value: "\(appState.extremeProgress.bestStreak)", symbol: "flame.fill")
                statRow("Partidas de Extremo", value: "\(appState.extremeProgress.history.count)", symbol: "gamecontroller.fill")
                statRow("Tests aprobados", value: "\(passedTests)", symbol: "checkmark.seal.fill")
            }
        }
        .scrollContentBackground(.hidden)
        .appBackground()
        .tint(AppTheme.primary)
        .navigationTitle("Perfil")
        .toolbar {
            ToolbarItem(placement: .cancellationAction) {
                Button("Cerrar") { dismiss() }
            }
        }
    }

    private func statRow(_ title: String, value: String, symbol: String) -> some View {
        HStack {
            Label {
                Text(title)
            } icon: {
                Image(systemName: symbol)
                    .foregroundStyle(AppTheme.primary)
            }
            Spacer()
            Text(value)
                .font(.headline)
        }
    }
}
