import SwiftUI

struct DayStrip: View {
    @Binding var selectedDate: Date
    let examDays: Set<Date>
    let homeworkDays: Set<Date>
    let accent: Color

    private let range = -3...17

    var body: some View {
        ScrollViewReader { proxy in
            ScrollView(.horizontal) {
                HStack(spacing: 8) {
                    ForEach(Array(range), id: \.self) { offset in
                        let day = DayMath.day(offset: offset)
                        Button {
                            Haptics.impact(.light)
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

    private func cell(for day: Date) -> some View {
        let isToday = DayMath.isSameDay(day, .now)
        let isSelected = DayMath.isSameDay(day, selectedDate)
        let hasExam = examDays.contains(DayMath.startOfDay(day))
        let hasHomework = homeworkDays.contains(DayMath.startOfDay(day))
        let number = DayMath.calendar.component(.day, from: day)

        return VStack(spacing: 3) {
            Text(DayMath.weekdayShort(DayMath.weekday(of: day)))
                .font(.caption2.weight(.semibold))
                .foregroundStyle(isToday ? Color.osaToday : (hasExam ? Color.osaExam : Color.secondary))
            Text("\(number)")
                .font(.system(size: 17, weight: .semibold, design: .rounded))
                .foregroundStyle(isSelected ? Color.white : Color.primary)
            HStack(spacing: 3) {
                if hasExam {
                    Circle().fill(Color.osaExam).frame(width: 4, height: 4)
                }
                if hasHomework {
                    Circle().fill(Color.osaHomework).frame(width: 4, height: 4)
                }
            }
            .frame(height: 5)
        }
        .frame(width: 46, height: 66)
        .background {
            RoundedRectangle(cornerRadius: 16, style: .continuous)
                .fill(isSelected ? accent : (isToday ? Color.osaToday.opacity(0.12) : Color.clear))
        }
        .overlay {
            RoundedRectangle(cornerRadius: 16, style: .continuous)
                .strokeBorder(isToday ? Color.osaToday : Color.clear, lineWidth: 1.5)
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("\(DayMath.weekdayLong(DayMath.weekday(of: day))) \(DayMath.dayNumber(day))")
        .accessibilityValue(isToday ? "Dnes" : "")
    }
}
