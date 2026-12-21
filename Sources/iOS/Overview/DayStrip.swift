import SwiftUI

struct DayStrip: View {
    @Binding var selectedDate: Date
    let examDays: Set<Date>
    let homeworkDays: Set<Date>
    let accent: Color

    private let range = -3...17

    @ScaledMetric(relativeTo: .title3) private var cellWidth: CGFloat = 46
    @ScaledMetric(relativeTo: .title3) private var cellHeight: CGFloat = 66

    var body: some View {
        ScrollViewReader { proxy in
            ScrollView(.horizontal) {
                HStack(spacing: 8) {
                    ForEach(Array(range), id: \.self) { offset in
                        let day = DayMath.day(offset: offset)
                        Button {
                            withAnimation(.snappy(duration: 0.25)) { selectedDate = day }
                        } label: {
                            cell(for: day)
                        }
                        .buttonStyle(.plain)
                        .id(offset)
                    }
                }
                .padding(.horizontal, 20)
                .padding(.vertical, 6)
            }
            .scrollIndicators(.hidden)
            .onAppear { proxy.scrollTo(0, anchor: .center) }
        }
    }

    private func accessibilityState(isToday: Bool, hasExam: Bool, hasHomework: Bool) -> String {
        var parts: [String] = []
        if isToday { parts.append("Dnes") }
        if hasExam { parts.append("písemka") }
        if hasHomework { parts.append("domácí úkol") }
        return parts.joined(separator: ", ")
    }

    private func cell(for day: Date) -> some View {
        let isToday = DayMath.isSameDay(day, .now)
        let isSelected = DayMath.isSameDay(day, selectedDate)
        let hasExam = examDays.contains(DayMath.startOfDay(day))
        let hasHomework = homeworkDays.contains(DayMath.startOfDay(day))
        let number = DayMath.calendar.component(.day, from: day)
        let monthStart = number == 1

        return VStack(spacing: 3) {
            Text(monthStart ? DayMath.monthShort(day) : DayMath.weekdayShort(DayMath.weekday(of: day)))
                .font(.caption2.weight(.semibold))
                .foregroundStyle(isToday ? Color.osaToday : (hasExam ? Color.osaExam : Color.secondary))
                .lineLimit(1)
            Text("\(number)")
                .font(.system(.title3, design: .rounded, weight: .semibold))
                .foregroundStyle(isSelected ? accent.readableForeground : Color.primary)
            HStack(spacing: 3) {
                if hasExam {
                    Image(systemName: "exclamationmark.circle.fill")
                        .font(.system(size: 7, weight: .bold))
                        .foregroundStyle(Color.osaExam)
                }
                if hasHomework {
                    Image(systemName: "clock.fill")
                        .font(.system(size: 7, weight: .bold))
                        .foregroundStyle(Color.osaHomework)
                }
            }
            .frame(height: 8)
        }
        .frame(width: cellWidth, height: cellHeight)
        .background {
            RoundedRectangle(cornerRadius: 16, style: .continuous)
                .fill(isSelected ? accent : (isToday ? Color.osaToday.opacity(0.12) : Color.clear))
        }
        .overlay {
            RoundedRectangle(cornerRadius: 16, style: .continuous)
                .strokeBorder(
                    isSelected ? accent.readableForeground.opacity(0.9) : (isToday ? Color.osaToday : Color.clear),
                    lineWidth: isSelected ? 2 : 1.5
                )
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("\(DayMath.weekdayLong(DayMath.weekday(of: day))) \(DayMath.dayNumber(day))")
        .accessibilityValue(accessibilityState(isToday: isToday, hasExam: hasExam, hasHomework: hasHomework))
        .accessibilityAddTraits(isSelected ? .isSelected : [])
    }
}
