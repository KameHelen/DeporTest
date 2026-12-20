
import SwiftUI

struct RankingView: View {
    @EnvironmentObject var appState: AppState

    @State private var sportId: String
    @State private var others: [RankingEntry] = []
    @State private var isLoading = true
    @State private var loadFailed = false

    init(sportId: String) {
        _sportId = State(initialValue: sportId)
    }

    // MARK: Datos

    private var trimmedName: String {
        appState.profile.name.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    /// Mejor racha del usuario en este deporte (calculada desde su historial)
    private var myBest: Int {
        appState.extremeProgress.history
            .filter { $0.sportId == sportId }
            .map(\.streak)
            .max() ?? 0
    }

    private var isCompeting: Bool {
        appState.profile.competeInRanking && !trimmedName.isEmpty
    }

    private var me: RankingEntry? {
        guard isCompeting else { return nil }
        return RankingEntry(id: "me",
                            name: trimmedName,
                            bestStreak: myBest,
                            isCurrentUser: true,
                            avatarSymbol: appState.profile.avatarSymbol,
                            avatarColorIndex: appState.profile.avatarColorIndex)
    }

    private var ranked: [RankedEntry] {
        RankingBuilder.build(others: others, me: me)
    }

    private var myRow: RankedEntry? {
        ranked.first { $0.entry.isCurrentUser }
    }

    /// Mensaje con la distancia al jugador inmediatamente superior
    private func relativeMessage(for row: RankedEntry) -> String {
        if row.position == 1 { return "¡Vas en cabeza!" }
        if let above = ranked.last(where: { $0.entry.bestStreak > row.entry.bestStreak }) {
            let needed = above.entry.bestStreak - row.entry.bestStreak + 1
            return "Te faltan \(needed) de racha para superar a \(above.entry.name)."
        }
        return ""
    }

    // MARK: Vista

    var body: some View {
        ScrollViewReader { proxy in
            ScrollView {
                VStack(spacing: 16) {
                    if appState.sports.count > 1 {
                        Picker("Deporte", selection: $sportId) {
                            ForEach(appState.sports) { sport in
                                Text(sport.name).tag(sport.id)
                            }
                        }
                        .pickerStyle(.segmented)
                    }

                    summaryCard

                    if appState.rankingService.isDemo {
                        demoBanner
                    }

                    if isLoading {
                        ProgressView().padding(.top, 40)
                    } else if loadFailed {
                        failureView
                    } else {
                        listCard
                    }
                }
                .padding(20)
            }
            .onChange(of: isLoading) { _, loading in
                if !loading && myRow != nil {
                    withAnimation { proxy.scrollTo("me", anchor: .center) }
                }
            }
        }
        .appBackground()
        .navigationTitle("Ranking")
        .navigationBarTitleDisplayMode(.inline)
        .task(id: sportId) { await load() }
    }

    // MARK: Resumen

    @ViewBuilder
    private var summaryCard: some View {
        if let row = myRow {
            HStack(alignment: .center, spacing: 16) {
                VStack(alignment: .leading, spacing: 0) {
                    Text("Tu posición")
                        .font(.caption.weight(.semibold))
                        .opacity(0.85)
                    Text("#\(row.position)")
                        .font(.system(size: 52, weight: .heavy, design: .rounded))
                    Text("de \(ranked.count) jugadores")
                        .font(.caption)
                        .opacity(0.85)
                }
                Spacer(minLength: 8)
                VStack(alignment: .trailing, spacing: 6) {
                    Label("\(row.entry.bestStreak)", systemImage: "flame.fill")
                        .font(.title2.bold())
                    Text("mejor racha")
                        .font(.caption)
                        .opacity(0.85)
                    Text(relativeMessage(for: row))
                        .font(.footnote.weight(.medium))
                        .multilineTextAlignment(.trailing)
                        .fixedSize(horizontal: false, vertical: true)
                }
            }
            .foregroundStyle(Color.white)
            .padding(18)
            .frame(maxWidth: .infinity)
            .background(AppTheme.gradient, in: RoundedRectangle(cornerRadius: 22, style: .continuous))
            .shadow(color: AppTheme.primary.opacity(0.3), radius: 12, x: 0, y: 6)
        } else {
            HStack(alignment: .top, spacing: 12) {
                Image(systemName: "person.crop.circle.badge.questionmark")
                    .font(.title)
                    .foregroundStyle(AppTheme.primary)
                VStack(alignment: .leading, spacing: 4) {
                    Text("Todavía no apareces en el ranking")
                        .font(.headline)
                    Text(appState.profile.competeInRanking
                         ? "Añade tu nombre en el perfil para que otros jugadores puedan verte."
                         : "Activa «Competir en ranking» en tu perfil y juega Extremo Global para ver tu posición.")
                        .font(.subheadline)
                        .foregroundStyle(Color.secondary)
                }
                Spacer(minLength: 0)
            }
            .padding(16)
            .frame(maxWidth: .infinity, alignment: .leading)
            .cardStyle()
        }
    }

    private var demoBanner: some View {
        Label("Ranking de demostración. Los jugadores reales aparecerán cuando se conecte el servidor.",
              systemImage: "info.circle.fill")
            .font(.footnote)
            .foregroundStyle(Color.secondary)
            .padding(12)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(AppTheme.secondary.opacity(0.10),
                        in: RoundedRectangle(cornerRadius: 12, style: .continuous))
    }

    private var failureView: some View {
        VStack(spacing: 12) {
            Image(systemName: "wifi.exclamationmark")
                .font(.largeTitle)
                .foregroundStyle(Color.secondary)
            Text("No se pudo cargar el ranking")
                .font(.headline)
            Button("Reintentar") {
                Task { await load() }
            }
            .buttonStyle(SecondaryButtonStyle())
            .frame(maxWidth: 220)
        }
        .padding(.top, 30)
    }

    // MARK: Lista

    private var listCard: some View {
        VStack(spacing: 0) {
            ForEach(ranked) { row in
                RankingRow(row: row)
                    .id(row.id)
                if row.id != ranked.last?.id {
                    Divider().padding(.leading, 100)
                }
            }
        }
        .padding(.vertical, 6)
        .cardStyle()
    }

    // MARK: Carga

    private func load() async {
        isLoading = true
        loadFailed = false
        do {
            // Mantiene al día en el servidor tu nick y tu avatar si compites
            if isCompeting && myBest > 0 {
                do {
                    try await appState.rankingService.submitScore(
                        sportId: sportId,
                        name: trimmedName,
                        streak: myBest,
                        avatarSymbol: appState.profile.avatarSymbol,
                        avatarColorIndex: appState.profile.avatarColorIndex)
                } catch {
                    print("⚠️ Ranking · error al enviar la racha: \(error)")
                }
            }
            others = try await appState.rankingService.fetchRanking(sportId: sportId)
        } catch {
            print("⚠️ Ranking · error al cargar: \(error)")
            others = []
            loadFailed = true
        }
        isLoading = false
    }
}

// MARK: - Fila

private struct RankingRow: View {
    let row: RankedEntry

    private var isMe: Bool { row.entry.isCurrentUser }

    var body: some View {
        HStack(spacing: 12) {
            positionBadge
            AvatarView(symbol: row.entry.avatarSymbol,
                       colorIndex: row.entry.avatarColorIndex,
                       size: 30)
            Text(row.entry.name)
                .fontWeight(isMe ? .bold : .regular)
            if isMe {
                Text("Tú")
                    .font(.caption.bold())
                    .foregroundStyle(Color.white)
                    .padding(.horizontal, 8)
                    .padding(.vertical, 2)
                    .background(AppTheme.primary, in: Capsule())
            }
            Spacer()
            Label("\(row.entry.bestStreak)", systemImage: "flame.fill")
                .font(.subheadline.bold())
                .foregroundStyle(AppTheme.primary)
        }
        .padding(.vertical, 10)
        .padding(.horizontal, 12)
        .background(isMe ? AppTheme.primary.opacity(0.12) : Color.clear,
                    in: RoundedRectangle(cornerRadius: 12, style: .continuous))
        .padding(.horizontal, 6)
    }

    @ViewBuilder
    private var positionBadge: some View {
        if let medal = medalColor {
            Text("\(row.position)")
                .font(.subheadline.bold())
                .foregroundStyle(Color.white)
                .frame(width: 32, height: 32)
                .background(medal, in: Circle())
        } else {
            Text("\(row.position)")
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(Color.secondary)
                .frame(width: 32, height: 32)
        }
    }

    private var medalColor: Color? {
        switch row.position {
        case 1: return AppTheme.gold
        case 2: return AppTheme.silver
        case 3: return AppTheme.bronze
        default: return nil
        }
    }
}
