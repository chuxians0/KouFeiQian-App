import SwiftUI
import SwiftData

/// 添加订阅：国内服务预置 + 绑扣款卡 + 提醒 + 试用。
struct AddSubscriptionView: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(\.modelContext) private var context
    @Query(sort: \BankCardItem.createdAt) private var cards: [BankCardItem]

    @State private var name = ""
    @State private var planName = ""
    @State private var amountText = ""
    @State private var cycle = "monthly"
    @State private var category = "其他"
    @State private var paymentLabel = "微信支付"
    @State private var nextDate = Date()
    @State private var remindDays = 1
    @State private var isTrial = false
    @State private var trialEnd = Date()

    private let presets: [(String, String, String)] = [
        ("网易云音乐", "黑胶VIP", "音乐"), ("汽水音乐", "会员", "音乐"),
        ("iCloud+", "200GB", "云服务"), ("88VIP", "年卡", "购物"),
        ("京东PLUS", "年卡", "购物"), ("美团神会员", "月卡", "生活"),
        ("哔哩哔哩", "大会员", "视频"), ("腾讯视频", "VIP", "视频"),
        ("爱奇艺", "黄金VIP", "视频"), ("ChatGPT", "Plus", "AI工具"),
        ("房租", "每月", "住房"), ("水费", "每月", "住房"), ("电费", "每月", "住房"),
        ("燃气费", "每月", "住房"), ("宽带费", "每月", "住房"), ("话费", "每月", "生活"),
        ("物业费", "每月", "住房"),
    ]

    private var paymentOptions: [String] {
        cards.map { "\($0.bankName) · 尾号\($0.last4)" } + ["微信支付", "支付宝自动续费", "Apple 账户"]
    }

    var body: some View {
        NavigationStack {
            Form {
                Section("常用服务") {
                    ScrollView(.horizontal, showsIndicators: false) {
                        HStack(spacing: 10) {
                            ForEach(presets, id: \.0) { preset in
                                Button {
                                    name = preset.0
                                    planName = preset.1
                                    category = preset.2
                                } label: {
                                    VStack(spacing: 6) {
                                        ServiceIconView(name: preset.0, size: 52)
                                        Text(preset.0).font(.caption).foregroundStyle(.primary)
                                    }
                                    .frame(width: 72)
                                }
                                .buttonStyle(.plain)
                            }
                        }
                        .padding(.vertical, 4)
                    }
                }
                Section("订阅") {
                    TextField("服务名称", text: $name)
                    TextField("套餐，如：黑胶VIP", text: $planName)
                    TextField("价格，如：15", text: $amountText)
                        .keyboardType(.decimalPad)
                    Picker("周期", selection: $cycle) {
                        Text("每月").tag("monthly")
                        Text("每年").tag("yearly")
                        Text("每周").tag("weekly")
                    }
                    Picker("分类", selection: $category) {
                        ForEach(["音乐", "视频", "购物", "生活", "住房", "云服务", "AI工具", "其他"], id: \.self) {
                            Text($0).tag($0)
                        }
                    }
                    DatePicker("下次扣费", selection: $nextDate, displayedComponents: .date)
                }
                Section("扣款与提醒") {
                    Picker("扣款方式", selection: $paymentLabel) {
                        ForEach(paymentOptions, id: \.self) { Text($0).tag($0) }
                    }
                    Stepper("提前 \(remindDays) 天提醒", value: $remindDays, in: 0...7)
                    Toggle("免费试用中", isOn: $isTrial)
                    if isTrial {
                        DatePicker("试用结束", selection: $trialEnd, displayedComponents: .date)
                    }
                }
            }
            .navigationTitle("添加订阅")
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("取消") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("保存") { save() }
                        .disabled(name.isEmpty || Double(amountText) == nil)
                }
            }
        }
    }

    private func save() {
        let item = SubscriptionItem(
            name: name,
            planName: planName,
            amount: Double(amountText) ?? 0,
            nextChargeDate: nextDate,
            paymentLabel: paymentLabel,
            category: category
        )
        item.cycle = cycle
        item.remindDaysBefore = remindDays
        item.isTrial = isTrial
        item.trialEndDate = isTrial ? trialEnd : nil
        context.insert(item)
        NotificationService.requestAuthorization()
        NotificationService.scheduleSubscriptionReminder(
            name: name, amount: item.amount, chargeDate: nextDate,
            daysBefore: remindDays, paymentLabel: paymentLabel)
        if isTrial {
            NotificationService.scheduleTrialReminder(name: name, trialEndDate: trialEnd)
        }
        dismiss()
    }
}
