import SwiftUI
import SwiftData

struct LogView: View {
    @Environment(SpinSession.self) private var session
    @Query(sort: \WearEntry.day, order: .reverse) private var entries: [WearEntry]

    private var today: WearEntry? {
        let day = DayKey.startOfDay(.now)
        return entries.first { $0.day == day }
    }

    private var lastSeven: [WearEntry] {
        let start = Calendar.current.date(byAdding: .day, value: -6, to: DayKey.startOfDay(.now))!
        return entries.filter { $0.day >= start }.sorted { $0.day > $1.day }
    }

    private var monthDays: [Date] {
        let cal = Calendar.current
        let now = Date()
        guard let interval = cal.dateInterval(of: .month, for: now) else { return [] }
        let start = interval.start
        let count = cal.range(of: .day, in: .month, for: now)?.count ?? 30
        return (0..<count).compactMap { cal.date(byAdding: .day, value: $0, to: start) }
    }

    var body: some View {
        VStack(spacing: 0) {
            HStack {
                Text("Log")
                    .font(CogFont.display(32))
                    .foregroundStyle(CogColor.ink)
                Spacer()
            }
            .padding(.horizontal, 12)
            .padding(.vertical, 10)
            .overlay(alignment: .bottom) {
                Rectangle().fill(CogColor.ink).frame(height: 1.5)
            }

            ScrollView {
                VStack(alignment: .leading, spacing: 24) {
                    sectionTitle("Today")
                    if let today {
                        dayCard(today, emphasize: true)
                    } else {
                        Text("Nothing logged today")
                            .font(CogFont.mono(14))
                            .foregroundStyle(CogColor.secondary)
                    }

                    sectionTitle("Last 7 days")
                    ForEach(lastSeven, id: \.id) { entry in
                        dayCard(entry, emphasize: false)
                    }
                    if lastSeven.isEmpty {
                        Text("No recent wears")
                            .font(CogFont.mono(14))
                            .foregroundStyle(CogColor.secondary)
                    }

                    sectionTitle("This month")
                    LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 6), count: 7), spacing: 6) {
                        ForEach(monthDays, id: \.self) { day in
                            monthCell(day)
                        }
                    }
                }
                .padding(16)
            }
        }
        .background(CogColor.paper)
    }

    private func sectionTitle(_ text: String) -> some View {
        Text(text)
            .cogLabelStyle(11)
            .foregroundStyle(CogColor.secondary)
    }

    private func dayCard(_ entry: WearEntry, emphasize: Bool) -> some View {
        Button {
            session.select(topID: entry.top?.id, bottomID: entry.bottom?.id)
        } label: {
            HStack(spacing: 12) {
                colourChips(top: entry.top, bottom: entry.bottom)
                VStack(alignment: .leading, spacing: 4) {
                    Text(entry.day, style: .date)
                        .font(CogFont.label(10))
                        .tracking(1.6)
                        .foregroundStyle(emphasize ? CogColor.signal : CogColor.secondary)
                    Text("\((entry.top?.code) ?? "—") × \((entry.bottom?.code) ?? "—")")
                        .font(CogFont.display(28))
                        .foregroundStyle(CogColor.ink)
                    Text("\((entry.top?.name) ?? "—") / \((entry.bottom?.name) ?? "—")")
                        .font(CogFont.mono(13))
                        .foregroundStyle(CogColor.secondary)
                }
                Spacer()
            }
            .padding(12)
            .background(CogColor.panel)
            .overlay(Rectangle().stroke(emphasize ? CogColor.signal : CogColor.ink, lineWidth: emphasize ? 2 : 1.5))
        }
        .buttonStyle(.plain)
        .accessibilityLabel(logLabel(entry))
    }

    private func monthCell(_ day: Date) -> some View {
        let entry = entries.first { Calendar.current.isDate($0.day, inSameDayAs: day) }
        let isToday = Calendar.current.isDateInToday(day)
        return Button {
            if let entry {
                session.select(topID: entry.top?.id, bottomID: entry.bottom?.id)
            }
        } label: {
            VStack(spacing: 4) {
                Text("\(Calendar.current.component(.day, from: day))")
                    .font(CogFont.label(9))
                    .foregroundStyle(isToday ? CogColor.signal : CogColor.secondary)
                colourChips(top: entry?.top, bottom: entry?.bottom)
                    .frame(height: 16)
            }
            .frame(maxWidth: .infinity)
            .padding(.vertical, 8)
            .background(CogColor.panel)
            .overlay(Rectangle().stroke(isToday ? CogColor.signal : CogColor.ink.opacity(0.35), lineWidth: isToday ? 2 : 1))
        }
        .buttonStyle(.plain)
        .disabled(entry == nil)
        .accessibilityLabel(entry.map(logLabel) ?? "\(day.formatted(date: .abbreviated, time: .omitted)), no outfit")
    }

    private func colourChips(top: Piece?, bottom: Piece?) -> some View {
        HStack(spacing: 0) {
            (top?.dominantColor ?? CogColor.hairline)
            (bottom?.dominantColor ?? CogColor.hairline)
        }
        .frame(width: 28, height: 28)
        .overlay(Rectangle().stroke(CogColor.ink.opacity(0.35), lineWidth: 1))
    }

    private func logLabel(_ entry: WearEntry) -> String {
        let date = entry.day.formatted(date: .abbreviated, time: .omitted)
        return "\(date), \((entry.top?.code) ?? "no top") with \((entry.bottom?.code) ?? "no bottom")"
    }
}
