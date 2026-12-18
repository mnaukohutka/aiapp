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
    @Query(sort: \Exam.date) private var exams: [Exam]
    @Query(sort: \Homework.dueDate) private var homework: [Homework]

    @State private var filter: PlanFilter = .all
    @State private var editingExam: Exam?
    @State private var editingHomework: Homework?

    private var upcomingExams: [Exam] {
        exams.filter { DayMath.startOfDay($0.date) >= DayMath.startOfDay(.now) }
    }

    private var openHomework: [Homework] {
        homework
            .filter { !$0.isDone }
            .sorted { $0.dueDate < $1.dueDate }
    }

    private var doneHomework: [Homework] {
        homework
            .filter { $0.isDone }
            .sorted { $0.dueDate > $1.dueDate }
            .prefix(10)
            .map { $0 }
    }

    private var isEmpty: Bool {
        switch filter {
        case .all: return upcomingExams.isEmpty && openHomework.isEmpty
        case .exams: return upcomingExams.isEmpty
        case .homework: return openHomework.isEmpty
        }
    }

    var body: some View {
        NavigationStack {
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
            .overlay {
                if isEmpty {
                    ContentUnavailableView(
                        "Nic naplánováno",
                        systemImage: "checkmark.seal",
                        description: Text("Přidej písemku nebo úkol tlačítkem +.")
                    )
                }
            }
            .sheet(item: $editingExam) { exam in
                ExamForm(exam: exam)
            }
            .sheet(item: $editingHomework) { task in
                HomeworkForm(homework: task)
            }
        }
    }

    private func examRow(_ exam: Exam) -> some View {
        Button {
            editingExam = exam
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
            }
            .contentShape(.rect)
        }
        .buttonStyle(.plain)
        .swipeActions(edge: .trailing) {
            Button(role: .destructive) {
                context.delete(exam)
                try? context.save()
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
                withAnimation(.spring(response: 0.32, dampingFraction: 0.6)) {
                    task.isDone.toggle()
                    try? context.save()
                }
                if willBeDone {
                    Haptics.success()
                    ConfettiCenter.shared.burst()
                } else {
                    Haptics.impact(.light)
                }
            } label: {
                Image(systemName: task.isDone ? "checkmark.circle.fill" : "circle")
                    .font(.system(size: 22, weight: .regular))
                    .foregroundStyle(task.isDone ? Color.osaToday : Color.secondary)
                    .symbolEffect(.bounce, value: task.isDone)
                    .contentTransition(.symbolEffect(.replace))
            }
            .buttonStyle(.plain)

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
        }
        .contentShape(.rect)
        .onTapGesture { editingHomework = task }
        .swipeActions(edge: .trailing) {
            Button(role: .destructive) {
                context.delete(task)
                try? context.save()
            } label: {
                Label("Smazat", systemImage: "trash")
            }
        }
    }
}
