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
        let entry = TasksEntry(date: now, data: WidgetData.load(now: now))
        let next = Calendar.current.date(byAdding: .minute, value: 30, to: now) ?? now.addingTimeInterval(1800)
        completion(Timeline(entries: [entry], policy: .after(next)))
    }
}

struct TasksWidget: Widget {
    var body: some WidgetConfiguration {
        StaticConfiguration(kind: "OsaTasks", provider: TasksProvider()) { entry in
            TasksWidgetView(entry: entry)
                .containerBackground(for: .widget) {
                    Color(uiColor: .systemBackground)
                }
        }
        .configurationDisplayName("Písemky a úkoly")
        .description("Nejbližší písemky a domácí úkoly.")
        .supportedFamilies([.systemSmall, .systemMedium])
    }
}

struct TasksWidgetView: View {
    @Environment(\.widgetFamily) private var family
    let entry: TasksEntry

    private var visibleTasks: [WidgetTask] {
        family == .systemSmall
            ? Array(entry.data.tasks.prefix(3))
            : Array(entry.data.tasks.prefix(5))
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text("Písemky a úkoly")
                .font(.caption.weight(.semibold))
                .foregroundStyle(.secondary)

            if visibleTasks.isEmpty {
                Spacer()
                Text("Nic naplánováno")
                    .font(.subheadline.weight(.semibold))
                Spacer()
            } else {
                ForEach(visibleTasks) { task in
                    HStack(spacing: 7) {
                        Image(systemName: task.kind == .exam ? "exclamationmark.circle.fill" : "clock.fill")
                            .font(.system(size: 10, weight: .semibold))
                            .foregroundStyle(Color(palette: Palette.color(hex: task.colorHex)))
                        VStack(alignment: .leading, spacing: 0) {
                            Text(task.subject)
                                .font(.caption.weight(.semibold))
                                .lineLimit(1)
                            if !task.detail.isEmpty {
                                Text(task.detail)
                                    .font(.system(size: 9))
                                    .foregroundStyle(.secondary)
                                    .lineLimit(1)
                            }
                        }
                        Spacer(minLength: 0)
                        Text(task.timeLabel.isEmpty ? task.dateLabel : "\(task.dateLabel) \(task.timeLabel)")
                            .font(.system(size: 9))
                            .foregroundStyle(.secondary)
                            .lineLimit(1)
                    }
                }
                Spacer(minLength: 0)
            }
        }
    }
}
