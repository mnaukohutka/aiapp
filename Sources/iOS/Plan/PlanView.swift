import SwiftUI
import SwiftData

enum PlanFilter: String, CaseIterable, Identifiable {
    case all
    case exams
    case homework

    var id: String { rawValue }

    var title: String {
        switch self {
        case .all: return "Vše"
        case .exams: return "Písemky"
        case .homework: return "Úkoly"
        }
    }
}

struct PlanView: View {
    @Environment(\.modelContext) private var context
    @Environment(SettingsStore.self) private var settings
    @Environment(StoreHealth.self) private var storeHealth
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Query(sort: \Exam.date) private var exams: [Exam]
    @Query(sort: \Homework.dueDate) private var homework: [Homework]

    @State private var filter: PlanFilter = .all
    private enum PlanSheet: Identifiable {
        case addExam
        case addHomework
        case focusUnavailable
        #if FOCUS_MODE
        case focusExam(Exam)
        case focusHomework(Homework)
        #endif

        var id: String {
            switch self {
            case .addExam: return "add-exam"
            case .addHomework: return "add-homework"
            case .focusUnavailable: return "focus-unavailable"
            #if FOCUS_MODE
            case .focusExam(let exam): return "focus-exam-\(exam.uuid.uuidString)"
            case .focusHomework(let task): return "focus-homework-\(task.uuid.uuidString)"
            #endif
            }
        }
    }

    @State private var sheet: PlanSheet?
    @State private var errorMessage: String?
    @State private var showsError = false

    private var upcomingExams: [Exam] {
        exams
            .filter { DayMath.startOfDay($0.date) >= DayMath.startOfDay(.now) }
            .sorted(by: chronological)
    }

    private var openHomework: [Homework] {
        homework
            .filter { !$0.isDone }
            .sorted(by: chronological)
    }

    private var doneHomework: [Homework] {
        Array(
            homework
                .filter { $0.isDone }
                .sorted(by: chronological)
                .suffix(10)
        )
    }

    private func chronological(_ lhs: Exam, _ rhs: Exam) -> Bool {
        let left = DayMath.startOfDay(lhs.date)
        let right = DayMath.startOfDay(rhs.date)
        return left == right ? lhs.period < rhs.period : left < right
    }

    private func chronological(_ lhs: Homework, _ rhs: Homework) -> Bool {
        let left = DayMath.startOfDay(lhs.dueDate)
        let right = DayMath.startOfDay(rhs.dueDate)
        return left == right ? lhs.period < rhs.period : left < right
    }

    private var isEmpty: Bool {
        switch filter {
        case .all: return upcomingExams.isEmpty && openHomework.isEmpty && doneHomework.isEmpty
        case .exams: return upcomingExams.isEmpty
        case .homework: return openHomework.isEmpty && doneHomework.isEmpty
        }
    }

    var body: some View {
        NavigationStack {
            planList
        }
        .sheet(item: $sheet) { destination in
            switch destination {
            case .addExam: ExamForm()
            case .addHomework: HomeworkForm()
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
            }
        }
        .alert("Nepodařilo se uložit", isPresented: $showsError) {
            Button("OK", role: .cancel) {}
        } message: {
            Text(errorMessage ?? "Zkus to znovu.")
        }
    }

    private var planList: some View {
        List {
            Section {
                Picker("Filtr", selection: $filter) {
                    ForEach(PlanFilter.allCases) { option in
                        Text(option.title).tag(option)
                    }
                }
                .pickerStyle(.segmented)
                .listRowInsets(EdgeInsets(top: 2, leading: 0, bottom: 6, trailing: 0))
                .listRowBackground(Color.clear)
            }

            if filter != .homework, !upcomingExams.isEmpty {
                Section("Písemky") {
                    ForEach(upcomingExams) { exam in
                        examRow(exam)
                    }
                }
            }

            if filter != .exams, !openHomework.isEmpty {
                Section("Domácí úkoly") {
                    ForEach(openHomework) { task in
                        homeworkRow(task)
                    }
                }
            }

            if filter != .exams, !doneHomework.isEmpty {
                Section("Splněno") {
                    ForEach(doneHomework) { task in
                        homeworkRow(task)
                    }
                }
            }
        }
        .listStyle(.insetGrouped)
        .scrollContentBackground(.hidden)
        .background(Color.osaBackground)
        .animation(.snappy(duration: 0.25), value: filter)
        .animation(.snappy(duration: 0.25), value: openHomework.count)
        .animation(.snappy(duration: 0.25), value: doneHomework.count)
        .navigationTitle("Plán")
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                Menu {
                    Button {
                        sheet = .addExam
                    } label: {
                        Label("Písemka", systemImage: "exclamationmark.circle")
                    }
                    Button {
                        sheet = .addHomework
                    } label: {
                        Label("Domácí úkol", systemImage: "clock")
                    }
                } label: {
                    Image(systemName: "plus")
                }
                .accessibilityLabel("Přidat")
            }
        }
        .overlay {
            if isEmpty {
                ContentUnavailableView(
                    "Nic naplánováno",
                    systemImage: "checkmark.seal",
                    description: Text("Přidej písemku nebo úkol tlačítkem +.")
                )
            }
        }
    }

    @discardableResult
    private func save(_ action: () -> Void) -> Bool {
        action()
        do {
            try context.save()
            return true
        } catch {
            context.rollback()
            errorMessage = error.localizedDescription
            showsError = true
            storeHealth.report(
                title: "Změnu se nepodařilo uložit",
                message: error.localizedDescription
            )
            return false
        }
    }

    private func examRow(_ exam: Exam) -> some View {
        NavigationLink {
            PlanDetailView(selection: .exam(exam), isInline: false, isPushed: true)
        } label: {
            HStack(spacing: 12) {
                SubjectBadge(
                    iconName: "exclamationmark.circle.fill",
                    color: Color.osa(exam.subjectName),
                    size: 34
                )
                VStack(alignment: .leading, spacing: 2) {
                    Text(exam.subjectName)
                        .font(.headline)
                    Text(exam.topic.isEmpty ? "Písemka" : exam.topic)
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                        .lineLimit(1)
                }
                Spacer(minLength: 8)
                VStack(alignment: .trailing, spacing: 2) {
                    Text(DayMath.relativeLabel(for: exam.date))
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(Color.osaExam)
                    Text("\(exam.period). hodina")
                        .font(.caption2)
                        .foregroundStyle(.secondary)
                }
                Image(systemName: "chevron.right")
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(.tertiary)
            }
            .contentShape(.rect)
        }
        .buttonStyle(.plain)
        #if FOCUS_MODE
        .swipeActions(edge: .leading) {
            Button {
                sheet = .focusExam(exam)
            } label: {
                Label("Učit se", systemImage: "brain.head.profile")
            }
            .tint(.blue)
        }
        #else
        .swipeActions(edge: .leading) {
            Button {
                sheet = .focusUnavailable
            } label: {
                Label("Učit se", systemImage: "brain.head.profile")
            }
            .tint(.blue)
        }
        #endif
        .swipeActions(edge: .trailing) {
            Button(role: .destructive) {
                save { context.delete(exam) }
            } label: {
                Label("Smazat", systemImage: "trash")
            }
        }
    }

    private func homeworkRow(_ task: Homework) -> some View {
        let overdue = !task.isDone && DayMath.startOfDay(task.dueDate) < DayMath.startOfDay(.now)
        return HStack(spacing: 12) {
            Button {
                let willBeDone = !task.isDone
                let saved = withAnimation(reduceMotion ? nil : .spring(response: 0.32, dampingFraction: 0.6)) {
                    save { task.isDone.toggle() }
                }
                guard saved else { return }
                if willBeDone {
                    Haptics.success()
                    if homework.filter({ !$0.isDone }).isEmpty {
                        ConfettiCenter.shared.burst()
                    }
                } else {
                    Haptics.impact(.light)
                }
            } label: {
                Image(systemName: task.isDone ? "checkmark.circle.fill" : "circle")
                    .font(.system(size: 22, weight: .regular))
                    .foregroundStyle(task.isDone ? Color.osaToday : Color.secondary)
                    .symbolEffect(.bounce, value: task.isDone)
                    .contentTransition(.symbolEffect(.replace))
                    .frame(width: 44, height: 44)
                    .contentShape(.rect)
            }
            .buttonStyle(.plain)
            .accessibilityLabel(task.isDone ? "Označit jako nesplněné" : "Označit jako splněné")

            NavigationLink {
                PlanDetailView(selection: .homework(task), isInline: false, isPushed: true)
            } label: {
                HStack(spacing: 12) {
                    VStack(alignment: .leading, spacing: 2) {
                        Text(task.subjectName)
                            .font(.headline)
                            .strikethrough(task.isDone)
                            .foregroundStyle(task.isDone ? Color.secondary : Color.primary)
                        if !task.note.isEmpty {
                            Text(task.note)
                                .font(.subheadline)
                                .foregroundStyle(.secondary)
                                .lineLimit(2)
                        }
                    }

                    Spacer(minLength: 8)

                    VStack(alignment: .trailing, spacing: 2) {
                        Text(DayMath.relativeLabel(for: task.dueDate))
                            .font(.caption.weight(.semibold))
                            .foregroundStyle(overdue ? Color.osaExam : Color.osaHomework)
                        Text("\(task.period). hodina")
                            .font(.caption2)
                            .foregroundStyle(.secondary)
                    }

                    Image(systemName: "chevron.right")
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(.tertiary)
                }
                .contentShape(.rect)
            }
            .buttonStyle(.plain)
        }
        #if FOCUS_MODE
        .swipeActions(edge: .leading) {
            Button {
                sheet = .focusHomework(task)
            } label: {
                Label("Soustředit se", systemImage: "timer")
            }
            .tint(.blue)
        }
        #else
        .swipeActions(edge: .leading) {
            Button {
                sheet = .focusUnavailable
            } label: {
                Label("Soustředit se", systemImage: "timer")
            }
            .tint(.blue)
        }
        #endif
        .swipeActions(edge: .trailing) {
            Button(role: .destructive) {
                save { context.delete(task) }
            } label: {
                Label("Smazat", systemImage: "trash")
            }
        }
    }
}
