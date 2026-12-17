import SwiftUI
import SwiftData

/// Detail předmětu na jeden den: místnost, učitel a písemky i úkoly k dané hodině.
struct LessonDetailView: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(\.modelContext) private var context
    @Query private var exams: [Exam]
    @Query private var homework: [Homework]
    @Query(sort: \BellTime.period) private var bells: [BellTime]

    let item: DayItem
    let date: Date

    @State private var sheet: DetailSheet?

    private enum DetailSheet: Identifiable {
        case newExam
        case newHomework
        case editExam(Exam)

        var id: String {
            switch self {
            case .newExam: return "new-exam"
            case .newHomework: return "new-homework"
            case .editExam(let exam): return "edit-\(String(describing: exam.persistentModelID))"
            }
        }
    }

    private var color: Color { Color.osa(item.colorName) }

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
                    examSection
                    homeworkSection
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
            }
        }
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
                    chip("\(period). hodina", icon: "clock")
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

    private var holidayName: String? {
        let holidays = (try? context.fetch(FetchDescriptor<Holiday>())) ?? []
        return HolidayCalendar.range(on: date, in: holidays.map(\.range))?.name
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
                        .padding(12)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .osaCard(cornerRadius: 14)
                    }
                    .buttonStyle(.plain)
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
                        Button {
                            let willBeDone = !task.isDone
                            withAnimation(.spring(response: 0.32, dampingFraction: 0.6)) {
                                task.isDone.toggle()
                                try? context.save()
                            }
                            if willBeDone { Haptics.success() } else { Haptics.impact(.light) }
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
