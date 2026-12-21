import SwiftUI
import SwiftData

enum PlanSelection: Identifiable {
    case exam(Exam)
    case homework(Homework)

    var id: String {
        switch self {
        case .exam(let exam): return "exam-\(exam.uuid.uuidString)"
        case .homework(let task): return "homework-\(task.uuid.uuidString)"
        }
    }
}

/// Detail písemky nebo úkolu pro pravý sloupec na tabletu.
struct PlanDetailView: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(\.modelContext) private var context
    @Query(sort: \BellTime.period) private var bells: [BellTime]

    let selection: PlanSelection
    var isInline: Bool = true
    var isPushed: Bool = false
    var onClose: (() -> Void)? = nil

    @State private var editing: EditRoute?

    private enum EditRoute: Identifiable {
        case exam(Exam)
        case homework(Homework)

        var id: String {
            switch self {
            case .exam(let exam): return "edit-exam-\(exam.uuid.uuidString)"
            case .homework(let task): return "edit-homework-\(task.uuid.uuidString)"
            }
        }
    }

    var body: some View {
        Group {
            if isInline || isPushed {
                detailContent
                    .navigationTitle(title)
                    .navigationBarTitleDisplayMode(.inline)
            } else {
                NavigationStack {
                    detailContent
                        .navigationTitle(title)
                        .navigationBarTitleDisplayMode(.inline)
                        .toolbar {
                            ToolbarItem(placement: .confirmationAction) {
                                Button("Hotovo") { close() }
                            }
                        }
                }
            }
        }
        .sheet(item: $editing) { route in
            editForm(route)
        }
    }

    private var title: String {
        switch selection {
        case .exam(let exam): return exam.subjectName
        case .homework(let task): return task.subjectName
        }
    }

    private var detailContent: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 18) {
                header
                infoCard
                actionCard
            }
            .padding(20)
            .frame(maxWidth: 620)
            .frame(maxWidth: .infinity)
        }
        .background(Color.osaBackground)
    }

    private var header: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(spacing: 12) {
                Image(systemName: iconName)
                    .font(.system(size: 22, weight: .semibold))
                    .foregroundStyle(accent)
                    .frame(width: 46, height: 46)
                    .background(accent.opacity(0.15), in: .circle)

                VStack(alignment: .leading, spacing: 3) {
                    Text(title)
                        .font(.title3.weight(.semibold))
                    Text(subtitle)
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                        .lineLimit(3)
                }
                Spacer(minLength: 0)
                if isInline, let onClose {
                    Button(action: onClose) {
                        Image(systemName: "xmark")
                            .font(.caption.weight(.bold))
                            .foregroundStyle(.secondary)
                            .frame(width: 30, height: 30)
                            .background(Color.osaFill, in: .circle)
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel("Zavřít detail")
                }
            }

            HStack(spacing: 6) {
                chip(kindTitle, icon: iconName, tint: accent)
                if case .homework(let task) = selection, task.isDone {
                    chip("Splněno", icon: "checkmark.circle.fill", tint: .osaToday)
                }
            }
        }
        .padding(16)
        .frame(maxWidth: .infinity, alignment: .leading)
        .osaCard()
    }

    private var infoCard: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("Podrobnosti")
                .font(.headline)
            infoRow("Datum", value: dateText, icon: "calendar")
            infoRow("Hodina", value: periodText, icon: "clock")
            infoRow("Předmět", value: subjectShort.isEmpty ? title : subjectShort, icon: "book.closed")
            if case .exam(let exam) = selection, !exam.topic.isEmpty {
                infoRow("Téma", value: exam.topic, icon: "text.alignleft")
            }
            if case .homework(let task) = selection, !task.note.isEmpty {
                infoRow("Zadání", value: task.note, icon: "text.alignleft")
            }
            if case .homework(let task) = selection {
                infoRow("Stav", value: task.isDone ? "Splněno" : "Otevřeno", icon: "checkmark.circle")
            }
        }
        .padding(16)
        .frame(maxWidth: .infinity, alignment: .leading)
        .osaCard()
    }

    private var actionCard: some View {
        VStack(alignment: .leading, spacing: 12) {
            if case .homework(let task) = selection {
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
                    Label(task.isDone ? "Označit jako nesplněné" : "Označit jako splněné", systemImage: task.isDone ? "arrow.uturn.backward" : "checkmark.circle")
                        .font(.subheadline.weight(.medium))
                }
                .buttonStyle(.bordered)
            }

            HStack(spacing: 10) {
                Button {
                    switch selection {
                    case .exam(let exam): editing = .exam(exam)
                    case .homework(let task): editing = .homework(task)
                    }
                } label: {
                    Label("Upravit", systemImage: "pencil")
                        .font(.subheadline.weight(.medium))
                }
                .buttonStyle(.bordered)

                Button(role: .destructive) {
                    deleteSelected()
                } label: {
                    Label("Smazat", systemImage: "trash")
                        .font(.subheadline.weight(.medium))
                }
                .buttonStyle(.bordered)
            }
        }
        .padding(16)
        .frame(maxWidth: .infinity, alignment: .leading)
        .osaCard()
    }

    @ViewBuilder
    private func editForm(_ route: EditRoute) -> some View {
        switch route {
        case .exam(let exam):
            ExamForm(exam: exam, onClose: { editing = nil })
        case .homework(let task):
            HomeworkForm(homework: task, onClose: { editing = nil })
        }
    }

    private func deleteSelected() {
        switch selection {
        case .exam(let exam): context.delete(exam)
        case .homework(let task): context.delete(task)
        }
        guard FormSave.saveReporting(context) else { return }
        Haptics.impact(.medium)
        close()
    }

    private func close() {
        if let onClose {
            onClose()
        } else {
            dismiss()
        }
    }

    private func infoRow(_ label: String, value: String, icon: String) -> some View {
        HStack(spacing: 10) {
            Image(systemName: icon)
                .font(.caption.weight(.semibold))
                .foregroundStyle(.secondary)
                .frame(width: 22)
            Text(label)
                .font(.subheadline)
                .foregroundStyle(.secondary)
            Spacer(minLength: 8)
            Text(value)
                .font(.subheadline.weight(.medium))
                .multilineTextAlignment(.trailing)
        }
    }

    private func chip(_ text: String, icon: String, tint: Color) -> some View {
        Label(text, systemImage: icon)
            .font(.caption.weight(.medium))
            .foregroundStyle(tint)
            .padding(.horizontal, 10)
            .padding(.vertical, 5)
            .background(Color.osaFill, in: .capsule)
    }

    private var kindTitle: String {
        switch selection {
        case .exam: return "Písemka"
        case .homework: return "Domácí úkol"
        }
    }

    private var iconName: String {
        switch selection {
        case .exam: return "exclamationmark.circle.fill"
        case .homework: return "clock.fill"
        }
    }

    private var accent: Color {
        switch selection {
        case .exam: return .osaExam
        case .homework: return .osaHomework
        }
    }

    private var subtitle: String {
        switch selection {
        case .exam(let exam): return exam.topic.isEmpty ? "Písemka" : exam.topic
        case .homework(let task): return task.note.isEmpty ? "Domácí úkol" : task.note
        }
    }

    private var subjectShort: String {
        switch selection {
        case .exam(let exam): return exam.subjectShort
        case .homework(let task): return task.subjectShort
        }
    }

    private var dateText: String {
        let date: Date
        switch selection {
        case .exam(let exam): date = exam.date
        case .homework(let task): date = task.dueDate
        }
        return "\(DayMath.weekdayLong(DayMath.weekday(of: date))) \(DayMath.dayNumber(date)) · \(DayMath.relativeLabel(for: date))"
    }

    private var periodText: String {
        let period: Int
        switch selection {
        case .exam(let exam): period = exam.period
        case .homework(let task): period = task.period
        }
        if let bell = bells.first(where: { $0.period == period }) {
            return "\(period). hodina · \(DayMath.timeString(bell.startMinute))"
        }
        return "\(period). hodina"
    }
}
