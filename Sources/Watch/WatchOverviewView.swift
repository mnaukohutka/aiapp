import SwiftUI

struct WatchOverviewView: View {
    @State private var store = WatchStore.shared

    var body: some View {
        TimelineView(.periodic(from: .now, by: 60)) { context in
            content(now: context.date)
        }
        .containerBackground(for: .navigation) {
            Color.black
        }
    }

    @ViewBuilder
    private func content(now: Date) -> some View {
        let day = store.snapshot.day(for: now)
        let items = day?.items ?? []
        let minute = DayMath.minutesSinceMidnight(now)
        let activeItems = items.filter { !$0.isCancelled && $0.isConflict != true }
        let current = activeItems.first { minute >= $0.startMinute && minute < $0.endMinute }
        let next = activeItems.first { $0.startMinute > minute }

        ScrollView {
            VStack(alignment: .leading, spacing: 8) {
                header(now: now)

                if let holiday = day?.holidayName {
                    HStack(spacing: 6) {
                        Image(systemName: "sun.max.fill")
                            .font(.caption2)
                        Text(holiday)
                            .font(.caption2.weight(.semibold))
                            .lineLimit(2)
                    }
                    .padding(.vertical, 6)
                    .padding(.horizontal, 8)
                    .background(Color(white: 0.15), in: .rect(cornerRadius: 10, style: .continuous))
                }

                if !store.hasData {
                    emptyState
                } else if items.isEmpty, let holiday = day?.holidayName {
                    holidayState(holiday)
                } else if let current {
                    currentCard(current, minute: minute)
                } else if let next {
                    nextCard(next, minute: minute)
                } else if items.isEmpty {
                    emptyState
                } else {
                    Text("Dnešní program skončil.")
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                }

                if !items.isEmpty {
                    VStack(alignment: .leading, spacing: 4) {
                        Text("Dnes")
                            .font(.caption2.weight(.semibold))
                            .foregroundStyle(.secondary)
                        ForEach(items) { item in
                            row(item, isCurrent: item.id == current?.id)
                        }
                    }
                    .padding(.top, 4)
                }
            }
        }
    }

    private func header(now: Date) -> some View {
        HStack {
            Text(DayMath.weekdayShort(DayMath.weekday(of: now)))
                .font(.caption2.weight(.bold))
                .foregroundStyle(.secondary)
            Text(DayMath.dayNumber(now))
                .font(.caption2)
                .foregroundStyle(.secondary)
            Spacer()
            Image(systemName: "calendar.day.timeline.left")
                .font(.caption2)
                .foregroundStyle(.secondary)
        }
    }

    private func currentCard(_ item: WatchSnapshot.Item, minute: Int) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            Text("Teď")
                .font(.caption2.weight(.bold))
                .foregroundStyle(.green)
            HStack(spacing: 6) {
                Image(systemName: item.iconName)
                    .foregroundStyle(Color(palette: Palette.color(hex: item.colorHex)))
                Text(item.title)
                    .font(.headline)
                    .lineLimit(1)
            }
            Text("\(DayMath.timeString(item.startMinute))–\(DayMath.timeString(item.endMinute))")
                .font(.caption2)
                .foregroundStyle(.secondary)
            if !item.subtitle.isEmpty {
                Text(item.subtitle)
                    .font(.caption2)
                    .foregroundStyle(.secondary)
                    .lineLimit(1)
            }
            ProgressView(value: progress(item: item, minute: minute))
                .tint(Color(palette: Palette.color(hex: item.colorHex)))
        }
        .padding(8)
        .background(Color(white: 0.15), in: .rect(cornerRadius: 12, style: .continuous))
    }

    private func nextCard(_ item: WatchSnapshot.Item, minute: Int) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            Text("Další")
                .font(.caption2.weight(.bold))
                .foregroundStyle(.orange)
            HStack(spacing: 6) {
                Image(systemName: item.iconName)
                    .foregroundStyle(Color(palette: Palette.color(hex: item.colorHex)))
                Text(item.title)
                    .font(.headline)
                    .lineLimit(1)
            }
            Text("\(DayMath.timeString(item.startMinute)) · za \(max(0, item.startMinute - minute)) min")
                .font(.caption2)
                .foregroundStyle(.secondary)
        }
        .padding(8)
        .background(Color(white: 0.15), in: .rect(cornerRadius: 12, style: .continuous))
    }

    private func row(_ item: WatchSnapshot.Item, isCurrent: Bool) -> some View {
        HStack(spacing: 6) {
            Circle()
                .fill(Color(palette: Palette.color(hex: item.colorHex)))
                .frame(width: 7, height: 7)
            Text(item.title)
                .font(.caption)
                .strikethrough(item.isCancelled)
                .lineLimit(1)
            Spacer(minLength: 0)
            if item.hasExam {
                Image(systemName: "exclamationmark.circle.fill")
                    .font(.system(size: 8))
                    .foregroundStyle(.red)
            }
            if item.hasHomework {
                Image(systemName: "clock.fill")
                    .font(.system(size: 8))
                    .foregroundStyle(.orange)
            }
            Text(DayMath.timeString(item.startMinute))
                .font(.system(size: 10).monospacedDigit())
                .foregroundStyle(.secondary)
        }
        .opacity(isCurrent ? 1 : 0.85)
    }

    private func holidayState(_ name: String) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            HStack(spacing: 6) {
                Image(systemName: "sun.max.fill")
                    .foregroundStyle(.yellow)
                Text("Volno")
                    .font(.headline)
            }
            Text(name)
                .font(.caption)
                .foregroundStyle(.secondary)
            Text("Žádné hodiny ani úkoly.")
                .font(.caption2)
                .foregroundStyle(.secondary)
        }
        .padding(8)
        .background(Color(white: 0.15), in: .rect(cornerRadius: 12, style: .continuous))
    }

    private var emptyState: some View {
        VStack(alignment: .leading, spacing: 4) {
            Text("Žádná data")
                .font(.headline)
            Text("Otevři Osu na iPhonu a nech rozvrh synchronizovat.")
                .font(.caption2)
                .foregroundStyle(.secondary)
        }
        .padding(8)
        .background(Color(white: 0.15), in: .rect(cornerRadius: 12, style: .continuous))
    }

    private func progress(item: WatchSnapshot.Item, minute: Int) -> Double {
        let duration = max(1, item.endMinute - item.startMinute)
        return min(max(Double(minute - item.startMinute) / Double(duration), 0), 1)
    }
}
