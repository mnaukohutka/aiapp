import SwiftUI
import SwiftData
import UIKit

struct OverviewView: View {
    @Environment(SettingsStore.self) private var settings
    @Environment(SelectionContext.self) private var selectionContext
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.horizontalSizeClass) private var horizontalSizeClass
    @Environment(\.verticalSizeClass) private var verticalSizeClass
    @Environment(\.scenePhase) private var scenePhase
    @Query(sort: \BellTime.period) private var bells: [BellTime]
    @Query private var subjects: [Subject]
    @Query private var lessons: [TimetableEntry]
    @Query private var substitutions: [Substitution]
    @Query private var exams: [Exam]
    @Query private var homework: [Homework]
    @Query private var events: [EventItem]
    @Query(sort: \Holiday.startDate) private var holidays: [Holiday]

    @State private var selectedDate = DayMath.startOfDay(.now)
    @State private var lastKnownToday = DayMath.startOfDay(.now)
    @State private var suppressNextDateCollapse = false
    @State private var detailItem: DayItem?
    @State private var selectedItemID: String?
    @AppStorage("osa.greeting.lastShownDay") private var lastGreetingDay = ""
    @State private var greetingExpanded: Bool
    @State private var greetingTask: Task<Void, Never>?

    init() {
        let key = String(Int(DayMath.startOfDay(.now).timeIntervalSince1970))
        let alreadyShown = UserDefaults.standard.string(forKey: "osa.greeting.lastShownDay") == key
        _greetingExpanded = State(initialValue: !alreadyShown)
    }

    var body: some View {
        NavigationStack {
            GeometryReader { proxy in
                let wide = horizontalSizeClass == .regular
                    && verticalSizeClass == .regular
                    && proxy.size.width >= 900
                    && proxy.size.width > proxy.size.height
                VStack(spacing: 0) {
                    header
                    if wide {
                        HStack(alignment: .top, spacing: 0) {
                            ScrollView {
                                timelineColumn(maxWidth: 640, wide: true)
                            }
                            .scrollIndicators(.hidden)
                            .simultaneousGesture(dismissGreetingGesture)

                            Divider()
                                .opacity(0.4)

                            Group {
                                if selectedDayItem == nil {
                                    ScrollView {
                                        sidebar
                                    }
                                    .scrollIndicators(.hidden)
                                } else {
                                    sidebar
                                }
                            }
                            .frame(width: min(420, proxy.size.width * 0.38))
                        }
                        .frame(maxWidth: 1100, maxHeight: .infinity)
                    } else {
                        ScrollView {
                            timelineColumn(maxWidth: 860, wide: false)
                        }
                        .scrollIndicators(.hidden)
                        .simultaneousGesture(dismissGreetingGesture)
                    }
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                .background(AmbientBackground())
                .simultaneousGesture(TapGesture().onEnded { collapseGreeting() })
                .toolbar(.hidden, for: .navigationBar)
            }
        }
        .sheet(item: $detailItem) { item in
            LessonDetailView(item: item, date: selectedDate, colors: subjectColors)
        }
        .onAppear {
            refreshTodayIfNeeded()
            prepareGreeting()
        }
        .onDisappear {
            greetingTask?.cancel()
            if greetingExpanded { lastGreetingDay = todayKey }
            selectionContext.clear()
        }
        .onChange(of: selectedDate) { _, _ in
            selectedItemID = nil
            detailItem = nil
            selectionContext.clear()
            if suppressNextDateCollapse {
                suppressNextDateCollapse = false
                prepareGreeting()
            } else {
                collapseGreeting()
            }
        }
        .onChange(of: scenePhase) { _, phase in
            guard phase == .active else { return }
            refreshTodayIfNeeded()
        }
        .task {
            while !Task.isCancelled {
                try? await Task.sleep(for: .seconds(60))
                guard !Task.isCancelled else { return }
                refreshTodayIfNeeded()
            }
        }
    }

    private var dismissGreetingGesture: some Gesture {
        DragGesture(minimumDistance: 12)
            .onChanged { _ in collapseGreeting() }
    }

    private var todayKey: String {
        String(Int(DayMath.startOfDay(.now).timeIntervalSince1970))
    }

    private func refreshTodayIfNeeded() {
        let today = DayMath.startOfDay(.now)
        guard today != lastKnownToday else { return }
        let wasFollowingToday = DayMath.isSameDay(selectedDate, lastKnownToday)
        lastKnownToday = today
        guard wasFollowingToday else { return }
        suppressNextDateCollapse = true
        selectedDate = today
    }

    private func prepareGreeting() {
        guard !UIAccessibility.isVoiceOverRunning else {
            greetingExpanded = true
            return
        }
        guard lastGreetingDay != todayKey else {
            greetingExpanded = false
            return
        }
        greetingExpanded = true
        greetingTask?.cancel()
        greetingTask = Task { @MainActor in
            try? await Task.sleep(for: .seconds(7))
            guard !Task.isCancelled, !UIAccessibility.isVoiceOverRunning else { return }
            collapseGreeting()
        }
    }

    private func collapseGreeting() {
        guard !UIAccessibility.isVoiceOverRunning else { return }
        lastGreetingDay = todayKey
        guard greetingExpanded else { return }
        greetingTask?.cancel()
        withAnimation(reduceMotion ? .easeOut(duration: 0.2) : .easeInOut(duration: 0.3)) {
            greetingExpanded = false
        }
    }

    private func timelineColumn(maxWidth: CGFloat, wide: Bool) -> some View {
        VStack(spacing: 0) {
            summaryRow
            TimelineView(.animation(
                minimumInterval: 60,
                paused: !DayMath.isSameDay(selectedDate, .now)
            )) { context in
                timeline(now: context.date, wide: wide)
            }
        }
        .frame(maxWidth: maxWidth)
        .frame(maxWidth: .infinity)
        .padding(.bottom, 28)
    }

    // MARK: - Hlavička

    private var header: some View {
        VStack(spacing: 0) {
            if greetingExpanded {
                GreetingView(
                    date: selectedDate,
                    title: greetingTitle,
                    note: greetingNote,
                    tint: Color(palette: settings.accent)
                )
                .transition(reduceMotion ? .opacity : .move(edge: .top).combined(with: .opacity))
            } else {
                compactHeader
                    .transition(.opacity)
            }
            DayStrip(
                selectedDate: $selectedDate,
                examDays: examDays,
                homeworkDays: homeworkDays,
                accent: Color(palette: settings.accent)
            )
            .frame(minHeight: 96)
        }
        .frame(maxWidth: 860)
        .frame(maxWidth: .infinity)
        .clipped()
    }

    private var compactHeader: some View {
        HStack(alignment: .firstTextBaseline, spacing: 8) {
            Text("\(DayMath.weekdayLong(DayMath.weekday(of: selectedDate))) \(DayMath.dayNumber(selectedDate))")
                .font(.subheadline.weight(.semibold))
                .lineLimit(1)
            Text(daySummary.status)
                .font(.caption)
                .foregroundStyle(.secondary)
                .lineLimit(1)
                .minimumScaleFactor(0.8)
            Spacer(minLength: 0)
        }
        .padding(.horizontal, 20)
        .padding(.top, 4)
        .accessibilityElement(children: .combine)
    }

    private var daySummary: DaySummary {
        DaySummary(
            date: selectedDate,
            lessonCount: dayItems.filter {
                $0.kind == .lesson && !$0.isConflict && !$0.isCancelled
            }.count,
            examCount: exams.filter { DayMath.isSameDay($0.date, selectedDate) }.count,
            homeworkCount: homework.filter {
                !$0.isDone && DayMath.isSameDay($0.dueDate, selectedDate)
            }.count,
            eventCount: dayItems.filter { $0.kind == .event }.count,
            holidayName: selectedHoliday?.name
        )
    }

    private var greetingTitle: String {
        if selectedHoliday != nil { return "Volno" }
        guard daySummary.hasContent else {
            return DayMath.isSameDay(selectedDate, .now) ? "Dneska čistý štít" : "Volný den"
        }
        let hour = DayMath.calendar.component(.hour, from: .now)
        if DayMath.isSameDay(selectedDate, .now),
           DayMath.weekday(of: selectedDate) == 5,
           hour >= 12 {
            return "Páteční odpoledne"
        }
        switch hour {
        case 5..<10: return "Dobré ráno"
        case 10..<18: return "Pěkný den"
        default: return "Dobrý večer"
        }
    }

    private var greetingNote: String? {
        daySummary.line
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
            } else {
                Text(dayStatusText)
                    .font(.caption.weight(.medium))
                    .foregroundStyle(.secondary)
            }
        }
        .padding(.horizontal, 20)
        .padding(.top, 6)
        .padding(.bottom, 10)
    }

    @ViewBuilder
    private func timeline(now: Date, wide: Bool) -> some View {
        let items = dayItems
        if items.isEmpty {
            EmptyDayView(date: selectedDate, holiday: selectedHoliday)
                .padding(.top, 48)
                .padding(.horizontal, 20)
        } else {
            VStack(spacing: 0) {
                DayTimeline(
                    items: items,
                    fill: fillState(now: now),
                    colors: subjectColors,
                    selectedID: wide ? selectedItemID : nil,
                    onSelect: { item in
                        if wide {
                            let isSame = selectedItemID == item.id
                            withAnimation(reduceMotion ? nil : .snappy(duration: 0.3)) {
                                selectedItemID = isSame ? nil : item.id
                            }
                            if isSame {
                                selectionContext.clear()
                            } else {
                                selectionContext.select(item, date: selectedDate)
                            }
                        } else {
                            detailItem = item
                        }
                    }
                )
                freedomFooter(now: now)
            }
            .padding(.leading, 14)
            .padding(.trailing, 20)
        }
    }

    // MARK: - iPad sidebar

    private var subjectColors: [String: PaletteColor] {
        Palette.contrastingColors(for: subjects.map(\.name))
    }

    private var selectedDayItem: DayItem? {
        guard let selectedItemID else { return nil }
        return dayItems.first { $0.id == selectedItemID }
    }

    @ViewBuilder
    private var sidebar: some View {
        if let item = selectedDayItem {
            LessonDetailView(
                item: item,
                date: selectedDate,
                colors: subjectColors,
                isInline: true,
                onClose: {
                    selectedItemID = nil
                    selectionContext.clear()
                }
            )
            .id(item.id)
            .frame(maxWidth: 420)
            .frame(maxWidth: .infinity)
        } else {
            VStack(alignment: .leading, spacing: 18) {
                selectionHint
                upcomingCard
            }
            .frame(maxWidth: 420)
            .frame(maxWidth: .infinity)
            .padding(.horizontal, 20)
            .padding(.top, 10)
            .padding(.bottom, 28)
        }
    }

    private var selectionHint: some View {
        VStack(alignment: .leading, spacing: 8) {
            Label("Vybraná hodina", systemImage: "hand.tap")
                .font(.headline)
            Text("Klepni na hodinu v ose a tady se ukáže její detail.")
                .font(.subheadline)
                .foregroundStyle(.secondary)
        }
        .padding(16)
        .frame(maxWidth: .infinity, alignment: .leading)
        .osaCard()
    }

    private var upcomingCard: some View {
        let visible = Array(upcomingTasks.prefix(6))
        return VStack(alignment: .leading, spacing: 12) {
            HStack {
                Text("Písemky a úkoly")
                    .font(.headline)
                Spacer()
                if !upcomingTasks.isEmpty {
                    Text("\(upcomingTasks.count)")
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(.secondary)
                }
            }

            if upcomingTasks.isEmpty {
                HStack(spacing: 8) {
                    Image(systemName: "checkmark.circle.fill")
                        .foregroundStyle(Color.osaToday)
                    Text("Na nejbližší dny nic nečeká.")
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                }
                .padding(.vertical, 4)
            } else {
                ForEach(Array(visible.enumerated()), id: \.element.id) { index, task in
                    upcomingRow(task)
                    if index < visible.count - 1 {
                        Divider().opacity(0.5)
                    }
                }
                if upcomingTasks.count > visible.count {
                    Text("a další \(upcomingTasks.count - visible.count)…")
                        .font(.caption)
                        .foregroundStyle(.tertiary)
                }
            }
        }
        .padding(16)
        .frame(maxWidth: .infinity, alignment: .leading)
        .osaCard()
    }

    private func upcomingRow(_ task: SidebarTask) -> some View {
        HStack(spacing: 10) {
            Image(systemName: task.kind == .exam ? "exclamationmark.circle.fill" : "clock.fill")
                .font(.system(size: 14, weight: .semibold))
                .foregroundStyle(task.kind == .exam ? Color.osaExam : Color.osaHomework)
                .frame(width: 30, height: 30)
                .background(Color.osaFill, in: .circle)

            VStack(alignment: .leading, spacing: 2) {
                Text(task.subjectName)
                    .font(.subheadline.weight(.semibold))
                    .lineLimit(1)
                Text(task.detail)
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .lineLimit(1)
            }

            Spacer(minLength: 6)

            VStack(alignment: .trailing, spacing: 2) {
                Text(DayMath.relativeLabel(for: task.date))
                    .font(.caption.weight(.medium))
                Text(periodLabel(task.period))
                    .font(.caption2.monospacedDigit())
                    .foregroundStyle(.tertiary)
            }
        }
        .padding(.vertical, 2)
    }

    private func periodLabel(_ period: Int) -> String {
        if let bell = bells.first(where: { $0.period == period }) {
            return DayMath.timeString(bell.startMinute)
        }
        return "\(period). hodina"
    }

    private struct SidebarTask: Identifiable {
        enum Kind: String {
            case exam
            case homework
        }

        let id: String
        let kind: Kind
        let subjectName: String
        let detail: String
        let date: Date
        let period: Int
    }

    private var upcomingTasks: [SidebarTask] {
        let start = DayMath.startOfDay(selectedDate)
        guard let end = DayMath.calendar.date(byAdding: .day, value: 8, to: start) else { return [] }

        var tasks: [SidebarTask] = []
        for exam in exams where exam.date >= start && exam.date < end {
            tasks.append(SidebarTask(
                id: "exam-\(exam.uuid.uuidString)",
                kind: .exam,
                subjectName: exam.subjectName,
                detail: exam.topic.isEmpty ? "Písemka" : exam.topic,
                date: exam.date,
                period: exam.period
            ))
        }
        for item in homework where !item.isDone && item.dueDate >= start && item.dueDate < end {
            tasks.append(SidebarTask(
                id: "homework-\(item.uuid.uuidString)",
                kind: .homework,
                subjectName: item.subjectName,
                detail: item.note.isEmpty ? "Domácí úkol" : item.note,
                date: item.dueDate,
                period: item.period
            ))
        }

        return tasks.sorted { lhs, rhs in
            if !DayMath.isSameDay(lhs.date, rhs.date) { return lhs.date < rhs.date }
            if lhs.kind != rhs.kind { return lhs.kind == .exam }
            return lhs.period < rhs.period
        }
    }

    /// Kolik zbývá do konce školy, v pátek do víkendu.
    @ViewBuilder
    private func freedomFooter(now: Date) -> some View {
        let lastEnd = dayItems
            .filter { $0.kind == .lesson && !$0.isCancelled && !$0.isConflict }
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

    private var dayStatusText: String {
        daySummary.status
    }

    private var selectedHoliday: HolidayRange? {
        HolidayCalendar.range(on: selectedDate, in: holidays.map(\.range))
    }

    private var examDays: Set<Date> {
        let ranges = holidays.map(\.range)
        return Set(exams.filter {
            HolidayCalendar.range(on: $0.date, in: ranges) == nil
        }.map { DayMath.startOfDay($0.date) })
    }

    private var homeworkDays: Set<Date> {
        let ranges = holidays.map(\.range)
        return Set(homework.filter {
            !$0.isDone && HolidayCalendar.range(on: $0.dueDate, in: ranges) == nil
        }.map { DayMath.startOfDay($0.dueDate) })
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
        if note?.contains("písemk") == true { return "exclamationmark.circle.fill" }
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
                Text(note ?? "\(DayMath.weekdayLong(DayMath.weekday(of: date))) \(DayMath.dayNumber(date))")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                    .lineLimit(1)
                    .minimumScaleFactor(0.8)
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

    private enum AddKind: String, Identifiable {
        case exam, homework, event
        var id: String { rawValue }
    }

    @State private var adding: AddKind?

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

            Menu {
                Button("Písemka", systemImage: "exclamationmark.circle") { adding = .exam }
                Button("Úkol", systemImage: "clock") { adding = .homework }
                Button("Událost", systemImage: "star") { adding = .event }
            } label: {
                Label("Přidat", systemImage: "plus")
            }
            .buttonStyle(.borderedProminent)
            .padding(.top, 6)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 40)
        .sheet(item: $adding) { kind in
            switch kind {
            case .exam: ExamForm(prefillDate: date)
            case .homework: HomeworkForm(prefillDate: date)
            case .event: EventForm(prefillDate: date)
            }
        }
    }
}
