import SwiftUI
import SwiftData

/// 扣费日历：无网格线月历，扣款日彩色圆环 + 金额，底部抽屉卡（参考图 v1/v3）。
struct CalendarView: View {
    @Query(sort: \SubscriptionItem.nextChargeDate) private var subscriptions: [SubscriptionItem]
    @State private var selectedDay: Int = Calendar.current.component(.day, from: Date())

    private var calendar: Calendar {
        var c = Calendar(identifier: .gregorian)
        c.locale = Locale(identifier: "zh_CN")
        c.firstWeekday = 2 // 周一
        return c
    }

    private var monthStart: Date {
        calendar.date(from: calendar.dateComponents([.year, .month], from: Date())) ?? Date()
    }

    private var daysInMonth: Int {
        calendar.range(of: .day, in: .month, for: Date())?.count ?? 30
    }

    private var firstWeekdayOffset: Int {
        // 周一为第一列
        (calendar.component(.weekday, from: monthStart) + 5) % 7
    }

    private func charges(onDay day: Int) -> [SubscriptionItem] {
        let now = calendar.dateComponents([.year, .month], from: Date())
        return subscriptions.filter {
            let c = calendar.dateComponents([.year, .month, .day], from: $0.nextChargeDate)
            return c.year == now.year && c.month == now.month && c.day == day
        }
    }

    private var monthSubscriptions: [SubscriptionItem] {
        let now = calendar.dateComponents([.year, .month], from: Date())
        return subscriptions.filter {
            let c = calendar.dateComponents([.year, .month], from: $0.nextChargeDate)
            return c.year == now.year && c.month == now.month
        }
    }

    private var monthTotal: Double {
        monthSubscriptions.reduce(0) { $0 + $1.amount }
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 18) {
                VStack(alignment: .leading, spacing: 4) {
                    Text(Date(), format: .dateTime.year().month(.wide))
                        .font(.largeTitle.bold())
                    Text("本月预计扣款 ¥\(monthTotal, specifier: "%.2f") · \(monthSubscriptions.count) 笔")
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
        let isToday = day == calendar.component(.day, from: Date())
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
                Text(items.isEmpty ? " " : "¥\(total, specifier: "%.0f")")
                    .font(.caption2)
                    .foregroundStyle(.secondary)
            }
            .frame(height: 58)
            .opacity(isToday || !items.isEmpty ? 1 : 0.75)
        }
        .buttonStyle(.plain)
    }

    private var selectedCard: some View {
        let items = charges(onDay: selectedDay)
        return VStack(alignment: .leading, spacing: 12) {
            Text("\(selectedDay) 日扣款")
                .font(.title3.bold())
            if items.isEmpty {
                Text("这一天没有扣款").foregroundStyle(.secondary)
            } else {
                ForEach(items) { item in
                    HStack {
                        Circle().fill(Color.blue).frame(width: 40, height: 40)
                            .overlay {
                                Text(String(item.name.prefix(1)))
                                    .font(.subheadline.bold()).foregroundStyle(.white)
                            }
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
