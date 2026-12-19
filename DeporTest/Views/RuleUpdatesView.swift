
import SwiftUI

struct RuleUpdatesView: View {
    @EnvironmentObject var appState: AppState
    let sportId: String

    private var updates: [RuleUpdate] {
        appState.ruleUpdates.filter { $0.sportId == sportId }
    }

    var body: some View {
        ScrollView {
            VStack(spacing: 14) {
                if updates.isEmpty {
                    emptyState
                } else {
                    ForEach(updates) { update in
                        UpdateCard(update: update)
                    }
                }
            }
            .padding(.horizontal, 20)
            .padding(.bottom, 24)
        }
        .appBackground()
        .navigationTitle("Normativa actualizada")
        .navigationBarTitleDisplayMode(.inline)
    }

    private var emptyState: some View {
        VStack(spacing: 10) {
            Image(systemName: "newspaper")
                .font(.largeTitle)
                .foregroundStyle(Color.secondary)
            Text("Todavía no hay cambios registrados")
                .font(.headline)
            Text("Aquí aparecerán las reglas que han cambiado respecto a la versión anterior del reglamento.")
                .font(.subheadline)
                .foregroundStyle(Color.secondary)
                .multilineTextAlignment(.center)
        }
        .padding(.top, 40)
        .padding(.horizontal, 12)
    }
}

private struct UpdateCard: View {
    let update: RuleUpdate

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(alignment: .firstTextBaseline) {
                Text(update.title)
                    .font(.headline)
                    .fixedSize(horizontal: false, vertical: true)
                Spacer(minLength: 8)
                if let date = update.effectiveDate, !date.isEmpty {
                    Text(date)
                        .font(.caption.bold())
                        .foregroundStyle(AppTheme.warning)
                }
            }

            Text(update.summary)
                .font(.subheadline)
                .fixedSize(horizontal: false, vertical: true)

            if let previous = update.previousRule, !previous.isEmpty {
                VStack(alignment: .leading, spacing: 4) {
                    Text("Antes")
                        .font(.caption.bold())
                        .foregroundStyle(Color.secondary)
                    Text(previous)
                        .font(.subheadline)
                        .foregroundStyle(Color.secondary)
                        .fixedSize(horizontal: false, vertical: true)
                }
                .padding(10)
                .frame(maxWidth: .infinity, alignment: .leading)
                .background(Color(.systemGroupedBackground),
                            in: RoundedRectangle(cornerRadius: 10, style: .continuous))
            }

            if let reference = update.ruleReference, !reference.isEmpty {
                Label(reference, systemImage: "book.closed.fill")
                    .font(.caption)
                    .foregroundStyle(Color.secondary)
            }
        }
        .padding(16)
        .frame(maxWidth: .infinity, alignment: .leading)
        .cardStyle()
    }
}
