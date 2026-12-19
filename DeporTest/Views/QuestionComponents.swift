
import SwiftUI
import UIKit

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

// MARK: - Modo de test

/// Estudio: se confirma cada respuesta y se ve la explicación.
/// Examen: sin explicaciones ni correcciones hasta finalizar.
enum QuizMode: String, Hashable {
    case study
    case exam

    var showsExplanations: Bool { self == .study }

    var title: String {
        switch self {
        case .study: return "Modo estudio"
        case .exam: return "Modo examen"
        }
    }

    var shortName: String {
        switch self {
        case .study: return "Estudio"
        case .exam: return "Examen"
        }
    }

    var symbol: String {
        switch self {
        case .study: return "book.fill"
        case .exam: return "pencil.and.list.clipboard"
        }
    }
}

struct ModeBadge: View {
    let mode: QuizMode

    var body: some View {
        Label(mode.shortName, systemImage: mode.symbol)
            .font(.caption.bold())
            .foregroundStyle(AppTheme.secondary)
            .padding(.horizontal, 8)
            .padding(.vertical, 4)
            .background(AppTheme.secondary.opacity(0.12), in: Capsule())
    }
}

// MARK: - Enunciado con imagen / tipo de pregunta

struct QuestionImageView: View {
    let imageName: String?

    var body: some View {
        // Solo se muestra si la imagen existe en Assets
        if let imageName, !imageName.isEmpty, UIImage(named: imageName) != nil {
            Image(imageName)
                .resizable()
                .scaledToFit()
                .frame(maxHeight: 240)
                .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
                .frame(maxWidth: .infinity)
        }
    }
}

struct QuestionHeader: View {
    let question: Question

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            if question.category == .practicalCase {
                Label("Caso práctico", systemImage: "list.clipboard")
                    .font(.caption.bold())
                    .foregroundStyle(Color.white)
                    .padding(.horizontal, 10)
                    .padding(.vertical, 4)
                    .background(AppTheme.accent, in: Capsule())
            } else if question.category == .signal {
                Label("Señal de arbitraje", systemImage: "hand.raised.fill")
                    .font(.caption.bold())
                    .foregroundStyle(Color.white)
                    .padding(.horizontal, 10)
                    .padding(.vertical, 4)
                    .background(AppTheme.secondary, in: Capsule())
            }
            Text(question.prompt)
                .font(.title3.weight(.semibold))
            QuestionImageView(imageName: question.imageName)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(.vertical, 4)
    }
}

// MARK: - Seguimiento de preguntas (círculos)

enum TrackerState {
    case pending   // sin color
    case correct   // verde
    case wrong     // rojo
}

struct QuestionTracker: View {
    let states: [TrackerState]
    let current: Int
    let onSelect: (Int) -> Void

    var body: some View {
        ScrollViewReader { proxy in
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 6) {
                    ForEach(states.indices, id: \.self) { index in
                        circle(index)
                            .id(index)
                    }
                }
                .padding(.horizontal, 6)
                .padding(.vertical, 8)
            }
            .onChange(of: current) { _, newValue in
                withAnimation { proxy.scrollTo(newValue, anchor: .center) }
            }
        }
    }

    private func circle(_ index: Int) -> some View {
        let isCurrent = index == current
        let state = states[index]
        return Button {
            onSelect(index)
        } label: {
            Text("\(index + 1)")
                .font(.caption.weight(isCurrent ? .bold : .medium))
                .foregroundStyle(state == .pending ? Color.primary : Color.white)
                .frame(width: 30, height: 30)
                .background(fill(state), in: Circle())
                .overlay(
                    Circle().stroke(isCurrent ? AppTheme.selection : strokeColor(state),
                                    lineWidth: isCurrent ? 3 : 1)
                )
                .scaleEffect(isCurrent ? 1.18 : 1)
                .animation(.easeOut(duration: 0.15), value: isCurrent)
        }
        .buttonStyle(.plain)
        .accessibilityLabel("Pregunta \(index + 1)")
    }

    private func fill(_ state: TrackerState) -> Color {
        switch state {
        case .pending: return Color(.secondarySystemGroupedBackground)
        case .correct: return AppTheme.success
        case .wrong: return AppTheme.danger
        }
    }

    private func strokeColor(_ state: TrackerState) -> Color {
        state == .pending ? Color.secondary.opacity(0.35) : Color.clear
    }
}
