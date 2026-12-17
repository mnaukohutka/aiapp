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
                        TimelineView(.periodic(from: .now, by: 20)) { context in
                            timeline(now: context.date)
                        }
                    }
                    .frame(maxWidth: 860)
                    .frame(maxWidth: .infinity)
                    .padding(.bottom, 28)
                }
                .scrollIndicators(.hidden)
            }
            .background(Color.osaBackground)
            .toolbar(.hidden, for: .navigationBar)
        }
        .sheet(item: $detailItem) { item in
            LessonDetailView(item: item, date: selectedDate)
        }
        .task {
            try? await Task.sleep(for: .seconds(1.6))
            withAnimation(reduceMotion ? nil : .smooth(duration: 0.45)) { showGreeting = false }
        }
    }

    // MARK: - Hlavička

    private var header: some View {
        ZStack {
            if showGreeting {
                GreetingView(date: selectedDate)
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
            DayTimeline(items: items, fill: fillState(now: now), onSelect: { detailItem = $0 })
                .padding(.leading, 14)
                .padding(.trailing, 20)
        }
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

    private var greeting: String {
        let hour = DayMath.calendar.component(.hour, from: .now)
        switch hour {
        case 5..<10: return "Dobré ráno"
        case 10..<18: return "Pěkný den"
        default: return "Dobrý večer"
        }
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(greeting)
                .font(.system(.largeTitle, design: .rounded, weight: .bold))
            Text("\(DayMath.weekdayLong(DayMath.weekday(of: date))) \(DayMath.dayNumber(date))")
                .font(.subheadline)
                .foregroundStyle(.secondary)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(.horizontal, 20)
        .padding(.top, 8)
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
