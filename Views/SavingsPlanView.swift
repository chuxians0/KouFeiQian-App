import SwiftUI

/// 年度攒钱计划：目标 / 已攒 / 还差 / 剩余天数 / 每天要存。
struct SavingsPlanView: View {
    @AppStorage("savingsTarget") private var target = 50000.0
    @AppStorage("savingsSaved") private var saved = 0.0
    @AppStorage("savingsDeadline") private var deadlineTS = Calendar.current.date(
        from: DateComponents(year: Calendar.current.component(.year, from: Date()) + 1, month: 1, day: 1))!.timeIntervalSince1970
    @State private var editing = false
    @State private var targetText = ""
    @State private var savedText = ""
    @State private var deadline = Date()

    private var remaining: Double { max(0, target - saved) }
    private var daysLeft: Int {
        max(0, Calendar.current.dateComponents([.day], from: Calendar.current.startOfDay(for: Date()),
            to: Calendar.current.startOfDay(for: Date(timeIntervalSince1970: deadlineTS))).day ?? 0)
    }
    private var daily: Double { daysLeft > 0 ? remaining / Double(daysLeft) : remaining }
    private var progress: Double { target > 0 ? min(1, saved / target) : 0 }

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack {
                Text("年度攒钱计划").font(.title3.bold())
                Spacer()
                Button("编辑") {
                    targetText = String(format: "%.0f", target)
                    savedText = String(format: "%.0f", saved)
                    deadline = Date(timeIntervalSince1970: deadlineTS)
                    editing = true
                }
            }
            HStack(alignment: .firstTextBaseline) {
                Text("已攒 ¥\(saved, specifier: "%.0f")").font(.title2.bold()).foregroundStyle(.green)
                Text("/ 目标 ¥\(target, specifier: "%.0f")").foregroundStyle(.secondary)
                Spacer()
                Text("\(Int(progress * 100))%").font(.headline).foregroundStyle(.green)
            }
            ProgressView(value: progress).tint(.green).scaleEffect(y: 2.2)
            HStack(spacing: 0) {
                stat("还差", "¥\(String(format: "%.0f", remaining))")
                stat("剩余时间", "\(daysLeft) 天")
                stat("每天要存", "¥\(String(format: "%.0f", daily))")
            }
            Text("截止 \(Date(timeIntervalSince1970: deadlineTS).formatted(.dateTime.year().month().day().locale(Locale(identifier: "zh_CN"))))，按天平均存就能达成")
                .font(.footnote).foregroundStyle(.secondary)
            HStack(spacing: 10) {
                ForEach([50.0, 100.0, 200.0], id: \.self) { amt in
                    Button("存 ¥\(Int(amt))") { saved += amt }
                        .buttonStyle(.bordered).tint(.green)
                }
            }
        }
        .padding(18)
        .background(Color.green.opacity(0.08), in: RoundedRectangle(cornerRadius: 22))
        .sheet(isPresented: $editing) {
            NavigationStack {
                Form {
                    TextField("目标金额", text: $targetText).keyboardType(.decimalPad)
                    TextField("已攒金额", text: $savedText).keyboardType(.decimalPad)
                    DatePicker("截止日期", selection: $deadline, displayedComponents: .date)
                }
                .navigationTitle("攒钱计划")
                .toolbar {
                    ToolbarItem(placement: .cancellationAction) { Button("取消") { editing = false } }
                    ToolbarItem(placement: .confirmationAction) {
                        Button("保存") {
                            target = Double(targetText) ?? target
                            saved = Double(savedText) ?? saved
                            deadlineTS = deadline.timeIntervalSince1970
                            editing = false
                        }
                    }
                }
            }
            .presentationDetents([.medium])
        }
    }

    private func stat(_ label: String, _ value: String) -> some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(label).font(.caption).foregroundStyle(.secondary)
            Text(value).font(.headline)
        }.frame(maxWidth: .infinity, alignment: .leading)
    }
}
