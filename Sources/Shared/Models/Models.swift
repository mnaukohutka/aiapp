import Foundation
import SwiftData

/// Předmět jako šablona. Z něj se předvyplňují nové hodiny v rozvrhu.
@Model
final class Subject {
    var uuid: UUID = UUID()
    var name: String
    var shortName: String
    var teacher: String
    var teacherShort: String
    var room: String
    var iconName: String
    var createdAt: Date

    init(
        name: String,
        shortName: String = "",
        teacher: String = "",
        teacherShort: String = "",
        room: String = "",
        iconName: String = "book.closed.fill",
        createdAt: Date = .now,
        uuid: UUID = UUID()
    ) {
        self.uuid = uuid
        self.name = name
        self.shortName = shortName
        self.teacher = teacher
        self.teacherShort = teacherShort
        self.room = room
        self.iconName = iconName
        self.createdAt = createdAt
    }
}

/// Čas zvonění jedné vyučovací hodiny.
@Model
final class BellTime {
    var uuid: UUID = UUID()
    var period: Int
    var startMinute: Int
    var endMinute: Int

    init(period: Int, startMinute: Int, endMinute: Int, uuid: UUID = UUID()) {
        self.uuid = uuid
        self.period = period
        self.startMinute = startMinute
        self.endMinute = endMinute
    }

    var slot: BellSlot {
        BellSlot(period: period, startMinute: startMinute, endMinute: endMinute)
    }
}

/// Jedna hodina stálého rozvrhu. Stejný předmět může mít v různé dny jinou učebnu.
@Model
final class TimetableEntry {
    var uuid: UUID = UUID()
    var subjectID: UUID?
    var weekday: Int
    var period: Int
    var subjectName: String
    var subjectShort: String
    var teacher: String
    var teacherShort: String
    var room: String
    var iconName: String
    var repeatWeeks: Int
    var anchorDate: Date
    var createdAt: Date

    init(
        weekday: Int,
        period: Int,
        subjectName: String,
        subjectShort: String = "",
        teacher: String = "",
        teacherShort: String = "",
        room: String = "",
        iconName: String = "book.closed.fill",
        repeatWeeks: Int = 1,
        anchorDate: Date = .now,
        createdAt: Date = .now,
        uuid: UUID = UUID(),
        subjectID: UUID? = nil
    ) {
        self.uuid = uuid
        self.subjectID = subjectID
        self.weekday = weekday
        self.period = period
        self.subjectName = subjectName
        self.subjectShort = subjectShort
        self.teacher = teacher
        self.teacherShort = teacherShort
        self.room = room
        self.iconName = iconName
        self.repeatWeeks = repeatWeeks
        self.anchorDate = anchorDate
        self.createdAt = createdAt
    }

    var planned: PlannedLesson {
        PlannedLesson(
            weekday: weekday,
            period: period,
            subjectName: subjectName,
            subjectShort: subjectShort,
            teacher: teacher,
            teacherShort: teacherShort,
            room: room,
            iconName: iconName,
            repeatWeeks: repeatWeeks,
            anchorDate: anchorDate,
            uuid: uuid,
            subjectID: subjectID
        )
    }
}

/// Suplování nebo odpadlá hodina pro konkrétní datum.
@Model
final class Substitution {
    var uuid: UUID = UUID()
    var subjectID: UUID?
    var date: Date
    var period: Int
    var subjectName: String
    var subjectShort: String
    var teacher: String
    var teacherShort: String
    var room: String
    var iconName: String
    var isCancelled: Bool
    var createdAt: Date

    init(
        date: Date,
        period: Int,
        subjectName: String,
        subjectShort: String = "",
        teacher: String = "",
        teacherShort: String = "",
        room: String = "",
        iconName: String = "book.closed.fill",
        isCancelled: Bool = false,
        createdAt: Date = .now,
        uuid: UUID = UUID(),
        subjectID: UUID? = nil
    ) {
        self.uuid = uuid
        self.subjectID = subjectID
        self.date = date
        self.period = period
        self.subjectName = subjectName
        self.subjectShort = subjectShort
        self.teacher = teacher
        self.teacherShort = teacherShort
        self.room = room
        self.iconName = iconName
        self.isCancelled = isCancelled
        self.createdAt = createdAt
    }

    var planned: PlannedSubstitution {
        PlannedSubstitution(
            date: date,
            period: period,
            subjectName: subjectName,
            subjectShort: subjectShort,
            teacher: teacher,
            teacherShort: teacherShort,
            room: room,
            iconName: iconName,
            isCancelled: isCancelled,
            uuid: uuid,
            subjectID: subjectID
        )
    }
}

/// Písemka navázaná na hodinu v rozvrhu.
@Model
final class Exam {
    var uuid: UUID = UUID()
    var subjectID: UUID?
    var subjectName: String
    var subjectShort: String
    var topic: String
    var date: Date
    var period: Int
    var createdAt: Date

    init(
        subjectName: String,
        subjectShort: String = "",
        topic: String = "",
        date: Date,
        period: Int,
        createdAt: Date = .now,
        uuid: UUID = UUID(),
        subjectID: UUID? = nil
    ) {
        self.uuid = uuid
        self.subjectID = subjectID
        self.subjectName = subjectName
        self.subjectShort = subjectShort
        self.topic = topic
        self.date = date
        self.period = period
        self.createdAt = createdAt
    }

    var planned: PlannedExam {
        PlannedExam(
            subjectName: subjectName,
            subjectShort: subjectShort,
            topic: topic,
            date: date,
            period: period,
            uuid: uuid,
            subjectID: subjectID
        )
    }
}

/// Domácí úkol s termínem.
@Model
final class Homework {
    var uuid: UUID = UUID()
    var subjectID: UUID?
    var subjectName: String
    var subjectShort: String
    var note: String
    var dueDate: Date
    var period: Int
    var isDone: Bool
    var createdAt: Date

    init(
        subjectName: String,
        subjectShort: String = "",
        note: String = "",
        dueDate: Date,
        period: Int,
        isDone: Bool = false,
        createdAt: Date = .now,
        uuid: UUID = UUID(),
        subjectID: UUID? = nil
    ) {
        self.uuid = uuid
        self.subjectID = subjectID
        self.subjectName = subjectName
        self.subjectShort = subjectShort
        self.note = note
        self.dueDate = dueDate
        self.period = period
        self.isDone = isDone
        self.createdAt = createdAt
    }

    var planned: PlannedHomework {
        PlannedHomework(
            subjectName: subjectName,
            subjectShort: subjectShort,
            note: note,
            dueDate: dueDate,
            period: period,
            isDone: isDone,
            uuid: uuid,
            subjectID: subjectID
        )
    }
}

/// Událost mimo běžnou výuku. Mění plánovač v osobní diář.
@Model
final class EventItem {
    var uuid: UUID = UUID()
    var title: String
    var date: Date
    var startMinute: Int
    var endMinute: Int
    var iconName: String
    var notes: String
    var repeatWeeks: Int
    /// 1 = každý den. Prázdné = denní opakování vypnuté.
    var repeatDays: Int?
    var createdAt: Date

    init(
        title: String,
        date: Date,
        startMinute: Int,
        endMinute: Int,
        iconName: String = "star.fill",
        notes: String = "",
        repeatWeeks: Int = 0,
        repeatDays: Int = 0,
        createdAt: Date = .now,
        uuid: UUID = UUID()
    ) {
        self.uuid = uuid
        self.title = title
        self.date = date
        self.startMinute = startMinute
        self.endMinute = endMinute
        self.iconName = iconName
        self.notes = notes
        self.repeatWeeks = repeatWeeks
        self.repeatDays = repeatDays == 0 ? nil : repeatDays
        self.createdAt = createdAt
    }

    var planned: PlannedEvent {
        PlannedEvent(
            title: title,
            date: date,
            startMinute: startMinute,
            endMinute: endMinute,
            iconName: iconName,
            notes: notes,
            repeatWeeks: repeatWeeks,
            repeatDays: repeatDays ?? 0,
            uuid: uuid
        )
    }
}

/// Volno nastavené v nastavení (prázdniny, ředitelské volno, svátek).
@Model
final class Holiday {
    var uuid: UUID = UUID()
    var name: String
    var startDate: Date
    var endDate: Date
    var iconName: String
    /// Volno dopočítané z bydliště. Smaže se při změně bydliště nebo vypnutí automatiky.
    var isGenerated: Bool = false

    init(
        name: String,
        startDate: Date,
        endDate: Date,
        iconName: String = "sun.max.fill",
        isGenerated: Bool = false,
        uuid: UUID = UUID()
    ) {
        self.uuid = uuid
        self.isGenerated = isGenerated
        self.name = name
        self.startDate = DayMath.startOfDay(startDate)
        self.endDate = DayMath.startOfDay(endDate)
        self.iconName = iconName
    }

    var range: HolidayRange {
        HolidayRange(
            id: "holiday-\(uuid.uuidString)",
            name: name,
            iconName: iconName,
            start: DayMath.startOfDay(startDate),
            end: DayMath.startOfDay(endDate)
        )
    }
}
