import SwiftUI
import SwiftData
import UniformTypeIdentifiers

/// 设置：账单署名、外观（随系统/亮/暗）。
struct SettingsView: View {
    @AppStorage("ownerName") private var ownerName = "浩平"
    @AppStorage("appearance") private var appearance = "system"
    @AppStorage("monthlyBudget") private var monthlyBudget = 0.0
    @Environment(\.modelContext) private var context
    @Query private var subscriptions: [SubscriptionItem]
    @Query private var entries: [LedgerEntry]
    @Query private var cards: [BankCardItem]
    @State private var importing = false
    @State private var message: String?
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            Form {
                Section("账单署名") {
                    TextField("名字", text: $ownerName)
                    Text("月账单顶部会显示这个名字").font(.footnote).foregroundStyle(.secondary)
                }
                Section("外观") {
                    Picker("主题", selection: $appearance) {
                        Text("随系统").tag("system")
                        Text("亮色").tag("light")
                        Text("暗色").tag("dark")
                    }
                    .pickerStyle(.segmented)
                }
                Section("月预算") {
                    HStack {
                        Text("每月支出预算")
                        Spacer()
                        TextField("0 为不设", value: $monthlyBudget, format: .number)
                            .keyboardType(.decimalPad).multilineTextAlignment(.trailing).frame(width: 110)
                    }
                }
                Section("数据备份") {
                    if let url = exportBackup() {
                        ShareLink(item: url) { Label("导出备份文件", systemImage: "square.and.arrow.up") }
                    }
                    Button { importing = true } label: {
                        Label("导入备份恢复", systemImage: "square.and.arrow.down")
                    }
                    if let message { Text(message).font(.footnote).foregroundStyle(.green) }
                    Text("备份含订阅、收支、银行卡尾号，不含完整卡号").font(.footnote).foregroundStyle(.secondary)
                }
                Section {
                    Text("PayPulse · Muse 代记账").font(.footnote).foregroundStyle(.secondary)
                }
            }
            .navigationTitle("设置")
            .toolbar { ToolbarItem(placement: .confirmationAction) { Button("完成") { dismiss() } } }
            .fileImporter(isPresented: $importing, allowedContentTypes: [.json]) { result in
                if case .success(let url) = result { importBackup(url) }
            }
        }
    }

    private func exportBackup() -> URL? {
        let obj: [String: Any] = [
            "subs": subscriptions.map { ["name": $0.name, "plan": $0.planName, "amount": $0.amount,
                "cycle": $0.cycle, "category": $0.category, "pay": $0.paymentLabel,
                "nextDate": $0.nextChargeDate.timeIntervalSince1970] },
            "entries": entries.map { ["amount": $0.amount, "kind": $0.kind, "channel": $0.channel,
                "category": $0.category, "note": $0.note, "date": $0.date.timeIntervalSince1970] },
            "cards": cards.map { ["bank": $0.bankName, "kind": $0.kind, "last4": $0.last4, "holder": $0.holderName] },
        ]
        guard let data = try? JSONSerialization.data(withJSONObject: obj, options: [.prettyPrinted]) else { return nil }
        let url = FileManager.default.temporaryDirectory.appendingPathComponent("PayPulse-备份.json")
        try? data.write(to: url)
        return url
    }

    private func importBackup(_ url: URL) {
        guard url.startAccessingSecurityScopedResource(),
              let data = try? Data(contentsOf: url),
              let obj = try? JSONSerialization.jsonObject(with: data) as? [String: Any] else {
            message = "导入失败，文件不对"; return
        }
        defer { url.stopAccessingSecurityScopedResource() }
        var count = 0
        for s in obj["subs"] as? [[String: Any]] ?? [] {
            let item = SubscriptionItem(name: s["name"] as? String ?? "", planName: s["plan"] as? String ?? "",
                amount: s["amount"] as? Double ?? 0,
                nextChargeDate: Date(timeIntervalSince1970: s["nextDate"] as? Double ?? Date().timeIntervalSince1970),
                paymentLabel: s["pay"] as? String ?? "", category: s["category"] as? String ?? "")
            item.cycle = s["cycle"] as? String ?? "monthly"
            context.insert(item)
            count += 1
        }
        for e in obj["entries"] as? [[String: Any]] ?? [] {
            context.insert(LedgerEntry(amount: e["amount"] as? Double ?? 0, kind: e["kind"] as? String ?? "expense",
                channel: e["channel"] as? String ?? "", category: e["category"] as? String ?? "",
                note: e["note"] as? String ?? "",
                date: Date(timeIntervalSince1970: e["date"] as? Double ?? Date().timeIntervalSince1970), source: "backup"))
            count += 1
        }
        try? context.save()
        message = "导入完成，新增 \(count) 条"
    }
}
