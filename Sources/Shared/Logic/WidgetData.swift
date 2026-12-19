import Foundation
import SwiftData

/// Zjednodušená data pro widgety. Vzniká v aplikaci, ukládá se do sdíleného
/// úložiště jako JSON a widget si ji jen přečte — neotvírá databázi.
struct WidgetLesson: Identifiable, Codable, Equatable {
    var id: String
    var title: String
    var subtitle: String
    var iconName: String
    var colorHex: String
    var time: String
    var hasExam: Bool
    var hasHomework: Bool
    var isCancelled: Bool
}

struct WidgetTask: Identifiable, Codable, Equatable {
    enum Kind: String, Codable {
        case exam
        case homework
    }

    var id: String
    var kind: Kind
    var subject: String
    var detail: String
    var dateLabel: String
    var timeLabel: String
    var colorHex: String
    var sortDate: Date
}

struct WidgetData: Codable, Equatable {
    var lessons: [WidgetLesson] = []
    var tasks: [WidgetTask] = []
    var holidayName: String? = nil
    var generatedAt: Date = .now
    /// Data přišla ze sdíleného snímku, ne z vlastní databáze widgetu.
    var fromSnapshot: Bool = false

    var hasContent: Bool { !lessons.isEmpty || !tasks.isEmpty }

    /// Snímek z jiného dne se nesmí vydávat za dnešní data.
    func isStale(at date: Date = .now) -> Bool {
        !DayMath.isSameDay(generatedAt, date)
    }

    /// Žádná data vůbec — widget nedostal snímek a jeho databáze je prázdná.
    var isEmptyDataset: Bool { !fromSnapshot && lessons.isEmpty && tasks.isEmpty && holidayName == nil }

    static let cacheKey = "osa.widget.data.v2"
    static let fileName = "osa-widget.json"

    /// Sdílené úložiště existuje jen s App Group v podpisovém profilu.
    static var hasSharedStorage: Bool { AppGroup.containerURL != nil }

    init(
        lessons: [WidgetLesson] = [],
        tasks: [WidgetTask] = [],
        holidayName: String? = nil,
        generatedAt: Date = .now,
        fromSnapshot: Bool = false
    ) {
        self.lessons = lessons
        self.tasks = tasks
        self.holidayName = holidayName
        self.generatedAt = generatedAt
        self.fromSnapshot = fromSnapshot
    }

    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        lessons = try container.decodeIfPresent([WidgetLesson].self, forKey: .lessons) ?? []
        tasks = try container.decodeIfPresent([WidgetTask].self, forKey: .tasks) ?? []
        holidayName = try container.decodeIfPresent(String.self, forKey: .holidayName)
        generatedAt = try container.decodeIfPresent(Date.self, forKey: .generatedAt) ?? .distantPast
        fromSnapshot = try container.decodeIfPresent(Bool.self, forKey: .fromSnapshot) ?? false
    }

    /// Přečte poslední snímek. Když chybí, zkusí databázi (např. první spuštění).
    static func load(now: Date = .now) -> WidgetData {
        if var cached = snapshot() {
            cached.fromSnapshot = true
            return cached
        }
        guard let container = OsaStore.bootstrap().container else {
            return WidgetData(generatedAt: now)
        }
        return make(now: now, context: ModelContext(container))
    }

    /// Snímek ze sdíleného úložiště. Zkouší UserDefaults i soubor.
    static func snapshot() -> WidgetData? {
        if let data = AppGroup.defaults.data(forKey: cacheKey),
           let decoded = try? JSONDecoder().decode(WidgetData.self, from: data) {
            return decoded
        }
        guard let url = AppGroup.containerURL?.appending(path: fileName),
              let data = try? Data(contentsOf: url) else { return nil }
        return try? JSONDecoder().decode(WidgetData.self, from: data)
    }

    /// Uloží snímek do sdíleného úložiště, odkud ho čte widget.
    func store() {
        guard let data = try? JSONEncoder().encode(self) else { return }
        AppGroup.defaults.set(data, forKey: Self.cacheKey)
        if let url = AppGroup.containerURL?.appending(path: Self.fileName) {
            try? data.write(to: url, options: .atomic)
        }
    }

    static func make(now: Date = .now, context: ModelContext) -> WidgetData {
        let bells = (try? context.fetch(FetchDescriptor<BellTime>())) ?? []
        let entries = (try? context.fetch(FetchDescriptor<TimetableEntry>())) ?? []
        let substitutions = (try? context.fetch(FetchDescriptor<Substitution>())) ?? []
        let exams = (try? context.fetch(FetchDescriptor<Exam>())) ?? []
        let homework = (try? context.fetch(FetchDescriptor<Homework>())) ?? []
        let events = (try? context.fetch(FetchDescriptor<EventItem>())) ?? []
        let holidays = (try? context.fetch(FetchDescriptor<Holiday>())) ?? []

        let bellMap = bells.reduce(into: [Int: BellSlot]()) { $0[$1.period] = $1.slot }
        let today = DayMath.startOfDay(now)
        let holiday = HolidayCalendar.range(on: today, in: holidays.map(\.range))

        let items = DayPlanner.items(
            for: today,
            bells: bells.map(\.slot),
            lessons: entries.map(\.planned),
            substitutions: substitutions.map(\.planned),
            exams: exams.map(\.planned),
            homework: homework.map(\.planned),
            events: events.map(\.planned),
            useShortNames: SettingsStore.shared.useShortNames,
            holiday: holiday
        )

        let lessons = items
            .filter { $0.kind == .lesson && !$0.isConflict }
            .map { item in
                WidgetLesson(
                    id: item.id,
                    title: item.title,
                    subtitle: item.subtitle,
                    iconName: item.iconName,
                    colorHex: Palette.color(for: item.colorName).hex,
                    time: DayMath.timeString(item.startMinute),
                    hasExam: item.hasExam,
                    hasHomework: item.hasHomework,
                    isCancelled: item.isCancelled
                )
            }

        var tasks: [WidgetTask] = []
        for exam in exams where DayMath.startOfDay(exam.date) >= today {
            tasks.append(
                WidgetTask(
                    id: "exam-\(exam.uuid.uuidString)",
                    kind: .exam,
                    subject: exam.subjectName,
                    detail: exam.topic,
                    dateLabel: DayMath.relativeLabel(for: exam.date, now: now),
                    timeLabel: bellMap[exam.period].map { DayMath.timeString($0.startMinute) } ?? "",
                    colorHex: Palette.color(for: exam.subjectName).hex,
                    sortDate: exam.date
                )
            )
        }
        for task in homework where !task.isDone {
            tasks.append(
                WidgetTask(
                    id: "homework-\(task.uuid.uuidString)",
                    kind: .homework,
                    subject: task.subjectName,
                    detail: task.note,
                    dateLabel: DayMath.relativeLabel(for: task.dueDate, now: now),
                    timeLabel: "",
                    colorHex: Palette.color(for: task.subjectName).hex,
                    sortDate: task.dueDate
                )
            )
        }
        tasks.sort { $0.sortDate < $1.sortDate }

        return WidgetData(
            lessons: lessons,
            tasks: Array(tasks.prefix(8)),
            holidayName: holiday?.name,
            generatedAt: now
        )
    }
}

#if os(iOS)
import WidgetKit

/// Jediné místo, které obnovuje widgety. Volá se po každé změně dat.
enum WidgetBridge {
    /// Sdílené úložiště funguje jen s App Group v podpisovém profilu.
    static var isSharedStorageAvailable: Bool { AppGroup.containerURL != nil }

    static func lastSnapshotDate() -> Date? { WidgetData.snapshot()?.generatedAt }

    static func refresh(context: ModelContext, now: Date = .now) {
        WidgetData.make(now: now, context: context).store()
        WidgetCenter.shared.reloadAllTimelines()
    }
}
#endif
