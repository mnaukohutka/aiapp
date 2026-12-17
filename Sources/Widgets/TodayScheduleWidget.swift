import WidgetKit
import SwiftUI
import UIKit

struct TodayScheduleEntry: TimelineEntry {
    let date: Date
    let data: WidgetData
}

struct TodayScheduleProvider: TimelineProvider {
    func placeholder(in context: Context) -> TodayScheduleEntry {
        TodayScheduleEntry(date: .now, data: WidgetData(lessons: [
            WidgetLesson(id: "1", title: "Matematika", subtitle: "Novák · 12", iconName: "function", colorHex: "#0091FF", time: "8:00", hasExam: true, hasHomework: false, isCancelled: false),
            WidgetLesson(id: "2", title: "Čeština", subtitle: "Svobodová · 3", iconName: "text.book.closed.fill", colorHex: "#46A758", time: "8:55", hasExam: false, hasHomework: true, isCancelled: false),
            WidgetLesson(id: "3", title: "Fyzika", subtitle: "Doležal · 7", iconName: "atom", colorHex: "#8E4EC6", time: "10:00", hasExam: false, hasHomework: false, isCancelled: false)
        ], tasks: []))
    }

    func getSnapshot(in context: Context, completion: @escaping (TodayScheduleEntry) -> Void) {
        completion(TodayScheduleEntry(date: .now, data: WidgetData.load()))
    }

    func getTimeline(in context: Context, completion: @escaping (Timeline<TodayScheduleEntry>) -> Void) {
        let now = Date.now
        let entry = TodayScheduleEntry(date: now, data: WidgetData.load(now: now))
        let next = Calendar.current.date(byAdding: .minute, value: 15, to: now) ?? now.addingTimeInterval(900)
        completion(Timeline(entries: [entry], policy: .after(next)))
    }
}

struct TodayScheduleWidget: Widget {
    var body: some WidgetConfiguration {
        StaticConfiguration(kind: "OsaTodaySchedule", provider: TodayScheduleProvider()) { entry in
            TodayScheduleWidgetView(entry: entry)
                .containerBackground(for: .widget) {
                    Color(uiColor: .systemBackground)
                }
        }
        .configurationDisplayName("Dnešní rozvrh")
        .description("Rychlý náhled na dnešní hodiny.")
        .supportedFamilies([.systemSmall, .systemMedium, .accessoryRectangular, .accessoryInline])
    }
}

struct TodayScheduleWidgetView: View {
    @Environment(\.widgetFamily) private var family
    let entry: TodayScheduleEntry

    private var visibleLessons: [WidgetLesson] {
        switch family {
        case .systemSmall: return Array(entry.data.lessons.prefix(3))
        case .systemMedium: return Array(entry.data.lessons.prefix(5))
        default: return Array(entry.data.lessons.prefix(1))
        }
    }

    var body: some View {
        switch family {
        case .accessoryInline:
            Text(inlineText)
        case .accessoryRectangular:
            rectangular
        default:
            standard
        }
    }

    private var inlineText: String {
        if let holiday = entry.data.holidayName { return holiday }
        guard let first = entry.data.lessons.first else { return "Dnes volno" }
        return "\(first.time) \(first.title)"
    }

    private var rectangular: some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(entry.data.holidayName ?? "Dnes")
                .font(.caption2.weight(.semibold))
                .foregroundStyle(.secondary)
            if let first = entry.data.lessons.first {
                HStack(spacing: 6) {
                    Image(systemName: first.iconName)
                        .foregroundStyle(Color(palette: Palette.color(hex: first.colorHex)))
                    Text(first.title)
                        .font(.headline)
                }
                Text("\(first.time) · \(first.subtitle)")
                    .font(.caption2)
                    .foregroundStyle(.secondary)
                    .lineLimit(1)
            } else {
                Text("Volný den")
                    .font(.headline)
            }
        }
    }

    private var standard: some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack {
                Text(entry.data.holidayName ?? "Dnes")
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(.secondary)
                Spacer()
                Text(DayMath.dayNumber(entry.date))
                    .font(.caption2)
                    .foregroundStyle(.tertiary)
            }

            if entry.data.lessons.isEmpty {
                Spacer()
                Text(entry.data.holidayName ?? "Volný den")
                    .font(.subheadline.weight(.semibold))
                Text(entry.data.holidayName == nil ? "Žádné hodiny." : "Prázdniny, žádné hodiny.")
                    .font(.caption2)
                    .foregroundStyle(.secondary)
                Spacer()
            } else {
                ForEach(visibleLessons) { lesson in
                    HStack(spacing: 7) {
                        RoundedRectangle(cornerRadius: 2)
                            .fill(Color(palette: Palette.color(hex: lesson.colorHex)))
                            .frame(width: 3, height: 22)
                        VStack(alignment: .leading, spacing: 0) {
                            Text(lesson.title)
                                .font(.caption.weight(.semibold))
                                .strikethrough(lesson.isCancelled)
                                .lineLimit(1)
                            Text("\(lesson.time) · \(lesson.subtitle)")
                                .font(.system(size: 9))
                                .foregroundStyle(.secondary)
                                .lineLimit(1)
                        }
                        Spacer(minLength: 0)
                        if lesson.hasExam {
                            Image(systemName: "exclamationmark.circle.fill")
                                .font(.system(size: 9))
                                .foregroundStyle(.red)
                        }
                        if lesson.hasHomework {
                            Image(systemName: "clock.fill")
                                .font(.system(size: 9))
                                .foregroundStyle(.orange)
                        }
                    }
                }
                Spacer(minLength: 0)
            }
        }
    }
}
