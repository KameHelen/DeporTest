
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

        QuestionHeader(question: q)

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
        pool = appState.allQuestions.filter { $0.sportId == sportId }.shuffledForSession(uniqueGroups: true)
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
        let symbol = appState.profile.avatarSymbol
        let colorIndex = appState.profile.avatarColorIndex
        Task {
            try? await service.submitScore(sportId: sport, name: name, streak: score,
                                           avatarSymbol: symbol, avatarColorIndex: colorIndex)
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
        // Un test cuenta una vez aunque lo hayas aprobado en estudio y en examen
        let ids = appState.testsProgress.values
            .filter { $0.lastStatusGreen }
            .map { $0.id.replacingOccurrences(of: "exam|", with: "") }
        return Set(ids).count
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
