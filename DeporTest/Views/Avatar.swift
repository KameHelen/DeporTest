
import SwiftUI

// MARK: - Catálogo

struct AvatarBall: Identifiable, Hashable {
    let symbol: String
    let name: String
    var id: String { symbol }
}

struct AvatarColor: Identifiable {
    let name: String
    let color: Color
    var id: String { name }
}

enum AvatarCatalog {
    /// Pelotas disponibles (SF Symbols). Para añadir un deporte, añade una línea.
    static let balls: [AvatarBall] = [
        AvatarBall(symbol: "volleyball.fill", name: "Voleibol"),
        AvatarBall(symbol: "basketball.fill", name: "Baloncesto"),
        AvatarBall(symbol: "soccerball", name: "Fútbol"),
        AvatarBall(symbol: "tennisball.fill", name: "Tenis"),
        AvatarBall(symbol: "baseball.fill", name: "Béisbol"),
        AvatarBall(symbol: "football.fill", name: "Fútbol americano"),
        AvatarBall(symbol: "rugbyball.fill", name: "Rugby"),
        AvatarBall(symbol: "cricket.ball.fill", name: "Críquet")
    ]

    /// Filtros de color. El primero es el verde de la marca (el de por defecto).
    static let colors: [AvatarColor] = [
        AvatarColor(name: "Verde", color: Color(red: 0.09, green: 0.60, blue: 0.33)),
        AvatarColor(name: "Rojo", color: Color(red: 0.84, green: 0.16, blue: 0.20)),
        AvatarColor(name: "Azul", color: Color(red: 0.15, green: 0.40, blue: 0.85)),
        AvatarColor(name: "Naranja", color: Color(red: 0.97, green: 0.50, blue: 0.10)),
        AvatarColor(name: "Morado", color: Color(red: 0.50, green: 0.30, blue: 0.80)),
        AvatarColor(name: "Amarillo", color: Color(red: 0.93, green: 0.68, blue: 0.05)),
        AvatarColor(name: "Rosa", color: Color(red: 0.93, green: 0.30, blue: 0.60)),
        AvatarColor(name: "Grafito", color: Color(red: 0.25, green: 0.28, blue: 0.33))
    ]

    static func color(at index: Int) -> Color {
        colors.indices.contains(index) ? colors[index].color : colors[0].color
    }
}

// MARK: - Avatar

struct AvatarView: View {
    let symbol: String
    let colorIndex: Int
    var size: CGFloat = 44

    var body: some View {
        Image(systemName: symbol)
            .font(.system(size: size * 0.5))
            .foregroundStyle(Color.white)
            .frame(width: size, height: size)
            .background(AvatarCatalog.color(at: colorIndex).gradient, in: Circle())
    }
}

// MARK: - Selector (se usa dentro de una sección del Perfil)

struct AvatarEditor: View {
    @EnvironmentObject var appState: AppState

    var body: some View {
        VStack(spacing: 16) {
            AvatarView(symbol: appState.profile.avatarSymbol,
                       colorIndex: appState.profile.avatarColorIndex,
                       size: 96)
                .shadow(color: AvatarCatalog.color(at: appState.profile.avatarColorIndex).opacity(0.35),
                        radius: 12, x: 0, y: 6)
                .padding(.top, 4)

            VStack(alignment: .leading, spacing: 8) {
                Text("Pelota")
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(Color.secondary)
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 14) {
                        ForEach(AvatarCatalog.balls) { ball in
                            ballButton(ball)
                        }
                    }
                    .padding(.vertical, 6)
                    .padding(.horizontal, 4)
                }
            }

            VStack(alignment: .leading, spacing: 8) {
                Text("Color")
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(Color.secondary)
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 14) {
                        ForEach(Array(AvatarCatalog.colors.enumerated()), id: \.offset) { index, item in
                            colorButton(index: index, item: item)
                        }
                    }
                    .padding(.vertical, 6)
                    .padding(.horizontal, 4)
                }
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    private func ballButton(_ ball: AvatarBall) -> some View {
        let selected = appState.profile.avatarSymbol == ball.symbol
        return Button {
            appState.profile.avatarSymbol = ball.symbol
        } label: {
            AvatarView(symbol: ball.symbol,
                       colorIndex: appState.profile.avatarColorIndex,
                       size: 52)
                .overlay {
                    if selected {
                        Circle()
                            .stroke(Color.primary, lineWidth: 3)
                            .padding(-5)
                    }
                }
        }
        .buttonStyle(.plain)
        .accessibilityLabel(ball.name)
    }

    private func colorButton(index: Int, item: AvatarColor) -> some View {
        let selected = appState.profile.avatarColorIndex == index
        return Button {
            appState.profile.avatarColorIndex = index
        } label: {
            Circle()
                .fill(item.color.gradient)
                .frame(width: 36, height: 36)
                .overlay {
                    if selected {
                        Circle()
                            .stroke(Color.primary, lineWidth: 3)
                            .padding(-5)
                    }
                }
        }
        .buttonStyle(.plain)
        .accessibilityLabel(item.name)
    }
}
