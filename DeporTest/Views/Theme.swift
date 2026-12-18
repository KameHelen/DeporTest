
import SwiftUI

// MARK: - Paleta

struct Palette {
    let primary: Color
    let accent: Color
    let secondary: Color
    /// Color de "opción seleccionada" antes de confirmar (distinto del verde de "correcto")
    let selection: Color
    let gradientColors: [Color]

    /// Verde, rojo y blanco (inspirada en un balón de vóley tricolor)
    static let voley = Palette(
        primary: Color(red: 0.09, green: 0.60, blue: 0.33),
        accent: Color(red: 0.84, green: 0.16, blue: 0.20),
        secondary: Color(red: 0.06, green: 0.38, blue: 0.25),
        selection: Color(red: 0.15, green: 0.35, blue: 0.75),
        gradientColors: [Color(red: 0.16, green: 0.72, blue: 0.40),
                         Color(red: 0.04, green: 0.45, blue: 0.28)]
    )

    /// La paleta anterior (naranja, rosa y azul)
    static let classic = Palette(
        primary: Color(red: 0.97, green: 0.42, blue: 0.10),
        accent: Color(red: 0.93, green: 0.22, blue: 0.36),
        secondary: Color(red: 0.16, green: 0.32, blue: 0.78),
        selection: Color(red: 0.97, green: 0.42, blue: 0.10),
        gradientColors: [Color(red: 0.97, green: 0.42, blue: 0.10),
                         Color(red: 0.93, green: 0.22, blue: 0.36)]
    )
}

enum AppTheme {
    /// Para volver al diseño anterior, cambia `.voley` por `.classic`.
    static let palette: Palette = .voley

    static var primary: Color { palette.primary }
    static var accent: Color { palette.accent }
    static var secondary: Color { palette.secondary }
    static var selection: Color { palette.selection }

    static let success  = Color(red: 0.13, green: 0.65, blue: 0.36)   // verde
    static let warning   = Color(red: 0.95, green: 0.60, blue: 0.05)   // ámbar
    static let danger    = Color(red: 0.87, green: 0.22, blue: 0.24)   // rojo

    static let gold      = Color(red: 0.96, green: 0.76, blue: 0.10)
    static let silver    = Color(red: 0.66, green: 0.69, blue: 0.74)
    static let bronze    = Color(red: 0.80, green: 0.50, blue: 0.22)

    static var gradient: LinearGradient {
        LinearGradient(colors: palette.gradientColors, startPoint: .topLeading, endPoint: .bottomTrailing)
    }

    static var blueGradient: LinearGradient {
        LinearGradient(colors: [secondary, Color(red: 0.40, green: 0.30, blue: 0.85)],
                       startPoint: .topLeading, endPoint: .bottomTrailing)
    }
}

extension Difficulty {
    var color: Color {
        switch self {
        case .easy: return AppTheme.success
        case .medium: return AppTheme.warning
        case .hard: return AppTheme.danger
        }
    }

    var symbol: String {
        switch self {
        case .easy: return "leaf.fill"
        case .medium: return "flame.fill"
        case .hard: return "bolt.fill"
        }
    }
}

// MARK: - Fondo

struct ThemedBackground: View {
    var body: some View {
        ZStack(alignment: .top) {
            Color(.systemGroupedBackground)
            LinearGradient(colors: [AppTheme.primary.opacity(0.22), AppTheme.accent.opacity(0.0)],
                           startPoint: .top, endPoint: .bottom)
                .frame(height: 340)
        }
        .ignoresSafeArea()
    }
}

// MARK: - Modificadores

struct CardStyle: ViewModifier {
    func body(content: Content) -> some View {
        content
            .background(Color(.secondarySystemGroupedBackground),
                        in: RoundedRectangle(cornerRadius: 18, style: .continuous))
            .shadow(color: Color.black.opacity(0.06), radius: 8, x: 0, y: 3)
    }
}

extension View {
    func cardStyle() -> some View { modifier(CardStyle()) }
    func appBackground() -> some View { background { ThemedBackground() } }
}

// MARK: - Botones

struct PrimaryButtonStyle: ButtonStyle {
    @Environment(\.isEnabled) private var isEnabled

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.headline)
            .foregroundStyle(Color.white)
            .frame(maxWidth: .infinity)
            .padding(.vertical, 14)
            .background(AppTheme.gradient, in: RoundedRectangle(cornerRadius: 14, style: .continuous))
            .opacity(isEnabled ? 1 : 0.4)
            .scaleEffect(configuration.isPressed ? 0.97 : 1)
            .animation(.easeOut(duration: 0.12), value: configuration.isPressed)
    }
}

struct SecondaryButtonStyle: ButtonStyle {
    @Environment(\.isEnabled) private var isEnabled

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.headline)
            .foregroundStyle(AppTheme.primary)
            .frame(maxWidth: .infinity)
            .padding(.vertical, 14)
            .background(AppTheme.primary.opacity(0.12),
                        in: RoundedRectangle(cornerRadius: 14, style: .continuous))
            .opacity(isEnabled ? 1 : 0.4)
            .scaleEffect(configuration.isPressed ? 0.97 : 1)
            .animation(.easeOut(duration: 0.12), value: configuration.isPressed)
    }
}

// MARK: - Componentes reutilizables

struct SectionHeader: View {
    let title: String
    init(_ title: String) { self.title = title }

    var body: some View {
        Text(title)
            .font(.title3.bold())
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(.top, 6)
    }
}

/// Fila-tarjeta de menú: icono de color + título + subtítulo + flecha.
struct MenuCard: View {
    let title: String
    var subtitle: String? = nil
    let symbol: String
    let color: Color

    var body: some View {
        HStack(spacing: 14) {
            Image(systemName: symbol)
                .font(.title3.weight(.semibold))
                .foregroundStyle(Color.white)
                .frame(width: 46, height: 46)
                .background(color.gradient, in: RoundedRectangle(cornerRadius: 13, style: .continuous))

            VStack(alignment: .leading, spacing: 2) {
                Text(title)
                    .font(.headline)
                    .foregroundStyle(Color.primary)
                if let subtitle {
                    Text(subtitle)
                        .font(.subheadline)
                        .foregroundStyle(Color.secondary)
                        .multilineTextAlignment(.leading)
                }
            }
            Spacer(minLength: 8)
            Image(systemName: "chevron.right")
                .font(.footnote.weight(.bold))
                .foregroundStyle(.tertiary)
        }
        .padding(14)
        .frame(maxWidth: .infinity, alignment: .leading)
        .cardStyle()
    }
}

struct DifficultyChip: View {
    let difficulty: Difficulty

    var body: some View {
        Text(difficulty.displayName)
            .font(.caption.bold())
            .foregroundStyle(Color.white)
            .padding(.horizontal, 10)
            .padding(.vertical, 4)
            .background(difficulty.color, in: Capsule())
    }
}

/// Anillo de resultado (aciertos / total)
struct ScoreRing: View {
    let value: Int
    let total: Int
    let color: Color

    private var fraction: CGFloat {
        total > 0 ? CGFloat(value) / CGFloat(total) : 0
    }

    var body: some View {
        ZStack {
            Circle()
                .stroke(color.opacity(0.18), lineWidth: 14)
            Circle()
                .trim(from: 0, to: fraction)
                .stroke(color, style: StrokeStyle(lineWidth: 14, lineCap: .round))
                .rotationEffect(.degrees(-90))
            VStack(spacing: 0) {
                Text("\(value)/\(total)")
                    .font(.system(size: 40, weight: .bold, design: .rounded))
                Text("aciertos")
                    .font(.caption)
                    .foregroundStyle(Color.secondary)
            }
        }
        .frame(width: 170, height: 170)
    }
}
