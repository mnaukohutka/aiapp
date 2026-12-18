import SwiftUI
import SwiftData

struct OverviewView: View {
    @Environment(SettingsStore.self) private var settings
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Query(sort: \BellTime.period) private var bells: [BellTime]
    @Query private var lessons: [TimetableEntry]
    @Query private var substitutions: [Substitution]
    @Query private var exams: [Exam]
    @Query private var homework: [Homework]
    @Query private var events: [EventItem]
    @Query(sort: \Holiday.startDate) private var holidays: [Holiday]

    @State private var selectedDate = DayMath.startOfDay(.now)
    @State private var showGreeting = true
    @State private var detailItem: DayItem?

    var body: some View {
        NavigationStack {
            VStack(spacing: 0) {
                header
                ScrollView {
                    VStack(spacing: 0) {
                        summaryRow
                        TimelineView(.periodic(from: .now, by: 30)) { context in
                            timeline(now: context.date)
                        }
                        .id(selectedDate)
                        .transition(.opacity.combined(with: .offset(y: 6)))
                    }
                    .frame(maxWidth: 860)
                    .frame(maxWidth: .infinity)
                    .padding(.bottom, 28)
                    .animation(.snappy(duration: 0.28), value: selectedDate)
                }
                .scrollIndicators(.hidden)
            }
            .background(AmbientBackground())
            .toolbar(.hidden, for: .navigationBar)
        }
        .sheet(item: $detailItem) { item in
            LessonDetailView(item: item, date: selectedDate)
        }
        .task {
            try? await Task.sleep(for: .seconds(3.2))
            withAnimation(reduceMotion ? nil : .smooth(duration: 0.45)) { showGreeting = false }
        }
    }

    // MARK: - Hlavička

    private var header: some View {
        ZStack {
            if showGreeting {
                GreetingView(
                    date: selectedDate,
                    title: greetingTitle,
                    note: greetingNote,
                    tint: Color(palette: settings.accent)
                )
                    .transition(.asymmetric(insertion: .opacity, removal: .opacity.combined(with: .move(edge: .top))))
            } else {
                DayStrip(
                    selectedDate: $selectedDate,
                    examDays: examDays,
                    homeworkDays: homeworkDays,
                    accent: Color(palette: settings.accent)
                )
                .transition(.asymmetric(insertion: .opacity.combined(with: .move(edge: .bottom)), removal: .opacity))
            }
        }
        .frame(height: 96)
        .clipped()
        .frame(maxWidth: 860)
        .frame(maxWidth: .infinity)
    }

    private var summaryRow: some View {
        HStack(spacing: 8) {
            Text(DayMath.weekdayLong(DayMath.weekday(of: selectedDate)))
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(.secondary)
            Text(DayMath.dayNumber(selectedDate))
                .font(.subheadline)
                .foregroundStyle(.tertiary)
            Spacer()
            if let holiday = selectedHoliday {
                Label(holiday.name, systemImage: holiday.iconName)
                    .labelStyle(.titleAndIcon)
                    .font(.caption.weight(.medium))
                    .foregroundStyle(.secondary)
                    .lineLimit(1)
            } else if !dayItems.isEmpty {
                Text("\(dayItems.filter { $0.kind == .lesson }.count) hodin")
                    .font(.caption.weight(.medium))
                    .foregroundStyle(.secondary)
            }
        }
        .padding(.horizontal, 20)
        .padding(.top, 6)
        .padding(.bottom, 10)
    }

    @ViewBuilder
    private func timeline(now: Date) -> some View {
        let items = dayItems
        if items.isEmpty {
            EmptyDayView(date: selectedDate, holiday: selectedHoliday)
                .padding(.top, 48)
                .padding(.horizontal, 20)
        } else {
            VStack(spacing: 0) {
                DayTimeline(items: items, fill: fillState(now: now), onSelect: { detailItem = $0 })
                freedomFooter(now: now)
            }
            .padding(.leading, 14)
            .padding(.trailing, 20)
        }
    }

    /// Pozdrav, který reaguje na to, co dneska skutečně je.
    private var greetingTitle: String {
        if selectedHoliday != nil { return "Volno" }
        let lessons = dayItems.filter { $0.kind == .lesson && !$0.isCancelled }.count
        let examsToday = dayItems.filter { $0.hasExam }.count
        let hour = DayMath.calendar.component(.hour, from: .now)

        if lessons == 0 { return "Dneska čistý štít" }
        if examsToday > 0 {
            return examsToday == 1 ? "Dnes jedna písemka" : "Dnes \(examsToday) písemky"
        }
        if DayMath.weekday(of: selectedDate) == 5, hour >= 12 { return "Ještě kousek a je víkend" }
        switch hour {
        case 5..<10: return "Dobré ráno"
        case 10..<18: return "Pěkný den"
        default: return "Dobrý večer"
        }
    }

    private var greetingNote: String? {
        if let holiday = selectedHoliday { return holiday.name }
        let examsToday = dayItems.filter { $0.hasExam }.count
        let openToday = homework.filter {
            !$0.isDone && DayMath.isSameDay($0.dueDate, selectedDate)
        }.count
        var parts: [String] = []
        if examsToday > 0 { parts.append(examsToday == 1 ? "1 písemka" : "\(examsToday) písemky") }
        if openToday > 0 { parts.append(openToday == 1 ? "1 úkol" : "\(openToday) úkoly") }
        if parts.isEmpty {
            let lessons = dayItems.filter { $0.kind == .lesson }.count
            if lessons > 0 { parts.append("\(lessons) hodin") }
        }
        return parts.isEmpty ? nil : parts.joined(separator: " · ")
    }

    /// Kolik zbývá do konce školy, v pátek do víkendu.
    @ViewBuilder
    private func freedomFooter(now: Date) -> some View {
        let lastEnd = dayItems
            .filter { $0.kind == .lesson && !$0.isCancelled }
            .map(\.endMinute)
            .max()

        if DayMath.isSameDay(selectedDate, .now), let lastEnd {
            let remaining = lastEnd - DayMath.minutesSinceMidnight(now)
            if remaining > 0 {
                footerLabel(
                    text: "Do \(DayMath.weekday(of: selectedDate) == 5 ? "víkendu" : "konce školy") \(remainingText(remaining))",
                    icon: "flag.checkered",
                    tint: Color(palette: settings.accent)
                )
            } else if DayMath.weekday(of: selectedDate) == 5 {
                footerLabel(text: "Víkend je tady", icon: "party.popper.fill", tint: .osaHomework)
            }
        }
    }

    private func footerLabel(text: String, icon: String, tint: Color) -> some View {
        HStack(spacing: 8) {
            Image(systemName: icon)
                .font(.caption.weight(.semibold))
                .foregroundStyle(tint)
            Text(text)
                .font(.caption.weight(.medium))
                .foregroundStyle(.secondary)
            Spacer(minLength: 0)
        }
        .padding(.top, 14)
        .accessibilityElement(children: .combine)
    }

    private func remainingText(_ minutes: Int) -> String {
        let hours = minutes / 60
        let rest = minutes % 60
        if hours == 0 { return "\(rest) min" }
        return rest == 0 ? "\(hours) h" : "\(hours) h \(rest) min"
    }

    // MARK: - Data

    private var bellSlots: [BellSlot] { bells.map(\.slot) }
    private var plannedLessons: [PlannedLesson] { lessons.map(\.planned) }
    private var plannedSubstitutions: [PlannedSubstitution] { substitutions.map(\.planned) }
    private var plannedExams: [PlannedExam] { exams.map(\.planned) }
    private var plannedHomework: [PlannedHomework] { homework.map(\.planned) }
    private var plannedEvents: [PlannedEvent] { events.map(\.planned) }

    private var dayItems: [DayItem] {
        DayPlanner.items(
            for: selectedDate,
            bells: bellSlots,
            lessons: plannedLessons,
            substitutions: plannedSubstitutions,
            exams: plannedExams,
            homework: plannedHomework,
            events: plannedEvents,
            useShortNames: settings.useShortNames,
            holiday: selectedHoliday
        )
    }

    private var selectedHoliday: HolidayRange? {
        HolidayCalendar.range(on: selectedDate, in: holidays.map(\.range))
    }

    private var examDays: Set<Date> {
        Set(exams.map { DayMath.startOfDay($0.date) })
    }

    private var homeworkDays: Set<Date> {
        Set(homework.filter { !$0.isDone }.map { DayMath.startOfDay($0.dueDate) })
    }

    private func fillState(now: Date) -> DayFill {
        let today = DayMath.startOfDay(.now)
        if selectedDate < today { return .all }
        if selectedDate > today { return .none }
        return .minute(DayMath.minutesSinceMidnight(now))
    }
}

struct GreetingView: View {
    let date: Date
    var title: String? = nil
    var note: String? = nil
    var tint: Color = .accentColor

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var appeared = false

    private var greeting: String {
        guard let title else {
            let hour = DayMath.calendar.component(.hour, from: .now)
            switch hour {
            case 5..<10: return "Dobré ráno"
            case 10..<18: return "Pěkný den"
            default: return "Dobrý večer"
            }
        }
        return title
    }

    private var iconName: String {
        if note != nil, title == "Volno" { return "party.popper.fill" }
        if title?.contains("písemk") == true { return "exclamationmark.circle.fill" }
        if title == "Dneska čistý štít" { return "sparkles" }
        let hour = DayMath.calendar.component(.hour, from: .now)
        switch hour {
        case 5..<10: return "sunrise.fill"
        case 10..<18: return "sun.max.fill"
        default: return "moon.stars.fill"
        }
    }

    var body: some View {
        HStack(spacing: 14) {
            Image(systemName: iconName)
                .font(.system(size: 23, weight: .semibold))
                .foregroundStyle(tint)
                .frame(width: 48, height: 48)
                .background(tint.opacity(0.14), in: .circle)
                .symbolEffect(.pulse, options: .repeating, isActive: !reduceMotion)
                .scaleEffect(appeared ? 1 : 0.8)
                .opacity(appeared ? 1 : 0)

            VStack(alignment: .leading, spacing: 3) {
                Text(greeting)
                    .font(.system(.largeTitle, design: .rounded, weight: .bold))
                    .lineLimit(1)
                    .minimumScaleFactor(0.6)
                HStack(spacing: 6) {
                    Text("\(DayMath.weekdayLong(DayMath.weekday(of: date))) \(DayMath.dayNumber(date))")
                    if let note {
                        Text("·")
                        Text(note)
                            .foregroundStyle(Color.secondary.opacity(0.9))
                    }
                }
                .font(.subheadline)
                .foregroundStyle(.secondary)
                .lineLimit(1)
            }
            .offset(y: appeared ? 0 : 6)
            .opacity(appeared ? 1 : 0)

            Spacer(minLength: 0)
        }
        .padding(.horizontal, 20)
        .padding(.top, 4)
        .onAppear {
            guard !reduceMotion else {
                appeared = true
                return
            }
            withAnimation(.snappy(duration: 0.5)) { appeared = true }
        }
    }
}

struct EmptyDayView: View {
    let date: Date
    var holiday: HolidayRange? = nil

    private var title: String {
        if let holiday { return holiday.name }
        return DayMath.isSameDay(date, .now) ? "Dnes nic v plánu" : "Volný den"
    }

    var body: some View {
        VStack(spacing: 10) {
            Image(systemName: holiday?.iconName ?? "cup.and.saucer.fill")
                .font(.system(.largeTitle, weight: .regular))
                .foregroundStyle(.tertiary)
            Text(title)
                .font(.headline)
            Text(holiday == nil ? "Žádné hodiny ani události. Užij si volno." : "Prázdniny. Žádné hodiny ani úkoly.")
                .font(.subheadline)
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 40)
    }
}
