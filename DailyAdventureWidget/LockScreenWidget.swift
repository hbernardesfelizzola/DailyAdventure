//
//  LockScreenWidget.swift
//  DailyAdventureWidget
//
//  Widgets da tela bloqueada — circular, retangular e em linha.
//  O sistema pinta tudo em uma cor só; o estilo aqui vem da tipografia e dos ícones.

import WidgetKit
import SwiftUI

struct LockScreenWidget: Widget {
    let kind = "LockScreenWidget"

    var body: some WidgetConfiguration {
        StaticConfiguration(kind: kind, provider: DailyAdventureProvider()) { entry in
            LockScreenWidgetView(entry: entry)
                .containerBackground(.fill.tertiary, for: .widget)
        }
        .configurationDisplayName("Quest progress")
        .description("Today's quests on your Lock Screen.")
        .supportedFamilies([.accessoryCircular, .accessoryRectangular, .accessoryInline])
    }
}

// MARK: - Router

struct LockScreenWidgetView: View {
    let entry: DailyAdventureEntry
    @Environment(\.widgetFamily) var family

    var body: some View {
        Group {
            switch family {
            case .accessoryCircular:    CircularView(entry: entry)
            case .accessoryRectangular: RectangularView(entry: entry)
            default:                    InlineView(entry: entry)
            }
        }
        // Accessory widgets têm pouquíssimo espaço (circular tem ~76pt de diâmetro) — não deixa
        // escalar além do tamanho padrão de Dynamic Type pra não cortar o conteúdo.
        .dynamicTypeSize(.xSmall ... .large)
        .widgetURL(URL(string: "dailyadventure://today"))
    }
}

// MARK: - Circular

struct CircularView: View {
    let entry: DailyAdventureEntry

    var body: some View {
        switch entry.phase {
        case .empty:
            ZStack {
                AccessoryWidgetBackground()
                Image(systemName: "star")
                    .font(.title3.weight(.semibold))
            }
            .accessibilityLabel(Text("What's today's adventure?"))
        case .complete:
            ZStack {
                AccessoryWidgetBackground()
                Image(systemName: "star.fill")
                    .font(.title3.weight(.semibold))
            }
            .accessibilityLabel(Text("Day complete."))
        case .inProgress:
            Gauge(value: entry.progress) {
                Image(systemName: "star")
            } currentValueLabel: {
                Text(verbatim: "\(entry.completedCount)/\(entry.totalCount)")
                    .font(.system(.body, design: .rounded).weight(.bold))
            }
            .gaugeStyle(.accessoryCircularCapacity)
            .accessibilityLabel(Text("\(entry.completedCount) of \(entry.totalCount) quests done"))
        }
    }
}

// MARK: - Rectangular

struct RectangularView: View {
    let entry: DailyAdventureEntry

    var body: some View {
        VStack(alignment: .leading, spacing: 1) {
            Label {
                switch entry.phase {
                case .empty: Text(verbatim: "DailyAdventure")
                case .inProgress: Text("\(entry.completedCount) of \(entry.totalCount) quests done")
                case .complete: Text("Day complete.")
                }
            } icon: {
                Image(systemName: entry.adventure.completionLevel.widgetIcon)
            }
            .font(.caption.weight(.semibold))
            .lineLimit(1)

            Group {
                if entry.adventure.mainQuest.isEmpty {
                    if entry.phase == .empty {
                        Text("What's today's adventure?")
                    } else if let next = entry.spotlight {
                        Text(verbatim: next.title)
                    }
                } else {
                    Text(verbatim: entry.adventure.mainQuest)
                }
            }
            .font(.serif(.headline, weight: .semibold))
            .lineLimit(2)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}

// MARK: - Inline

struct InlineView: View {
    let entry: DailyAdventureEntry

    var body: some View {
        Label {
            switch entry.phase {
            case .empty:
                Text("What's today's adventure?")
            case .complete:
                Text("Day complete.")
            case .inProgress:
                Text("\(entry.completedCount) of \(entry.totalCount) quests done")
            }
        } icon: {
            Image(systemName: entry.adventure.completionLevel.widgetIcon)
        }
    }
}

// MARK: - Previews

#Preview(as: .accessoryCircular) {
    LockScreenWidget()
} timeline: {
    DailyAdventureEntry.placeholder
}

#Preview(as: .accessoryRectangular) {
    LockScreenWidget()
} timeline: {
    DailyAdventureEntry.placeholder
}

#Preview(as: .accessoryInline) {
    LockScreenWidget()
} timeline: {
    DailyAdventureEntry.placeholder
}
