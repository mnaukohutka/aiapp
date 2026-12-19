import SwiftUI
import SwiftData

/// Detail předmětu na jeden den: místnost, učitel a písemky i úkoly k dané hodině.
struct LessonDetailView: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(\.modelContext) private var context
    @Environment(SettingsStore.self) private var settings
    @Query private var exams: [Exam]
    @Query private var homework: [Homework]
    @Query private var substitutions: [Substitution]
    @Query private var events: [EventItem]
    @Query(sort: \BellTime.period) private var bells: [BellTime]

    let item: DayItem
    let date: Date
    var colors: [String: PaletteColor] = [:]

    @State private var sheet: DetailSheet?

    private enum DetailSheet: Identifiable {
        case newExam
        case newHomework
        case substitution
        case editExam(Exam)
        case editEvent(EventItem)
        case focusUnavailable
        #if FOCUS_MODE
        case focusExam(Exam)
        case focusHomework(Homework)
        #endif

        var id: String {
            switch self {
            case .newExam: return "new-exam"
            case .substitution: return "substitution"
            case .newHomework: return "new-homework"
            case .editExam(let exam): return "edit-\(String(describing: exam.persistentModelID))"
            case .editEvent(let event): return "event-\(String(describing: event.persistentModelID))"
            case .focusUnavailable: return "focus-unavailable"
            #if FOCUS_MODE
            case .focusExam(let exam): return "focus-\(String(describing: exam.persistentModelID))"
            case .focusHomework(let task): return "focus-\(String(describing: task.persistentModelID))"
            #endif
            }
        }
    }

    private var color: Color {
        if let palette = colors[Palette.normalized(item.colorName)] {
            return Color(palette: palette)
        }
        return Color.osa(item.colorName)
    }

    private var dayExams: [Exam] {
        let normalized = Palette.normalized(item.colorName)
        return exams
            .filter { DayMath.isSameDay($0.date, date) && Palette.normalized($0.subjectName) == normalized }
            .sorted { $0.period < $1.period }
    }

    private var dayHomework: [Homework] {
        let normalized = Palette.normalized(item.colorName)
        return homework
            .filter { DayMath.isSameDay($0.dueDate, date) && Palette.normalized($0.subjectName) == normalized }
            .sorted { $0.period < $1.period }
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 18) {
                    header
                    if item.kind == .lesson, item.period != nil, !item.isConflict {
                        substitutionButton
                    }
                    if item.kind == .event {
                        eventSection
                    } else {
                        examSection
                        homeworkSection
                        if item.isSubstitution {
                            substitutionSection
                        }
                    }
                }
                .padding(20)
                .frame(maxWidth: 620)
                .frame(maxWidth: .infinity)
            }
            .background(Color.osaBackground)
            .navigationTitle(item.title)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Hotovo") { dismiss() }
                }
            }
        }
        .sheet(item: $sheet) { sheet in
            switch sheet {
            case .newExam:
                ExamForm(
                    prefillSubject: item.colorName,
                    prefillDate: date,
                    prefillPeriod: item.period
                )
            case .newHomework:
                HomeworkForm(
                    prefillSubject: item.colorName,
                    prefillDate: date,
                    prefillPeriod: item.period
                )
            case .editExam(let exam):
                ExamForm(exam: exam)
            case .editEvent(let event):
                EventForm(event: event)
            case .focusUnavailable:
                FocusUnavailableSheet()
            #if FOCUS_MODE
            case .focusExam(let exam):
                FocusSessionSheet(
                    kind: .study,
                    title: exam.topic.isEmpty ? exam.subjectName : exam.topic,
                    settings: settings
                )
            case .focusHomework(let task):
                FocusSessionSheet(
                    kind: .focus,
                    title: task.note.isEmpty ? task.subjectName : task.note,
                    settings: settings
                )
            #endif
            case .substitution:
                SubstitutionForm(
                    prefillDate: date,
                    prefillPeriod: item.period,
                    prefillSubject: item.colorName
                )
            }
        }
    }

    private var substitutionButton: some View {
        Button {
            sheet = .substitution
        } label: {
            HStack(spacing: 10) {
                Image(systemName: "person.fill")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                Text(matchingSubstitution == nil ? "Nastavit suplování" : "Upravit suplování")
                    .font(.subheadline.weight(.medium))
                    .foregroundStyle(.primary)
                Spacer(minLength: 0)
                Image(systemName: "chevron.right")
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(.tertiary)
            }
            .padding(14)
            .frame(maxWidth: .infinity, alignment: .leading)
            .osaCard()
        }
        .buttonStyle(.plain)
    }

    private var header: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(spacing: 12) {
                Image(systemName: item.iconName)
                    .font(.system(size: 22, weight: .semibold))
                    .foregroundStyle(color)
                    .frame(width: 46, height: 46)
                    .background(color.opacity(0.15), in: .circle)

                VStack(alignment: .leading, spacing: 3) {
                    Text(item.title)
                        .font(.title3.weight(.semibold))
                    Text("\(DayMath.timeString(item.startMinute))–\(DayMath.timeString(item.endMinute))")
                        .font(.subheadline.monospacedDigit())
                        .foregroundStyle(.secondary)
                }
                Spacer(minLength: 0)
            }

            if !item.subtitle.isEmpty {
                Label(item.subtitle, systemImage: "person.2.fill")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
            }

            HStack(spacing: 6) {
                if let period = item.period {
                    let lastPeriod = period + max(1, item.lessonCount) - 1
                    chip(
                        lastPeriod > period ? "\(period).–\(lastPeriod). hodina" : "\(period). hodina",
                        icon: "clock"
                    )
                }
                if item.isSubstitution {
                    chip("Suplování", icon: "person.fill")
                }
                if item.isCancelled {
                    chip("Odpadá", icon: "xmark.circle")
                }
                if let holiday = holidayName {
                    chip(holiday, icon: "sun.max.fill")
                }
            }
        }
        .padding(16)
        .frame(maxWidth: .infinity, alignment: .leading)
        .osaCard()
    }

    /// Suplování, které k této hodině patří.
    private var matchingSubstitution: Substitution? {
        guard !item.isConflict, let period = item.period else { return nil }
        return substitutions.first {
            DayMath.isSameDay($0.date, date) && $0.period == period
        }
    }

    /// Událost, která na ose odpovídá tomuto prvku.
    private var matchingEvent: EventItem? {
        guard let sourceID = item.sourceID else { return nil }
        return events.first { $0.uuid == sourceID }
    }

    private var eventSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Událost")
                .font(.headline)

            if let event = matchingEvent {
                if !event.notes.isEmpty {
                    Text(event.notes)
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                }
                HStack(spacing: 10) {
                    Button {
                        sheet = .editEvent(event)
                    } label: {
                        Label("Upravit", systemImage: "pencil")
                            .font(.subheadline.weight(.medium))
                    }
                    .buttonStyle(.bordered)

                    Button(role: .destructive) {
                        delete(event)
                    } label: {
                        Label("Smazat", systemImage: "trash")
                            .font(.subheadline.weight(.medium))
                    }
                    .buttonStyle(.bordered)
                }
            } else {
                Text("Událost už v kalendáři není.")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
            }
        }
        .padding(16)
        .frame(maxWidth: .infinity, alignment: .leading)
        .osaCard()
    }

    private var substitutionSection: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("Suplování")
                .font(.headline)
            Button(role: .destructive) {
                cancelSubstitution()
            } label: {
                Label("Zrušit suplování", systemImage: "arrow.uturn.backward")
                    .font(.subheadline.weight(.medium))
            }
            .buttonStyle(.bordered)
            Text("Hodina se vrátí k původnímu rozvrhu.")
                .font(.caption)
                .foregroundStyle(.secondary)
        }
        .padding(16)
        .frame(maxWidth: .infinity, alignment: .leading)
        .osaCard()
    }

    private func cancelSubstitution() {
        guard let substitution = matchingSubstitution else { return }
        context.delete(substitution)
        guard FormSave.saveReporting(context) else { return }
        Haptics.success()
        dismiss()
    }

    private func delete(_ event: EventItem) {
        context.delete(event)
        guard FormSave.saveReporting(context) else { return }
        Haptics.impact(.medium)
        dismiss()
    }

    private var holidayName: String? {
        do {
            let holidays = try context.fetch(FetchDescriptor<Holiday>())
            return HolidayCalendar.range(on: date, in: holidays.map(\.range))?.name
        } catch {
            StoreHealth.shared.report(
                title: "Prázdniny se nepodařilo načíst",
                message: error.localizedDescription
            )
            return nil
        }
    }

    private func chip(_ text: String, icon: String) -> some View {
        Label(text, systemImage: icon)
            .font(.caption.weight(.medium))
            .padding(.horizontal, 10)
            .padding(.vertical, 5)
            .background(Color.osaFill, in: .capsule)
    }

    private var examSection: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                Text("Písemky")
                    .font(.headline)
                Spacer()
                Button {
                    sheet = .newExam
                } label: {
                    Label("Přidat", systemImage: "plus")
                        .font(.subheadline.weight(.medium))
                }
            }

            if dayExams.isEmpty {
                Text("Na tento den není naplánovaná žádná písemka.")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
            } else {
                ForEach(dayExams) { exam in
                    HStack(spacing: 8) {
                        Button {
                            sheet = .editExam(exam)
                        } label: {
                            HStack(spacing: 10) {
                                Image(systemName: "exclamationmark.circle.fill")
                                    .foregroundStyle(Color.osaExam)
                                VStack(alignment: .leading, spacing: 2) {
                                    Text(exam.topic.isEmpty ? "Písemka" : exam.topic)
                                        .font(.subheadline.weight(.medium))
                                        .foregroundStyle(.primary)
                                        .lineLimit(2)
                                    Text(timeLabel(for: exam.period))
                                        .font(.caption)
                                        .foregroundStyle(.secondary)
                                }
                                Spacer(minLength: 0)
                                Image(systemName: "chevron.right")
                                    .font(.caption.weight(.semibold))
                                    .foregroundStyle(.tertiary)
                            }
                        }
                        .buttonStyle(.plain)

                        #if FOCUS_MODE
                        Button {
                            sheet = .focusExam(exam)
                        } label: {
                            Image(systemName: "brain.head.profile")
                                .font(.title3)
                                .foregroundStyle(Color.accentColor)
                                .padding(8)
                        }
                        .buttonStyle(.plain)
                        .accessibilityLabel("Spustit režim učení")
                        #else
                        Button {
                            sheet = .focusUnavailable
                        } label: {
                            Image(systemName: "brain.head.profile")
                                .font(.title3)
                                .foregroundStyle(Color.secondary)
                                .padding(8)
                        }
                        .buttonStyle(.plain)
                        .accessibilityLabel("Režim učení není v této verzi")
                        #endif
                    }
                    .padding(12)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .osaCard(cornerRadius: 14)
                }
            }
        }
    }

    private var homeworkSection: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                Text("Domácí úkoly")
                    .font(.headline)
                Spacer()
                Button {
                    sheet = .newHomework
                } label: {
                    Label("Přidat", systemImage: "plus")
                        .font(.subheadline.weight(.medium))
                }
            }

            if dayHomework.isEmpty {
                Text("Na tento den není zadaný žádný úkol.")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
            } else {
                ForEach(dayHomework) { task in
                    HStack(spacing: 10) {
                        Image(systemName: "clock.fill")
                            .foregroundStyle(Color.osaHomework)
                        VStack(alignment: .leading, spacing: 2) {
                            Text(task.note.isEmpty ? "Domácí úkol" : task.note)
                                .font(.subheadline.weight(.medium))
                                .strikethrough(task.isDone)
                                .foregroundStyle(task.isDone ? .secondary : .primary)
                                .lineLimit(3)
                            Text(timeLabel(for: task.period))
                                .font(.caption)
                                .foregroundStyle(.secondary)
                        }
                        Spacer(minLength: 0)
                        #if FOCUS_MODE
                        Button {
                            sheet = .focusHomework(task)
                        } label: {
                            Image(systemName: "timer")
                                .font(.title3)
                                .foregroundStyle(Color.accentColor)
                        }
                        .buttonStyle(.plain)
                        .accessibilityLabel("Spustit režim soustředění")
                        #else
                        Button {
                            sheet = .focusUnavailable
                        } label: {
                            Image(systemName: "timer")
                                .font(.title3)
                                .foregroundStyle(Color.secondary)
                        }
                        .buttonStyle(.plain)
                        .accessibilityLabel("Režim učení není v této verzi")
                        #endif
                        Button {
                            let willBeDone = !task.isDone
                            withAnimation(.spring(response: 0.32, dampingFraction: 0.6)) {
                                task.isDone.toggle()
                            }
                            guard FormSave.saveReporting(context) else { return }
                            if willBeDone {
                                Haptics.success()
                                ConfettiCenter.shared.burst()
                            } else {
                                Haptics.impact(.light)
                            }
                        } label: {
                            Image(systemName: task.isDone ? "checkmark.circle.fill" : "circle")
                                .font(.title3)
                                .foregroundStyle(task.isDone ? Color.accentColor : Color.secondary)
                                .symbolEffect(.bounce, value: task.isDone)
                                .contentTransition(.symbolEffect(.replace))
                        }
                        .buttonStyle(.plain)
                        .accessibilityLabel(task.isDone ? "Označit jako nesplněné" : "Označit jako splněné")
                    }
                    .padding(12)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .osaCard(cornerRadius: 14)
                }
            }
        }
    }

    private func timeLabel(for period: Int) -> String {
        if let bell = bells.first(where: { $0.period == period }) {
            return "\(period). hodina · \(DayMath.timeString(bell.startMinute))"
        }
        return "\(period). hodina"
    }
}
