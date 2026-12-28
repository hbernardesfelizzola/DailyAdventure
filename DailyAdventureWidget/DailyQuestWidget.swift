//
//  DailyQuestWidget.swift
//  DailyAdventureWidget
//
//  Widgets da tela de início, no visual da Today:
//  - Small: a quest em destaque e o anel do dia.
//  - Medium: aventura do dia + missões secundárias e o anel do dia.
//

import WidgetKit
import SwiftUI

struct DailyQuestWidget: Widget {
    let kind = "DailyQuestWidget"

    var body: some WidgetConfiguration {
        StaticConfiguration(kind: kind, provider: DailyAdventureProvider()) { entry in
            DailyQuestWidgetView(entry: entry)
        }
        .configurationDisplayName("Today's adventure")
        .description("Your daily adventure and quests at a glance.")
        .supportedFamilies([.systemSmall, .systemMedium])
    }
}

// MARK: - Router

struct DailyQuestWidgetView: View {
    let entry: DailyAdventureEntry
    @Environment(\.widgetFamily) var family

    var body: some View {
        Group {
            switch family {
            case .systemMedium: MediumQuestView(entry: entry)
            default:            SmallQuestView(entry: entry)
            }
        }
        .containerBackground(for: .widget) { WidgetBackground() }
        .dynamicTypeSize(.xSmall ... .xLarge)
        .widgetURL(URL(string: "dailyadventure://today"))
    }
}

/// Fonte serifada da aventura do dia, em tamanho de widget.
private extension Font {
    static let widgetQuest = Font.serif(.headline, weight: .semibold)
    static let widgetTitle = Font.serif(.title3, weight: .bold)
}

// MARK: - Small

struct SmallQuestView: View {
    let entry: DailyAdventureEntry

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            HStack(alignment: .top) {
                WidgetDateLabel(date: entry.date, compact: true)
                Spacer(minLength: 4)
                if entry.phase != .empty {
                    WidgetDayRing(entry: entry, size: 40)
                }
            }

            Spacer(minLength: 6)

            switch entry.phase {
            case .empty:
                Text("What's today's adventure?")
                    .font(.widgetTitle)
                    .foregroundStyle(Theme.ink)
                    .minimumScaleFactor(0.8)
            case .complete:
                Text("Day complete.")
                    .font(.widgetTitle)
                    .foregroundStyle(Theme.ink)
            case .inProgress:
                if let spotlight = entry.spotlight {
                    VStack(alignment: .leading, spacing: 4) {
                        questTag(for: spotlight.category)
                        Text(verbatim: spotlight.title)
                            .font(.widgetQuest)
                            .foregroundStyle(Theme.ink)
                            .lineLimit(3)
                            .minimumScaleFactor(0.85)
                    }
                }
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
    }

    @ViewBuilder
    private func questTag(for category: QuestCategory?) -> some View {
        if let category {
            Label(category.localizedName, systemImage: category.icon)
                .font(.caption2.weight(.semibold))
                .foregroundStyle(category.labelColor)
                .labelStyle(.titleAndIcon)
        } else {
            Label("Main quest", systemImage: Theme.Icons.mainQuest)
                .font(.caption2.weight(.semibold))
                .foregroundStyle(Theme.accent)
        }
    }
}

// MARK: - Medium

struct MediumQuestView: View {
    let entry: DailyAdventureEntry

    private var adventure: DailyAdventure { entry.adventure }
    private let maxSideQuests = 3

    var body: some View {
        HStack(alignment: .top, spacing: 14) {
            VStack(alignment: .leading, spacing: 6) {
                WidgetDateLabel(date: entry.date)

                switch entry.phase {
                case .empty:
                    Spacer(minLength: 0)
                    Text("What's today's adventure?")
                        .font(.widgetTitle)
                        .foregroundStyle(Theme.ink)
                    Spacer(minLength: 0)
                default:
                    if !adventure.mainQuest.isEmpty {
                        mainQuest
                    }
                    ForEach(adventure.sideQuests.prefix(maxSideQuests)) { quest in
                        sideQuestRow(quest)
                    }
                    if adventure.sideQuests.count > maxSideQuests {
                        Text("+ \(adventure.sideQuests.count - maxSideQuests) more")
                            .font(.caption2.weight(.semibold))
                            .foregroundStyle(Theme.inkSecondary)
                    }
                    Spacer(minLength: 0)
                }
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)

            if entry.phase != .empty {
                VStack(spacing: 6) {
                    WidgetDayRing(entry: entry, size: 64)
                    if entry.phase == .complete {
                        Text("Day complete.")
                            .font(.caption2.weight(.semibold))
                            .foregroundStyle(Theme.goldText)
                            .multilineTextAlignment(.center)
                    }
                }
                .frame(maxHeight: .infinity)
            }
        }
    }

    private var mainQuest: some View {
        let done = adventure.isMainQuestCompleted
        return HStack(alignment: .firstTextBaseline, spacing: 6) {
            Image(systemName: Theme.Icons.mainQuest)
                .font(.caption)
                .foregroundStyle(done ? Theme.goldComplete : Theme.accent)
            Text(verbatim: adventure.mainQuest)
                .font(.widgetQuest)
                .foregroundStyle(done ? Theme.inkSecondary : Theme.ink)
                .strikethrough(done, color: Theme.inkSecondary)
                .lineLimit(2)
        }
        .padding(.bottom, 2)
    }

    private func sideQuestRow(_ quest: Quest) -> some View {
        let done = quest.isCompleted
        let tint = quest.category?.color ?? Theme.accent
        return HStack(spacing: 6) {
            Image(systemName: done ? "checkmark.circle.fill" : "circle")
                .font(.footnote)
                .foregroundStyle(done ? tint : tint.opacity(0.6))
            Text(verbatim: quest.title)
                .font(.footnote)
                .foregroundStyle(done ? Theme.inkSecondary : Theme.ink)
                .strikethrough(done, color: Theme.inkSecondary)
                .lineLimit(1)
        }
    }
}

// MARK: - Previews

#Preview(as: .systemSmall) {
    DailyQuestWidget()
} timeline: {
    DailyAdventureEntry.placeholder
    DailyAdventureEntry(date: .now, adventure: DailyAdventure())
}

#Preview(as: .systemMedium) {
    DailyQuestWidget()
} timeline: {
    DailyAdventureEntry.placeholder
    DailyAdventureEntry(date: .now, adventure: DailyAdventure())
}
