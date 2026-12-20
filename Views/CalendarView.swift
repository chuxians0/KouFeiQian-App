import SwiftUI
import SwiftData

/// 扣费日历：无网格线月历，扣款日彩色圆环 + 金额，底部抽屉卡（参考图 v1/v3）。
struct CalendarView: View {
    @Query(sort: \SubscriptionItem.nextChargeDate) private var subscriptions: [SubscriptionItem]
    @Query(sort: \LedgerEntry.date, order: .reverse) private var entries: [LedgerEntry]
    @State private var selectedDay: Int = Calendar.current.component(.day, from: Date())
    @State private var monthOffset: Int = 0
    private var displayedDate: Date {
        calendar.date(byAdding: .month, value: monthOffset, to: Date()) ?? Date()
    }

    private var calendar: Calendar {
        var c = Calendar(identifier: .gregorian)
        c.locale = Locale(identifier: "zh_CN")
        c.firstWeekday = 2 // 周一
        return c
    }

    private var monthStart: Date {
        calendar.date(from: calendar.dateComponents([.year, .month], from: displayedDate)) ?? displayedDate
    }

    private var daysInMonth: Int {
        calendar.range(of: .day, in: .month, for: displayedDate)?.count ?? 30
    }

    private var firstWeekdayOffset: Int {
        // 周一为第一列
        (calendar.component(.weekday, from: monthStart) + 5) % 7
    }

    private func charges(onDay day: Int) -> [SubscriptionItem] {
        let now = calendar.dateComponents([.year, .month], from: displayedDate)
        return subscriptions.filter {
            let c = calendar.dateComponents([.year, .month, .day], from: $0.nextChargeDate)
            return c.year == now.year && c.month == now.month && c.day == day
        }
    }

    private var monthSubscriptions: [SubscriptionItem] {
        let now = calendar.dateComponents([.year, .month], from: displayedDate)
        return subscriptions.filter {
            let c = calendar.dateComponents([.year, .month], from: $0.nextChargeDate)
            return c.year == now.year && c.month == now.month
        }
    }

    private func ledger(onDay day: Int) -> [LedgerEntry] {
        let now = calendar.dateComponents([.year, .month], from: displayedDate)
        return entries.filter {
            let c = calendar.dateComponents([.year, .month, .day], from: $0.date)
            return c.year == now.year && c.month == now.month && c.day == day
        }
    }
    private var monthIncome: Double {
        entries.filter { calendar.isDate($0.date, equalTo: displayedDate, toGranularity: .month) && $0.kind == "income" }.reduce(0) { $0 + $1.amount }
    }
    private var monthExpense: Double {
        entries.filter { calendar.isDate($0.date, equalTo: displayedDate, toGranularity: .month) && $0.kind == "expense" }.reduce(0) { $0 + $1.amount }
    }

    private var monthTotal: Double {
        monthSubscriptions.reduce(0) { $0 + $1.amount }
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 18) {
                VStack(alignment: .leading, spacing: 4) {
                    HStack {
                        Text(displayedDate, format: .dateTime.year().month(.wide))
                            .font(.largeTitle.bold())
                        Spacer()
                        Button { monthOffset -= 1; selectedDay = 1 } label: {
                            Image(systemName: "chevron.left").font(.headline)
                                .padding(10).liquidGlass(Circle(), clear: true)
                        }
                        Button { monthOffset += 1; selectedDay = 1 } label: {
                            Image(systemName: "chevron.right").font(.headline)
                                .padding(10).liquidGlass(Circle(), clear: true)
                        }
                    }
                    Text("预计扣款 ¥\(monthTotal, specifier: "%.2f") · 收入 +¥\(monthIncome, specifier: "%.0f") · 支出 -¥\(monthExpense, specifier: "%.0f")")
                        .foregroundStyle(.secondary)
                }

                HStack {
                    ForEach(["一", "二", "三", "四", "五", "六", "日"], id: \.self) { d in
                        Text(d)
                            .font(.subheadline.weight(.semibold))
                            .foregroundStyle(.secondary)
                            .frame(maxWidth: .infinity)
                    }
                }

                LazyVGrid(columns: Array(repeating: GridItem(.flexible()), count: 7), spacing: 14) {
                    ForEach(0..<firstWeekdayOffset, id: \.self) { _ in
                        Color.clear.frame(height: 52)
                    }
                    ForEach(1...daysInMonth, id: \.self) { day in
                        dayCell(day)
                    }
                }

                selectedCard
            }
            .padding(.horizontal, 20)
            .padding(.top, 16)
            .padding(.bottom, 110)
        }
    }

    private func dayCell(_ day: Int) -> some View {
        let items = charges(onDay: day)
        let total = items.reduce(0) { $0 + $1.amount }
        let isToday = monthOffset == 0 && day == calendar.component(.day, from: Date())
        return Button {
            withAnimation(.spring(response: 0.35, dampingFraction: 0.85)) { selectedDay = day }
        } label: {
            VStack(spacing: 2) {
                Text("\(day)")
                    .font(.headline)
                    .foregroundStyle(selectedDay == day ? .white : .primary)
                    .frame(width: 40, height: 40)
                    .background(
                        Circle().fill(selectedDay == day ? Color.black : Color.clear)
                    )
                    .overlay(
                        Circle().stroke(items.isEmpty ? Color.clear : Color.red, lineWidth: 2)
                            .padding(1)
                    )
                let dayEntries = ledger(onDay: day)
                let net = dayEntries.reduce(0) { $0 + ($1.kind == "income" ? $1.amount : -$1.amount) }
                Text(!items.isEmpty ? "¥\(total, specifier: "%.0f")" : dayEntries.isEmpty ? " " : (net >= 0 ? "+¥\(net, specifier: "%.0f")" : "-¥\(-net, specifier: "%.0f")"))
                    .font(.caption2.bold())
                    .foregroundStyle(!items.isEmpty ? Color.red : net >= 0 ? Color.green : Color.orange)
            }
            .frame(height: 58)
            .opacity(isToday || !items.isEmpty ? 1 : 0.75)
        }
        .buttonStyle(.plain)
    }

    private var selectedCard: some View {
        let items = charges(onDay: selectedDay)
        return VStack(alignment: .leading, spacing: 12) {
            Text("\(selectedDay) 日明细")
                .font(.title3.bold())
            ForEach(ledger(onDay: selectedDay)) { entry in
                HStack {
                    ServiceIconView(name: entry.channel, size: 40)
                    VStack(alignment: .leading, spacing: 2) {
                        Text(entry.note.isEmpty ? entry.category : entry.note).font(.headline)
                        Text("\(entry.channel) · \(entry.category)").font(.subheadline).foregroundStyle(.secondary)
                    }
                    Spacer()
                    Text(entry.kind == "income" ? "+¥\(entry.amount, specifier: "%.2f")" : "-¥\(entry.amount, specifier: "%.2f")")
                        .font(.headline).foregroundStyle(entry.kind == "income" ? Color.green : Color.orange)
                }
            }
            if items.isEmpty {
                Text(ledger(onDay: selectedDay).isEmpty ? "这一天没有记录" : "这一天没有订阅扣款").foregroundStyle(.secondary)
            } else {
                ForEach(items) { item in
                    HStack {
                        ServiceIconView(name: item.name, size: 40)
                        VStack(alignment: .leading, spacing: 2) {
                            Text(item.name).font(.headline)
                            Text(item.paymentLabel).font(.subheadline).foregroundStyle(.secondary)
                        }
                        Spacer()
                        Text("¥\(item.amount, specifier: "%.2f")").font(.headline)
                    }
                }
            }
        }
        .padding(18)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Color(.secondarySystemGroupedBackground), in: RoundedRectangle(cornerRadius: 24))
        .shadow(color: .black.opacity(0.06), radius: 14, y: 6)
    }
}
