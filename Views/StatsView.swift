import SwiftUI
import SwiftData
import Charts

/// 年度统计与订阅体检。
struct StatsView: View {
    @Query(sort: \SubscriptionItem.nextChargeDate) private var subscriptions: [SubscriptionItem]
    @Query(sort: \LedgerEntry.date) private var entries: [LedgerEntry]
    @Environment(\.dismiss) private var dismiss

    private var monthlyTotal: Double {
        subscriptions.reduce(0) { sum, s in
            switch s.cycle {
            case "yearly": return sum + s.amount / 12
            case "weekly": return sum + s.amount * 52 / 12
            default: return sum + s.amount
            }
        }
    }
    private var yearlyTotal: Double { monthlyTotal * 12 }

    private var byCategory: [(String, Double)] {
        Dictionary(grouping: subscriptions, by: { $0.category.isEmpty ? "其他" : $0.category })
            .map { ($0.key, $0.value.reduce(0) { $0 + $1.amount }) }
            .sorted { $0.1 > $1.1 }
    }

    private var checkupTips: [String] {
        var tips: [String] = []
        let music = subscriptions.filter { $0.category == "音乐" }
        if music.count > 1 {
            tips.append("你同时订了 \(music.count) 个音乐会员（\(music.map(\.name).joined(separator: "、"))），留一个每月能省一笔。")
        }
        if let biggest = subscriptions.max(by: { $0.amount < $1.amount }) {
            tips.append("最贵的是 \(biggest.name)，每月 ¥\(String(format: "%.0f", biggest.amount))，一年 ¥\(String(format: "%.0f", biggest.amount * 12))。")
        }
        let trials = subscriptions.filter(\.isTrial)
        if !trials.isEmpty {
            tips.append("有 \(trials.count) 个在试用期，结束前一天会提醒你取消。")
        }
        if tips.isEmpty { tips.append("订阅结构挺健康，没有明显重复。") }
        return tips
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 18) {
                    VStack(alignment: .leading, spacing: 8) {
                        Text("每年预计支出").font(.subheadline).opacity(0.8)
                        Text("¥\(yearlyTotal, specifier: "%.2f")")
                            .font(.system(size: 44, weight: .bold))
                        HStack(spacing: 24) {
                            VStack(alignment: .leading) {
                                Text("每月").font(.caption).opacity(0.8)
                                Text("¥\(monthlyTotal, specifier: "%.2f")").font(.headline)
                            }
                            VStack(alignment: .leading) {
                                Text("订阅数").font(.caption).opacity(0.8)
                                Text("\(subscriptions.count) 个").font(.headline)
                            }
                        }
                    }
                    .foregroundStyle(.white)
                    .padding(22)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .background(Color.black, in: RoundedRectangle(cornerRadius: 26))

                    SavingsPlanView()

                    Text("分类占比").font(.title3.bold())
                    if byCategory.isEmpty {
                        Text("还没有订阅").foregroundStyle(.secondary)
                    } else {
                        Chart(byCategory, id: \.0) { item in
                            SectorMark(angle: .value("金额", item.1), innerRadius: .ratio(0.62))
                                .foregroundStyle(by: .value("分类", item.0))
                        }
                        .frame(height: 240)
                        ForEach(byCategory, id: \.0) { item in
                            HStack {
                                Text(item.0)
                                Spacer()
                                Text("¥\(item.1, specifier: "%.0f")/月").foregroundStyle(.secondary)
                            }
                            .padding(.vertical, 4)
                        }
                    }

                    Text("年度报告").font(.title3.bold())
                    VStack(alignment: .leading, spacing: 8) {
                        let yearEntries = entries.filter {
                            Calendar.current.component(.year, from: $0.date) == Calendar.current.component(.year, from: Date())
                        }
                        let inc = yearEntries.filter { $0.kind == "income" }.reduce(0) { $0 + $1.amount }
                        let exp = yearEntries.filter { $0.kind == "expense" }.reduce(0) { $0 + $1.amount }
                        Text("今年收入 +¥\(inc, specifier: "%.0f") · 支出 -¥\(exp, specifier: "%.0f") · 净额 ¥\(inc - exp, specifier: "%.0f")")
                        Text("订阅每年预计 ¥\(yearlyTotal, specifier: "%.0f")，共 \(subscriptions.count) 个")
                            .foregroundStyle(.secondary)
                        ShareLink(item: "PayPulse 年度报告：收入 ¥\(Int(inc))，支出 ¥\(Int(exp))，净额 ¥\(Int(inc - exp))，订阅每年 ¥\(Int(yearlyTotal))") {
                            Label("分享年度报告", systemImage: "square.and.arrow.up")
                        }
                    }
                    .padding(16).frame(maxWidth: .infinity, alignment: .leading)
                    .background(Color(.secondarySystemGroupedBackground), in: RoundedRectangle(cornerRadius: 18))

                    Text("订阅体检").font(.title3.bold())
                    ForEach(checkupTips, id: \.self) { tip in
                        HStack(alignment: .top, spacing: 10) {
                            Image(systemName: "stethoscope").foregroundStyle(.blue)
                            Text(tip)
                        }
                        .padding(16)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .background(Color.blue.opacity(0.08), in: RoundedRectangle(cornerRadius: 18))
                    }
                }
                .padding(20)
            }
            .navigationTitle("统计")
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("完成") { dismiss() }
                }
            }
        }
    }
}
