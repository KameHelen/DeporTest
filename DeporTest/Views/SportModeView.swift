
import SwiftUI

struct SportModeView: View {
    @EnvironmentObject var appState: AppState
    let sportId: String

    @State private var randomMode: QuizMode = .exam

    private var sportQuestions: [Question] {
        appState.allQuestions.filter { $0.sportId == sportId }
    }

    private var updatesCount: Int {
        appState.ruleUpdates.filter { $0.sportId == sportId }.count
    }

    private var signalsCount: Int {
        appState.signals.filter { $0.sportId == sportId }.count
    }

    var body: some View {
        ScrollView {
            VStack(spacing: 14) {
                SectionHeader("Por temas")
                NavigationLink {
                    TopicsListView(sportId: sportId, quizMode: .study)
                } label: {
                    MenuCard(title: "Modo estudio",
                             subtitle: "Explicación tras cada respuesta y vuelta atrás libre",
                             symbol: QuizMode.study.symbol,
                             color: AppTheme.secondary)
                }
                NavigationLink {
                    TopicsListView(sportId: sportId, quizMode: .exam)
                } label: {
                    MenuCard(title: "Modo examen",
                             subtitle: "Sin explicaciones; corrige al finalizar",
                             symbol: QuizMode.exam.symbol,
                             color: AppTheme.accent)
                }

                SectionHeader("Aleatorio")
                Picker("Modo", selection: $randomMode) {
                    Text("Estudio").tag(QuizMode.study)
                    Text("Examen").tag(QuizMode.exam)
                }
                .pickerStyle(.segmented)

                HStack(spacing: 12) {
                    ForEach(Difficulty.allCases, id: \.self) { diff in
                        NavigationLink {
                            TestRunView(allQuestions: sportQuestions,
                                        quizMode: randomMode,
                                        source: .random(diff))
                        } label: {
                            randomTile(diff)
                        }
                    }
                }

                SectionHeader("Aprende")
                NavigationLink {
                    SignalsView(sportId: sportId)
                } label: {
                    MenuCard(title: "Señales de arbitraje",
                             subtitle: signalsCount > 0 ? "\(signalsCount) señales oficiales" : "Señales oficiales y test de señales",
                             symbol: "hand.raised.fill",
                             color: AppTheme.primary)
                }
                NavigationLink {
                    RuleUpdatesView(sportId: sportId)
                } label: {
                    MenuCard(title: "Normativa actualizada",
                             subtitle: updatesCount > 0 ? "\(updatesCount) cambios respecto a la versión anterior" : "Cambios del reglamento",
                             symbol: "newspaper.fill",
                             color: AppTheme.warning)
                }

                SectionHeader("Competición")
                NavigationLink {
                    ExtremeGlobalView(sportId: sportId)
                } label: {
                    MenuCard(title: "Extremo Global",
                             subtitle: "Racha de aciertos hasta el primer fallo",
                             symbol: "flame.fill",
                             color: AppTheme.accent)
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
