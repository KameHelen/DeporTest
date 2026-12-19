
import SwiftUI

struct TopicsListView: View {
    @EnvironmentObject var appState: AppState
    let sportId: String
    let quizMode: QuizMode

    @State private var expandedTopics: Set<String> = []
    /// Dificultades cuyo estado se ha invertido respecto al de por defecto
    /// (por defecto se despliegan si tienen 3 tests o menos).
    @State private var toggledDifficulties: Set<String> = []

    private let topicSymbols = ["arrow.up.forward.circle.fill",
                                "arrow.triangle.2.circlepath",
                                "hand.tap.fill",
                                "exclamationmark.triangle.fill"]

    private var topics: [Topic] {
        appState.topics.filter { $0.sportId == sportId }.sorted { $0.order < $1.order }
    }

    private var sportQuestions: [Question] {
        appState.allQuestions.filter { $0.sportId == sportId }
    }

    private func tests(of topic: Topic) -> [TestSet] {
        appState.testSets.filter { $0.topicId == topic.id }
    }

    private func tests(of topic: Topic, difficulty: Difficulty) -> [TestSet] {
        tests(of: topic)
            .filter { $0.difficulty == difficulty }
            .sorted { $0.order < $1.order }
    }

    // MARK: Cuerpo

    var body: some View {
        ScrollView {
            VStack(spacing: 14) {
                ForEach(topics) { topic in
                    topicCard(topic)
                }
            }
            .padding(.horizontal, 20)
            .padding(.bottom, 24)
        }
        .appBackground()
        .navigationTitle(quizMode == .study ? "Temas · Estudio" : "Temas · Examen")
        .navigationBarTitleDisplayMode(.inline)
    }

    // MARK: Tema (desplegable)

    private func topicCard(_ topic: Topic) -> some View {
        let expanded = expandedTopics.contains(topic.id)
        let all = tests(of: topic)
        let passed = all.filter { appState.progress(testSetId: $0.id, mode: quizMode)?.lastStatusGreen == true }.count
        let symbol = topicSymbols[(topic.order - 1 + topicSymbols.count) % topicSymbols.count]

        return VStack(spacing: 0) {
            Button {
                withAnimation(.easeInOut(duration: 0.2)) {
                    if expandedTopics.contains(topic.id) {
                        expandedTopics.remove(topic.id)
                    } else {
                        expandedTopics.insert(topic.id)
                    }
                }
            } label: {
                HStack(spacing: 10) {
                    Image(systemName: symbol)
                        .foregroundStyle(AppTheme.primary)
                    Text(topic.name)
                        .font(.headline)
                        .foregroundStyle(Color.primary)
                    Spacer()
                    if !all.isEmpty {
                        Text("\(passed)/\(all.count)")
                            .font(.subheadline.bold())
                            .foregroundStyle(passed == all.count ? AppTheme.success : Color.secondary)
                    }
                    chevron(expanded: expanded)
                }
                .padding(16)
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)

            if expanded {
                Divider()
                VStack(alignment: .leading, spacing: 12) {
                    if all.isEmpty {
                        Text("Todavía no hay tests en este tema.")
                            .font(.subheadline)
                            .foregroundStyle(Color.secondary)
                    }
                    ForEach(Difficulty.allCases, id: \.self) { diff in
                        let list = tests(of: topic, difficulty: diff)
                        if !list.isEmpty {
                            difficultySection(topic: topic, difficulty: diff, list: list)
                        }
                    }
                }
                .padding(16)
                .transition(.opacity)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .cardStyle()
    }

    // MARK: Dificultad (desplegable)

    private func difficultySection(topic: Topic, difficulty: Difficulty, list: [TestSet]) -> some View {
        let key = "\(topic.id)|\(difficulty.rawValue)"
        let expanded = (list.count <= 3) != toggledDifficulties.contains(key)

        return VStack(alignment: .leading, spacing: 4) {
            Button {
                withAnimation(.easeInOut(duration: 0.2)) {
                    if toggledDifficulties.contains(key) {
                        toggledDifficulties.remove(key)
                    } else {
                        toggledDifficulties.insert(key)
                    }
                }
            } label: {
                HStack(spacing: 8) {
                    DifficultyChip(difficulty: difficulty)
                    Text(list.count == 1 ? "1 test" : "\(list.count) tests")
                        .font(.caption)
                        .foregroundStyle(Color.secondary)
                    Spacer()
                    chevron(expanded: expanded)
                }
                .padding(.vertical, 4)
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)

            if expanded {
                ForEach(list) { testSet in
                    NavigationLink {
                        TestRunView(allQuestions: sportQuestions,
                                    quizMode: quizMode,
                                    source: .fixed(topicId: topic.id,
                                                   difficulty: difficulty,
                                                   testSetId: testSet.id))
                    } label: {
                        testRow(testSet)
                    }
                    .buttonStyle(.plain)
                }
            }
        }
    }

    private func testRow(_ testSet: TestSet) -> some View {
        HStack(spacing: 10) {
            Text("Test \(testSet.order)")
                .foregroundStyle(Color.primary)
            Spacer()
            statusView(for: testSet.id)
            Image(systemName: "chevron.right")
                .font(.footnote.weight(.bold))
                .foregroundStyle(.tertiary)
        }
        .padding(.vertical, 8)
        .padding(.horizontal, 12)
        .background(Color(.systemGroupedBackground),
                    in: RoundedRectangle(cornerRadius: 10, style: .continuous))
        .contentShape(Rectangle())
    }

    private func chevron(expanded: Bool) -> some View {
        Image(systemName: "chevron.right")
            .font(.footnote.weight(.bold))
            .foregroundStyle(.tertiary)
            .rotationEffect(.degrees(expanded ? 90 : 0))
    }

    @ViewBuilder
    private func statusView(for testId: String) -> some View {
        if let progress = appState.progress(testSetId: testId, mode: quizMode), let last = progress.attempts.last {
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
