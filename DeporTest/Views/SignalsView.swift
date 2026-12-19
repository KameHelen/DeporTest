
import SwiftUI
import UIKit

struct SignalsView: View {
    @EnvironmentObject var appState: AppState
    let sportId: String

    private var signals: [RefereeSignal] {
        appState.signals.filter { $0.sportId == sportId }
    }

    private var sportQuestions: [Question] {
        appState.allQuestions.filter { $0.sportId == sportId }
    }

    private var hasSignalQuestions: Bool {
        sportQuestions.contains { $0.category == .signal }
    }

    /// Grupos en el orden en que aparecen en los datos
    private var groups: [String] {
        var result: [String] = []
        for signal in signals where !result.contains(signal.group) {
            result.append(signal.group)
        }
        return result
    }

    var body: some View {
        ScrollView {
            VStack(spacing: 14) {
                practiceCard

                if signals.isEmpty {
                    emptyState
                } else {
                    ForEach(groups, id: \.self) { group in
                        SectionHeader(group)
                        ForEach(signals.filter { $0.group == group }) { signal in
                            SignalCard(signal: signal)
                        }
                    }
                }
            }
            .padding(.horizontal, 20)
            .padding(.bottom, 24)
        }
        .appBackground()
        .navigationTitle("Señales de arbitraje")
        .navigationBarTitleDisplayMode(.inline)
    }

    @ViewBuilder
    private var practiceCard: some View {
        if hasSignalQuestions {
            NavigationLink {
                TestRunView(allQuestions: sportQuestions,
                            quizMode: .study,
                            source: .category(.signal))
            } label: {
                MenuCard(title: "Test de señales",
                         subtitle: "Practica con preguntas sobre las señales",
                         symbol: "checkmark.seal.fill",
                         color: AppTheme.secondary)
            }
            .buttonStyle(.plain)
        } else {
            HStack(spacing: 12) {
                Image(systemName: "info.circle.fill")
                    .foregroundStyle(AppTheme.secondary)
                Text("Aún no hay preguntas sobre señales. Cuando se añadan (con category \"signal\"), aquí aparecerá el test de señales.")
                    .font(.footnote)
                    .foregroundStyle(Color.secondary)
            }
            .padding(14)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(AppTheme.secondary.opacity(0.10),
                        in: RoundedRectangle(cornerRadius: 12, style: .continuous))
        }
    }

    private var emptyState: some View {
        VStack(spacing: 10) {
            Image(systemName: "hand.raised.slash")
                .font(.largeTitle)
                .foregroundStyle(Color.secondary)
            Text("Todavía no hay señales cargadas")
                .font(.headline)
            Text("Añade volleyball_signals.json al proyecto (Target Membership activado).")
                .font(.subheadline)
                .foregroundStyle(Color.secondary)
                .multilineTextAlignment(.center)
        }
        .padding(.top, 40)
    }
}

struct SignalCard: View {
    let signal: RefereeSignal

    var body: some View {
        HStack(alignment: .top, spacing: 14) {
            signalImage

            VStack(alignment: .leading, spacing: 6) {
                HStack(alignment: .firstTextBaseline, spacing: 8) {
                    Text(signal.code)
                        .font(.caption.bold())
                        .foregroundStyle(Color.white)
                        .padding(.horizontal, 8)
                        .padding(.vertical, 2)
                        .background(AppTheme.accent, in: Capsule())
                    Text(signal.name)
                        .font(.subheadline.bold())
                        .fixedSize(horizontal: false, vertical: true)
                }
                Text(signal.description)
                    .font(.subheadline)
                    .foregroundStyle(Color.secondary)
                    .fixedSize(horizontal: false, vertical: true)
                if let rules = signal.rules, !rules.isEmpty {
                    Text("Reglas: \(rules)")
                        .font(.caption)
                        .foregroundStyle(.tertiary)
                }
            }
            Spacer(minLength: 0)
        }
        .padding(14)
        .frame(maxWidth: .infinity, alignment: .leading)
        .cardStyle()
    }

    @ViewBuilder
    private var signalImage: some View {
        if let name = signal.imageName, UIImage(named: name) != nil {
            Image(name)
                .resizable()
                .scaledToFit()
                .frame(width: 84, height: 84)
                .background(Color(.systemGroupedBackground))
                .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
        } else {
            Image(systemName: "hand.raised.fill")
                .font(.title)
                .foregroundStyle(Color.white)
                .frame(width: 84, height: 84)
                .background(AppTheme.gradient, in: RoundedRectangle(cornerRadius: 12, style: .continuous))
        }
    }
}
