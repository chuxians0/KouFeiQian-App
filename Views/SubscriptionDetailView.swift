import SwiftUI
import SwiftData

/// 订阅详情：品牌色头图 + 信息行 + 暂停/删除。
struct SubscriptionDetailView: View {
    @Bindable var item: SubscriptionItem
    @Environment(\.dismiss) private var dismiss
    @Environment(\.modelContext) private var context
    @State private var showingDeleteConfirm = false
    @State private var showingEdit = false

    var body: some View {
        ScrollView {
            VStack(spacing: 18) {
                VStack(alignment: .leading, spacing: 10) {
                    HStack {
                        ServiceIconView(name: item.name, size: 56)
                        VStack(alignment: .leading, spacing: 2) {
                            Text(item.name).font(.title2.bold())
                            Text(item.planName).opacity(0.9)
                        }
                        Spacer()
                        Text(Theme.daysText(item.nextChargeDate))
                            .font(.subheadline.bold())
                            .padding(.horizontal, 12).padding(.vertical, 6)
                            .background(.white.opacity(0.28), in: Capsule())
                    }
                    Text("¥\(item.amount, specifier: "%.2f")")
                        .font(.system(size: 40, weight: .bold))
                }
                .foregroundStyle(.white)
                .padding(22)
                .frame(maxWidth: .infinity, alignment: .leading)
                .background(
                    LinearGradient(colors: Theme.serviceColors(item.name),
                                   startPoint: .topLeading, endPoint: .bottomTrailing),
                    in: RoundedRectangle(cornerRadius: 28))

                VStack(spacing: 0) {
                    infoRow("下次扣款", item.nextChargeDate.formatted(date: .long, time: .omitted))
                    Divider()
                    infoRow("扣款方式", item.paymentLabel)
                    Divider()
                    infoRow("周期", cycleText)
                    Divider()
                    infoRow("提前提醒", "\(item.remindDaysBefore) 天")
                    Divider()
                    infoRow("分类", item.category.isEmpty ? "其他" : item.category)
                    if item.isTrial, let end = item.trialEndDate {
                        Divider()
                        infoRow("试用结束", end.formatted(date: .long, time: .omitted))
                    }
                }
                .padding(.horizontal, 18)
                .background(Color(.secondarySystemGroupedBackground), in: RoundedRectangle(cornerRadius: 22))

                Button {
                    showingEdit = true
                } label: {
                    Text("编辑订阅")
                        .font(.headline)
                        .frame(maxWidth: .infinity).padding(.vertical, 14)
                        .background(Color.blue.opacity(0.12), in: RoundedRectangle(cornerRadius: 16))
                        .foregroundStyle(.blue)
                        .contentShape(RoundedRectangle(cornerRadius: 16))
                }
                .buttonStyle(.plain)

                Button {
                    item.isPaused.toggle()
                    try? context.save()
                } label: {
                    Text(item.isPaused ? "恢复订阅" : "暂停订阅")
                        .font(.headline)
                        .frame(maxWidth: .infinity).padding(.vertical, 14)
                        .background(Color.orange.opacity(0.15), in: RoundedRectangle(cornerRadius: 16))
                        .foregroundStyle(.orange)
                        .contentShape(RoundedRectangle(cornerRadius: 16))
                }
                .buttonStyle(.plain)

                Button(role: .destructive) {
                    showingDeleteConfirm = true
                } label: {
                    Text("删除订阅")
                        .font(.headline)
                        .frame(maxWidth: .infinity).padding(.vertical, 14)
                        .background(Color.red.opacity(0.10), in: RoundedRectangle(cornerRadius: 16))
                }
            }
            .padding(20)
        }
        .background(Color(.systemGroupedBackground))
        .sheet(isPresented: $showingEdit) { EditSubscriptionView(item: item) }
        .alert("删除这个订阅？", isPresented: $showingDeleteConfirm) {
            Button("取消", role: .cancel) {}
            Button("删除", role: .destructive) {
                context.delete(item)
                try? context.save()
                dismiss()
            }
        } message: {
            Text("删除后不可恢复")
        }
    }

    private var cycleText: String {
        switch item.cycle {
        case "yearly": return "每年"
        case "weekly": return "每周"
        default: return "每月"
        }
    }

    private func infoRow(_ title: String, _ value: String) -> some View {
        HStack {
            Text(title).foregroundStyle(.secondary)
            Spacer()
            Text(value).font(.headline)
        }
        .padding(.vertical, 14)
    }
}


struct EditSubscriptionView: View {
    @Bindable var item: SubscriptionItem
    @Environment(\.dismiss) private var dismiss
    @Environment(\.modelContext) private var context
    @State private var amountText = ""

    var body: some View {
        NavigationStack {
            Form {
                TextField("服务名称", text: $item.name)
                TextField("套餐", text: $item.planName)
                TextField("价格", text: $amountText).keyboardType(.decimalPad)
                Picker("周期", selection: $item.cycle) {
                    Text("每月").tag("monthly"); Text("每年").tag("yearly"); Text("每周").tag("weekly")
                }
                DatePicker("下次扣费", selection: $item.nextChargeDate, displayedComponents: .date)
                TextField("扣款方式", text: $item.paymentLabel)
                Stepper("提前 \(item.remindDaysBefore) 天提醒", value: $item.remindDaysBefore, in: 0...7)
            }
            .navigationTitle("编辑订阅")
            .onAppear { amountText = String(format: "%.2f", item.amount) }
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("取消") { dismiss() } }
                ToolbarItem(placement: .confirmationAction) {
                    Button("保存") {
                        item.amount = Double(amountText) ?? item.amount
                        try? context.save()
                        dismiss()
                    }
                }
            }
        }
    }
}
