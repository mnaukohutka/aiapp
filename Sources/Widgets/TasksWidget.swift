import WidgetKit
import SwiftUI
import UIKit

struct TasksEntry: TimelineEntry {
    let date: Date
    let data: WidgetData
}

struct TasksProvider: TimelineProvider {
    func placeholder(in context: Context) -> TasksEntry {
        TasksEntry(date: .now, data: WidgetData(lessons: [], tasks: [
            WidgetTask(id: "1", kind: .exam, subject: "Matematika", detail: "Rovnice", dateLabel: "Zítra", timeLabel: "10:00", colorHex: "#E5484D", sortDate: .now),
            WidgetTask(id: "2", kind: .homework, subject: "Čeština", detail: "Sloh na čtvrtek", dateLabel: "Čt 18. 12.", timeLabel: "", colorHex: "#46A758", sortDate: .now)
        ]))
    }

    func getSnapshot(in context: Context, completion: @escaping (TasksEntry) -> Void) {
        completion(TasksEntry(date: .now, data: WidgetData.load()))
    }

    func getTimeline(in context: Context, completion: @escaping (Timeline<TasksEntry>) -> Void) {
        let now = Date.now
        let data = WidgetData.load(now: now)
        var entries = [TasksEntry(date: now, data: data)]
        for offset in 1...6 {
            guard let date = DayMath.calendar.date(
                byAdding: .day,
                value: offset,
                to: DayMath.startOfDay(now)
            ) else { continue }
            entries.append(TasksEntry(date: date, data: data))
        }
        let next = DayMath.calendar.date(
            byAdding: .day,
            value: 1,
            to: DayMath.startOfDay(now)
        ) ?? now.addingTimeInterval(86_400)
        completion(Timeline(entries: entries, policy: .after(next)))
    }
}

struct TasksWidget: Widget {
    var body: some WidgetConfiguration {
        StaticConfiguration(kind: "OsaTasks", provider: TasksProvider()) { entry in
            TasksWidgetView(entry: entry)
                .widgetURL(URL(string: "osa://plan"))
                .containerBackground(for: .widget) {
                    Color(uiColor: .systemBackground)
                }
        }
        .configurationDisplayName("Písemky a úkoly")
        .description("Nejbližší písemky a domácí úkoly.")
        .supportedFamilies([
            .systemSmall,
            .systemMedium,
            .systemLarge,
            .systemExtraLarge,
            .accessoryCircular,
            .accessoryRectangular,
            .accessoryInline
        ])
    }
}

struct TasksWidgetView: View {
    @Environment(\.widgetFamily) private var family
    @Environment(\.widgetRenderingMode) private var renderingMode
    let entry: TasksEntry

    private var tasks: [WidgetTask] {
        entry.data.tasks.filter { $0.sortDate >= DayMath.startOfDay(entry.date) }
    }
    private var isStale: Bool { !entry.data.hasDay(entry.date) }

    private var limit: Int {
        switch family {
        case .systemSmall: return 3
        case .systemMedium: return 5
        case .systemLarge: return 8
        case .systemExtraLarge: return 12
        default: return 2
        }
    }

    var body: some View {
        switch family {
        case .accessoryInline:
            Text(inlineText)
        case .accessoryCircular:
            circular
        case .accessoryRectangular:
            rectangular
        case .systemExtraLarge:
            extraLarge
        default:
            column
        }
    }

    // MARK: - Zamykací obrazovka

    private var inlineText: String {
        if isStale { return "Data nejsou aktuální" }
        guard let first = tasks.first else { return "Nic naplánováno" }
        let prefix = first.kind == .exam ? "Písemka" : "Úkol"
        return "\(prefix): \(first.subject) · \(first.label(at: entry.date))"
    }

    private var circular: some View {
        ZStack {
            AccessoryWidgetBackground()
            if isStale {
                VStack(spacing: 1) {
                    Image(systemName: "exclamationmark.triangle.fill")
                        .font(.title3)
                    Text("Aktualizuj")
                        .font(.system(size: 9, weight: .semibold))
                }
                .widgetAccentable()
            } else {
                VStack(spacing: 0) {
                    Image(systemName: "checklist")
                        .font(.caption2)
                    Text("\(tasks.count)")
                        .font(.title3.weight(.bold))
                    Text("položek")
                        .font(.system(size: 8))
                }
                .widgetAccentable()
            }
        }
    }

    private var rectangular: some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(isStale ? "Data nejsou aktuální" : "Písemky a úkoly")
                .font(.caption2.weight(.semibold))
                .foregroundStyle(isStale ? Color.osaHomework : Color.secondary)
            if isStale {
                Text("Otevři Osu a obnov data.")
                    .font(.caption2)
                    .foregroundStyle(.secondary)
            } else if tasks.isEmpty {
                Text("Nic naplánováno")
                    .font(.headline)
                    .widgetAccentable()
            } else {
                ForEach(Array(tasks.prefix(2))) { task in
                    HStack(spacing: 5) {
                        Image(systemName: task.kind == .exam ? "exclamationmark.circle.fill" : "clock.fill")
                            .font(.system(size: 9, weight: .semibold))
                        Text(task.subject)
                            .font(.caption.weight(.semibold))
                            .lineLimit(1)
                        Spacer(minLength: 0)
                        Text(task.label(at: entry.date))
                            .font(.system(size: 9))
                            .foregroundStyle(.secondary)
                    }
                    .widgetAccentable()
                }
            }
        }
    }

    // MARK: - Plocha

    private var column: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(isStale ? "Data nejsou aktuální" : "Písemky a úkoly")
                .font(.caption.weight(.semibold))
                .foregroundStyle(isStale ? Color.osaHomework : Color.secondary)

            if isStale {
                staleState
            } else if tasks.isEmpty {
                Spacer()
                if entry.data.isEmptyDataset {
                    WidgetEmptyHint(compact: true)
                } else {
                    Text("Nic naplánováno")
                        .font(.subheadline.weight(.semibold))
                }
                Spacer()
            } else {
                ForEach(Array(tasks.prefix(limit))) { task in
                    row(task)
                }
                Spacer(minLength: 0)
            }
        }
    }

    private var extraLarge: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text(isStale ? "Data nejsou aktuální" : "Písemky a úkoly")
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(isStale ? Color.osaHomework : Color.secondary)

            if isStale {
                staleState
            } else if tasks.isEmpty {
                Spacer()
                if entry.data.isEmptyDataset {
                    WidgetEmptyHint(compact: false)
                } else {
                    Text("Nic naplánováno")
                        .font(.title3.weight(.semibold))
                }
                Spacer()
            } else {
                LazyVGrid(
                    columns: [GridItem(.flexible(), spacing: 16, alignment: .leading), GridItem(.flexible(), spacing: 16, alignment: .leading)],
                    alignment: .leading,
                    spacing: 10
                ) {
                    ForEach(Array(tasks.prefix(limit))) { task in
                        row(task, font: .subheadline)
                    }
                }
                Spacer(minLength: 0)
            }
        }
    }

    private var staleState: some View {
        VStack(alignment: .leading, spacing: 4) {
            Spacer(minLength: 0)
            Image(systemName: "exclamationmark.triangle.fill")
                .font(.title3)
                .foregroundStyle(Color.osaHomework)
            Text("Data nejsou aktuální")
                .font(.subheadline.weight(.semibold))
            Text("Otevři Osu na iPhonu a nech data obnovit.")
                .font(.caption2)
                .foregroundStyle(.secondary)
            Spacer(minLength: 0)
        }
    }

    private func row(_ task: WidgetTask, font: Font = .caption) -> some View {
        HStack(spacing: 7) {
            Image(systemName: task.kind == .exam ? "exclamationmark.circle.fill" : "clock.fill")
                .font(.system(size: 10, weight: .semibold))
                .foregroundStyle(accent(task.colorHex))
            VStack(alignment: .leading, spacing: 0) {
                Text(task.subject)
                    .font(font.weight(.semibold))
                    .lineLimit(1)
                if !task.detail.isEmpty {
                    Text(task.detail)
                        .font(.system(size: 9))
                        .foregroundStyle(.secondary)
                        .lineLimit(1)
                }
            }
            Spacer(minLength: 0)
            Text(task.timeLabel.isEmpty ? task.label(at: entry.date) : "\(task.label(at: entry.date)) \(task.timeLabel)")
                .font(.system(size: 9))
                .foregroundStyle(.secondary)
                .lineLimit(1)
        }
    }

    private func accent(_ hex: String) -> Color {
        renderingMode == .fullColor ? Color(palette: Palette.color(hex: hex)) : .primary
    }
}
