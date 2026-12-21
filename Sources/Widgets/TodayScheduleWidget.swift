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
        let data = WidgetData.load(now: now)
        var entries = [TodayScheduleEntry(date: now, data: data)]
        for offset in 1...6 {
            guard let date = DayMath.calendar.date(
                byAdding: .day,
                value: offset,
                to: DayMath.startOfDay(now)
            ) else { continue }
            entries.append(TodayScheduleEntry(date: date, data: data))
        }
        let next = DayMath.calendar.date(
            byAdding: .day,
            value: 1,
            to: DayMath.startOfDay(now)
        ) ?? now.addingTimeInterval(86_400)
        completion(Timeline(entries: entries, policy: .after(next)))
    }
}

struct TodayScheduleWidget: Widget {
    var body: some WidgetConfiguration {
        StaticConfiguration(kind: "OsaTodaySchedule", provider: TodayScheduleProvider()) { entry in
            TodayScheduleWidgetView(entry: entry)
                .widgetURL(URL(string: "osa://overview"))
                .containerBackground(for: .widget) {
                    Color(uiColor: .systemBackground)
                }
        }
        .configurationDisplayName("Dnešní rozvrh")
        .description("Rychlý náhled na dnešní hodiny.")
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

struct TodayScheduleWidgetView: View {
    @Environment(\.widgetFamily) private var family
    @Environment(\.widgetRenderingMode) private var renderingMode
    let entry: TodayScheduleEntry

    private var day: WidgetDay? { entry.data.day(for: entry.date) }
    private var lessons: [WidgetLesson] { day?.lessons ?? entry.data.lessons }
    private var holidayName: String? { day?.holidayName ?? entry.data.holidayName }
    private var isStale: Bool { !entry.data.hasDay(entry.date) }

    var body: some View {
        switch family {
        case .accessoryInline:
            Text(inlineText)
        case .accessoryCircular:
            circular
        case .accessoryRectangular:
            rectangular
        case .systemLarge:
            column(limit: 8)
        case .systemExtraLarge:
            extraLarge
        default:
            standard
        }
    }

    // MARK: - Zamykací obrazovka

    private var inlineText: String {
        if isStale { return "Data nejsou aktuální" }
        if let holiday = holidayName { return holiday }
        guard let first = lessons.first else { return "Dnes volno" }
        return "\(first.time) \(first.title)"
    }

    private var circular: some View {
        ZStack {
            AccessoryWidgetBackground()
            VStack(spacing: 1) {
                if isStale {
                    Image(systemName: "exclamationmark.triangle.fill")
                        .font(.title3)
                    Text("Aktualizuj")
                        .font(.system(size: 9, weight: .semibold))
                } else if let holiday = holidayName {
                    Image(systemName: "sun.max.fill")
                        .font(.title3)
                    Text(holiday)
                        .font(.system(size: 9, weight: .semibold))
                        .lineLimit(1)
                        .minimumScaleFactor(0.6)
                } else if let first = lessons.first {
                    Image(systemName: first.iconName)
                        .font(.title3)
                    Text(first.time)
                        .font(.system(size: 11, weight: .semibold))
                } else {
                    Image(systemName: "cup.and.saucer.fill")
                        .font(.title3)
                    Text("Volno")
                        .font(.system(size: 9))
                }
            }
            .widgetAccentable()
        }
    }

    private var rectangular: some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(isStale ? "Data nejsou aktuální" : holidayName ?? "Dnes")
                .font(.caption2.weight(.semibold))
                .foregroundStyle(.secondary)
            if isStale {
                Text("Otevři Osu a obnov data.")
                    .font(.caption2)
                    .foregroundStyle(.secondary)
            } else if let first = lessons.first {
                HStack(spacing: 6) {
                    Image(systemName: first.iconName)
                        .foregroundStyle(color(first.colorHex))
                    Text(first.title)
                        .font(.headline)
                }
                .widgetAccentable()
                Text("\(first.time) · \(first.subtitle)")
                    .font(.caption2)
                    .foregroundStyle(.secondary)
                    .lineLimit(1)
            } else {
                Text("Volný den")
                    .font(.headline)
                    .widgetAccentable()
            }
        }
    }

    // MARK: - Plocha

    private var standard: some View {
        VStack(alignment: .leading, spacing: 6) {
            header

            if isStale {
                staleState
            } else if lessons.isEmpty {
                Spacer()
                if entry.data.isEmptyDataset {
                    WidgetEmptyHint(compact: true)
                } else {
                    Text(holidayName ?? "Volný den")
                        .font(.subheadline.weight(.semibold))
                    Text(holidayName == nil ? "Žádné hodiny." : "Prázdniny, žádné hodiny.")
                        .font(.caption2)
                        .foregroundStyle(.secondary)
                }
                Spacer()
            } else {
                ForEach(Array(lessons.prefix(family == .systemSmall ? 3 : 5))) { lesson in
                    row(lesson)
                }
                Spacer(minLength: 0)
            }
        }
    }

    private func column(limit: Int) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            header
            if isStale {
                staleState
            } else if lessons.isEmpty {
                Spacer()
                if entry.data.isEmptyDataset {
                    WidgetEmptyHint(compact: true)
                } else {
                    Text(holidayName ?? "Volný den")
                        .font(.headline)
                    Text("Žádné hodiny.")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
                Spacer()
            } else {
                ForEach(Array(lessons.prefix(limit))) { lesson in
                    row(lesson)
                }
                Spacer(minLength: 0)
            }
        }
    }

    private var extraLarge: some View {
        VStack(alignment: .leading, spacing: 10) {
            header
            if isStale {
                staleState
            } else if lessons.isEmpty {
                Spacer()
                if entry.data.isEmptyDataset {
                    WidgetEmptyHint(compact: false)
                } else {
                    Text(holidayName ?? "Volný den")
                        .font(.title3.weight(.semibold))
                    Text("Žádné hodiny.")
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                }
                Spacer()
            } else {
                LazyVGrid(
                    columns: [GridItem(.flexible(), spacing: 16, alignment: .leading), GridItem(.flexible(), spacing: 16, alignment: .leading)],
                    alignment: .leading,
                    spacing: 10
                ) {
                    ForEach(Array(lessons.prefix(12))) { lesson in
                        row(lesson, font: .subheadline, barHeight: 26)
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
            Text("Otevři Osu na iPhonu a nech rozvrh obnovit.")
                .font(.caption2)
                .foregroundStyle(.secondary)
            Spacer(minLength: 0)
        }
    }

    private var header: some View {
        HStack {
            Text(isStale ? "Data nejsou aktuální" : holidayName ?? "Dnes")
                .font(.caption.weight(.semibold))
                .foregroundStyle(isStale ? Color.osaHomework : Color.secondary)
                .lineLimit(1)
            Spacer()
            Text(DayMath.dayNumber(entry.date))
                .font(.caption2)
                .foregroundStyle(.tertiary)
        }
    }

    private func row(_ lesson: WidgetLesson, font: Font = .caption, barHeight: CGFloat = 22) -> some View {
        HStack(spacing: 7) {
            RoundedRectangle(cornerRadius: 2)
                .fill(color(lesson.colorHex))
                .frame(width: 3, height: barHeight)
            VStack(alignment: .leading, spacing: 0) {
                Text(lesson.title)
                    .font(font.weight(.semibold))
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

    /// Na zamykací obrazovce se barvy přebarvují, proto se drží systémová barva.
    private func color(_ hex: String) -> Color {
        renderingMode == .fullColor ? Color(palette: Palette.color(hex: hex)) : .primary
    }
}
