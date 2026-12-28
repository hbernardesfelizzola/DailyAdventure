//
//  WidgetEntry.swift
//  DailyAdventureWidget
//

import WidgetKit
import SwiftUI
import SwiftData

// MARK: - Timeline Entry

struct DailyAdventureEntry: TimelineEntry {
    let date: Date
    let adventure: DailyAdventure

    var completedCount: Int { adventure.completedQuests.count }
    var totalCount: Int { adventure.totalQuests }
    var progress: Double { adventure.completionPercentage }

    /// Mesmos três estados do cabeçalho da Today.
    enum Phase { case empty, inProgress, complete }

    var phase: Phase {
        guard totalCount > 0 else { return .empty }
        return adventure.completionLevel == .complete ? .complete : .inProgress
    }

    /// Quest em destaque no widget pequeno: a aventura do dia enquanto não concluída,
    /// senão a próxima missão secundária em aberto.
    var spotlight: (title: String, category: QuestCategory?)? {
        if !adventure.mainQuest.isEmpty, !adventure.isMainQuestCompleted {
            return (adventure.mainQuest, nil)
        }
        if let next = adventure.sideQuests.first(where: { !$0.isCompleted }) {
            return (next.title, next.category)
        }
        return nil
    }

    static var placeholder: DailyAdventureEntry {
        let q1 = Quest(title: String(localized: "Weekly team report"), category: .work)
        let q2 = Quest(title: String(localized: "Evening jog"), category: .health)
        let q3 = Quest(title: String(localized: "Call a friend"), category: .relationship)
        let adventure = DailyAdventure(
            mainQuest: String(localized: "Finish the first chapter"),
            sideQuests: [q1, q2, q3],
            completedQuests: [q1]
        )
        return DailyAdventureEntry(date: Date(), adventure: adventure)
    }
}

// MARK: - Shared Timeline Provider

struct DailyAdventureProvider: TimelineProvider {
    func placeholder(in context: Context) -> DailyAdventureEntry { .placeholder }

    func getSnapshot(in context: Context, completion: @escaping (DailyAdventureEntry) -> Void) {
        completion(context.isPreview ? .placeholder : loadEntry())
    }

    func getTimeline(in context: Context, completion: @escaping (Timeline<DailyAdventureEntry>) -> Void) {
        let entry = loadEntry()
        let midnight = Calendar.current.startOfDay(
            for: Calendar.current.date(byAdding: .day, value: 1, to: Date())!
        )
        completion(Timeline(entries: [entry], policy: .after(midnight)))
    }

    private func loadEntry() -> DailyAdventureEntry {
        let context = ModelContext(PersistenceController.shared)
        let todayStart = Calendar.current.startOfDay(for: Date())

        let todayDescriptor = FetchDescriptor<DailyAdventure>(
            predicate: #Predicate { $0.calendarDay == todayStart }
        )
        let adventure = (try? context.fetch(todayDescriptor))?.first ?? DailyAdventure()

        return DailyAdventureEntry(date: Date(), adventure: adventure)
    }
}

// MARK: - DayCompletionLevel widget helpers

extension DayCompletionLevel {
    /// Ícone monocromático para os widgets da tela bloqueada.
    var widgetIcon: String {
        switch self {
        case .complete: return "star.fill"
        case .partial:  return "star.leadinghalf.filled"
        case .empty:    return "star"
        }
    }
}

// MARK: - Fundo (versão estática do AnimatedBackgroundView do app)

struct WidgetBackground: View {
    @Environment(\.colorScheme) var colorScheme

    // Mesmas cores do fundo 60:30:10 do app: creme, azul no canto superior direito, verde no inferior esquerdo.
    private var lightColors: [Color] {
        let cream = Color(hex: "FBF6E3")
        return [
            cream, Color(hex: "E1DFE4"), Color(hex: "C6C7E5"),
            cream, cream, Color(hex: "E1DFE4"),
            Color(hex: "AFDEB6"), Color(hex: "D5EACD"), cream
        ]
    }

    private var darkColors: [Color] {
        let navy = Color(hex: "011936")
        return [
            navy, Color(hex: "132954"), Color(hex: "243872"),
            navy, navy, Color(hex: "132954"),
            Color(hex: "14404A"), Color(hex: "0B2D40"), navy
        ]
    }

    var body: some View {
        MeshGradient(
            width: 3, height: 3,
            points: [
                [0.0, 0.0], [0.55, 0.0], [1.0, 0.0],
                [0.0, 0.45], [0.42, 0.45], [1.0, 0.4],
                [0.0, 1.0], [0.45, 1.0], [1.0, 1.0]
            ],
            colors: colorScheme == .dark ? darkColors : lightColors
        )
    }
}

// MARK: - Peças compartilhadas

/// Data em caixa alta, como o eyebrow da Today: "QUI., 17 DE DEZ." ou, compacta, "QUI., 17".
struct WidgetDateLabel: View {
    let date: Date
    var compact = false

    private var format: Date.FormatStyle {
        compact ? .dateTime.weekday(.abbreviated).day() : .dateTime.weekday(.abbreviated).day().month(.abbreviated)
    }

    var body: some View {
        SectionLabel(verbatim: date.formatted(format))
            .font(.caption2.weight(.semibold))
            .lineLimit(1)
    }
}

/// Anel de progresso do dia: azul em andamento, dourado com estrela quando completo.
struct WidgetDayRing: View {
    let entry: DailyAdventureEntry
    let size: CGFloat

    var body: some View {
        if entry.phase == .complete {
            ProgressRing(progress: 1, tint: Theme.goldComplete, size: size) {
                Image(systemName: "star.fill")
                    .font(.system(size: size * 0.38))
                    .foregroundStyle(Theme.goldComplete)
            }
        } else {
            ProgressRing(progress: entry.progress, tint: Theme.accent, size: size) {
                Text(verbatim: "\(entry.completedCount)/\(entry.totalCount)")
                    .font(.system(size: size * 0.26, weight: .bold, design: .rounded))
                    .foregroundStyle(Theme.ink)
                    .minimumScaleFactor(0.7)
            }
        }
    }
}
