import SwiftUI
import SwiftData
import PhotosUI
import Vision
import UniformTypeIdentifiers

/// 微信 / 支付宝 / 银行卡收支记录。
/// iOS 不允许读取其他 App 账单，自动入账靠：账单文件导入 + 截图识别 + 手动记一笔。
struct LedgerView: View {
    @Query(sort: \LedgerEntry.date, order: .reverse) private var entries: [LedgerEntry]
    @Environment(\.modelContext) private var context
    @State private var showingAdd = false
    @State private var showingImporter = false
    @State private var photoItem: PhotosPickerItem?
    @State private var importMessage: String?
    @State private var showingSyncSettings = false
    @State private var showingBill = false
    @State private var showingSettings = false
    @State private var editingEntry: LedgerEntry?
    @State private var deletingEntry: LedgerEntry?
    @AppStorage(SyncService.tokenKey) private var syncToken = ""
    @AppStorage("monthlyBudget") private var monthlyBudget = 0.0

    private var monthEntries: [LedgerEntry] {
        let cal = Calendar.current
        let now = cal.dateComponents([.year, .month], from: Date())
        return entries.filter {
            let c = cal.dateComponents([.year, .month], from: $0.date)
            return c.year == now.year && c.month == now.month
        }
    }

    private var income: Double { monthEntries.filter { $0.kind == "income" }.reduce(0) { $0 + $1.amount } }
    private var expense: Double { monthEntries.filter { $0.kind == "expense" }.reduce(0) { $0 + $1.amount } }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 18) {
                HStack {
                    Text("收支记录").font(.largeTitle.bold())
                    Spacer()
                    Button { showingSettings = true } label: {
                        Image(systemName: "gearshape").font(.system(size: 24))
                    }
                    .sheet(isPresented: $showingSettings) { SettingsView() }
                    Button { showingAdd = true } label: {
                        Image(systemName: "plus.circle.fill").font(.system(size: 30))
                    }
                }

                VStack(alignment: .leading, spacing: 10) {
                    Text("本月净额").font(.subheadline).opacity(0.85)
                    Text("¥\(income - expense, specifier: "%.2f")")
                        .font(.system(size: 42, weight: .bold))
                    HStack(spacing: 28) {
                        VStack(alignment: .leading) {
                            Text("收入").font(.caption).opacity(0.85)
                            Text("+¥\(income, specifier: "%.0f")").font(.headline)
                        }
                        VStack(alignment: .leading) {
                            Text("支出").font(.caption).opacity(0.85)
                            Text("-¥\(expense, specifier: "%.0f")").font(.headline)
                        }
                    }
                }
                .foregroundStyle(.white)
                .padding(22)
                .frame(maxWidth: .infinity, alignment: .leading)
                .background(
                    LinearGradient(colors: [Color(red: 0.05, green: 0.55, blue: 0.40),
                                            Color(red: 0.10, green: 0.75, blue: 0.55)],
                                   startPoint: .topLeading, endPoint: .bottomTrailing),
                    in: RoundedRectangle(cornerRadius: 26))

                if monthlyBudget > 0 {
                    let over = expense > monthlyBudget
                    Text(over ? "本月支出 ¥\(Int(expense))，已超预算 ¥\(Int(monthlyBudget))"
                              : "本月预算 ¥\(Int(monthlyBudget))，还剩 ¥\(Int(monthlyBudget - expense))")
                        .font(.subheadline.bold()).foregroundStyle(over ? .red : .green)
                        .padding(12).frame(maxWidth: .infinity, alignment: .leading)
                        .background((over ? Color.red : Color.green).opacity(0.10), in: RoundedRectangle(cornerRadius: 14))
                }

                HStack(spacing: 12) {
                    channelCard("微信", color: .green)
                    channelCard("支付宝", color: .blue)
                    channelCard("银行卡", color: .indigo)
                }

                HStack(spacing: 12) {
                    Button {
                        showingImporter = true
                    } label: {
                        Label("导入账单文件", systemImage: "doc.badge.plus")
                            .font(.subheadline.bold())
                            .frame(maxWidth: .infinity).padding(.vertical, 12)
                            .background(Color(.secondarySystemGroupedBackground), in: RoundedRectangle(cornerRadius: 14))
                    }
                    PhotosPicker(selection: $photoItem, matching: .images) {
                        Label("截图识别入账", systemImage: "text.viewfinder")
                            .font(.subheadline.bold())
                            .frame(maxWidth: .infinity).padding(.vertical, 12)
                            .background(Color(.secondarySystemGroupedBackground), in: RoundedRectangle(cornerRadius: 14))
                    }
                }
                HStack(spacing: 10) {
                    Button {
                        if syncToken.isEmpty {
                            showingSyncSettings = true
                        } else {
                            Task { importMessage = await SyncService.sync(context: context) }
                        }
                    } label: {
                        Label(syncToken.isEmpty ? "Muse 同步设置（粘贴一次令牌）" : "Muse 同步已开启，点此立即同步",
                              systemImage: "sparkles")
                            .font(.subheadline.bold())
                            .frame(maxWidth: .infinity).padding(.vertical, 12)
                            .background(Color.purple.opacity(0.12), in: RoundedRectangle(cornerRadius: 14))
                            .foregroundStyle(.purple)
                    }
                    if !syncToken.isEmpty {
                        Button { showingSyncSettings = true } label: {
                            Image(systemName: "gearshape")
                                .font(.headline)
                                .padding(12)
                                .background(Color.purple.opacity(0.12), in: RoundedRectangle(cornerRadius: 14))
                                .foregroundStyle(.purple)
                        }
                    }
                }
                Text("每天在 Muse 里报账，打开这里自动入账；也可以导入微信/支付宝账单文件或截图识别。")
                    .font(.footnote).foregroundStyle(.secondary)

                if let importMessage {
                    Text(importMessage)
                        .font(.subheadline)
                        .padding(12)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .background(Color.green.opacity(0.12), in: RoundedRectangle(cornerRadius: 14))
                }

                Button {
                    showingBill = true
                } label: {
                    Label("本月账单 · 导出 PDF / 图片", systemImage: "doc.richtext")
                        .font(.subheadline.bold())
                        .frame(maxWidth: .infinity).padding(.vertical, 14)
                        .background(Color.blue.opacity(0.12), in: RoundedRectangle(cornerRadius: 14))
                        .foregroundStyle(.blue)
                }
                .sheet(isPresented: $showingBill) { MonthlyBillView() }

                Text("最近记录").font(.title3.bold())
                if entries.isEmpty {
                    Text("还没有记录，点右上角加号记一笔").foregroundStyle(.secondary)
                }
                ForEach(entries) { entry in
                  SwipeRow(onEdit: { editingEntry = entry }, onDelete: { deletingEntry = entry }) {
                    HStack(spacing: 14) {
                        ServiceIconView(name: entry.channel, size: 44)
                        VStack(alignment: .leading, spacing: 2) {
                            Text(entry.note.isEmpty ? entry.category : entry.note).font(.headline)
                            Text("\(entry.channel) · \(entry.category) · \(entry.date.formatted(.dateTime.month().day().locale(Locale(identifier: "zh_CN"))))")
                                .font(.subheadline).foregroundStyle(.secondary)
                        }
                        Spacer()
                        Text("\(entry.kind == "income" ? "+" : "-")¥\(entry.amount, specifier: "%.0f")")
                            .font(.headline)
                            .foregroundStyle(entry.kind == "income" ? .green : .primary)
                    }
                    .padding(14)
                    .background(Color(.secondarySystemGroupedBackground), in: RoundedRectangle(cornerRadius: 20))
                  }
                }
            }
            .padding(.horizontal, 20)
            .padding(.top, 16)
            .padding(.bottom, 110)
        }
        .sheet(isPresented: $showingAdd) { AddLedgerEntryView() }
        .sheet(item: $editingEntry) { entry in EditLedgerEntryView(entry: entry) }
        .alert("删除这条记录？", isPresented: Binding(
            get: { deletingEntry != nil }, set: { if !$0 { deletingEntry = nil } })) {
            Button("取消", role: .cancel) { deletingEntry = nil }
            Button("删除", role: .destructive) {
                if let e = deletingEntry { rememberDeletedSyncID(e.syncID); context.delete(e); try? context.save() }
                deletingEntry = nil
            }
        } message: { Text("删除后不可恢复") }
        .sheet(isPresented: $showingSyncSettings) {
            SyncSettingsView { message in importMessage = message }
        }
        .task {
            if !syncToken.isEmpty {
                importMessage = await SyncService.sync(context: context)
            }
        }
        .fileImporter(isPresented: $showingImporter,
                      allowedContentTypes: [.commaSeparatedText, .plainText, .data]) { result in
            if case .success(let url) = result { importBillFile(url) }
        }
        .onChange(of: photoItem) { _, item in
            guard let item else { return }
            Task { await recognizeScreenshot(item) }
        }
    }

    private func channelCard(_ channel: String, color: Color) -> some View {
        let inc = monthEntries.filter { $0.channel == channel && $0.kind == "income" }.reduce(0) { $0 + $1.amount }
        let exp = monthEntries.filter { $0.channel == channel && $0.kind == "expense" }.reduce(0) { $0 + $1.amount }
        return VStack(alignment: .leading, spacing: 4) {
            HStack(spacing: 6) {
                Circle().fill(color).frame(width: 10, height: 10)
                Text(channel).font(.subheadline.bold())
            }
            Text("收 ¥\(inc, specifier: "%.0f")").font(.caption).foregroundStyle(.green)
            Text("支 ¥\(exp, specifier: "%.0f")").font(.caption).foregroundStyle(.secondary)
        }
        .padding(14)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Color(.secondarySystemGroupedBackground), in: RoundedRectangle(cornerRadius: 18))
    }

    /// 导入微信/支付宝导出的账单文件（CSV/TXT），逐行提取金额自动入账。
    private func importBillFile(_ url: URL) {
        guard url.startAccessingSecurityScopedResource() else { return }
        defer { url.stopAccessingSecurityScopedResource() }
        guard let data = try? Data(contentsOf: url) else { return }
        let gbk = String.Encoding(rawValue: CFStringConvertEncodingToNSStringEncoding(CFStringEncoding(CFStringEncodings.GB_18030_2000.rawValue)))
        let text = String(data: data, encoding: .utf8) ?? String(data: data, encoding: gbk) ?? ""
        let channel = text.contains("支付宝") || url.lastPathComponent.contains("alipay") ? "支付宝" : "微信"
        var count = 0
        for line in text.split(separator: "\n") {
            let s = String(line)
            guard let amount = BillParser.amount(in: s), amount > 0 else { continue }
            let isIncome = s.contains("收入") || s.contains("收款") || s.contains("退款")
            let entry = LedgerEntry(amount: amount, kind: isIncome ? "income" : "expense",
                                    channel: channel, category: "账单导入",
                                    note: String(s.prefix(24)), source: "import")
            context.insert(entry)
            count += 1
        }
        importMessage = count > 0 ? "已从账单文件自动入账 \(count) 笔（\(channel)）" : "没识别到金额，请确认是微信/支付宝导出的账单文件"
    }

    /// 截图识别：Vision OCR 提取金额，按收款/付款关键词判断收支。
    private func recognizeScreenshot(_ item: PhotosPickerItem) async {
        guard let data = try? await item.loadTransferable(type: Data.self),
              let image = UIImage(data: data),
              let cgImage = image.cgImage else { return }
        let request = VNRecognizeTextRequest()
        request.recognitionLanguages = ["zh-Hans", "en-US"]
        request.recognitionLevel = .accurate
        let handler = VNImageRequestHandler(cgImage: cgImage)
        try? handler.perform([request])
        let text = (request.results ?? [])
            .compactMap { $0.topCandidates(1).first?.string }
            .joined(separator: "\n")
        guard let amount = BillParser.amount(in: text) else {
            importMessage = "截图里没识别到金额，换一张收款/付款结果截图试试"
            return
        }
        let isIncome = text.contains("收款") || text.contains("到账") || text.contains("收入")
        let channel = text.contains("支付宝") ? "支付宝" : "微信"
        let entry = LedgerEntry(amount: amount, kind: isIncome ? "income" : "expense",
                                channel: channel, category: "截图识别",
                                note: isIncome ? "截图收款" : "截图付款", source: "ocr")
        context.insert(entry)
        importMessage = "已识别入账：\(channel)\(isIncome ? "收入" : "支出") ¥\(String(format: "%.2f", amount))"
    }
}

enum BillParser {
    static func amount(in text: String) -> Double? {
        let pattern = #"[¥￥]?\s*([0-9]{1,3}(?:,[0-9]{3})*(?:\.[0-9]{1,2})?|[0-9]+(?:\.[0-9]{1,2})?)"#
        guard let regex = try? NSRegularExpression(pattern: pattern) else { return nil }
        let range = NSRange(text.startIndex..., in: text)
        let matches = regex.matches(in: text, range: range)
        var best: Double?
        for m in matches where m.numberOfRanges > 1 {
            if let r = Range(m.range(at: 1), in: text) {
                let value = Double(text[r].replacingOccurrences(of: ",", with: ""))
                if let value, value > 0, value < 1_000_000 {
                    if best == nil || value > best! { best = value }
                }
            }
        }
        return best
    }
}

struct AddLedgerEntryView: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(\.modelContext) private var context
    @State private var kind = "income"
    @State private var channel = "微信"
    @State private var amountText = ""
    @State private var category = "经营收款"
    @State private var note = ""
    @Query(sort: \SubscriptionItem.nextChargeDate) private var subscriptions: [SubscriptionItem]
    @State private var paidSub: SubscriptionItem?

    var body: some View {
        NavigationStack {
            Form {
                Section("待付款（快到期）") {
                    let soon = subscriptions.filter { Theme.daysUntil($0.nextChargeDate) <= 7 && !$0.isPaused }
                    if soon.isEmpty { Text("7 天内没有待付款").foregroundStyle(.secondary) }
                    ForEach(soon) { sub in
                        Button {
                            paidSub = sub
                            kind = "expense"
                            amountText = String(format: "%.2f", sub.amount)
                            note = sub.name
                            category = sub.category.isEmpty ? "其他" : sub.category
                            channel = sub.paymentLabel.contains("微信") ? "微信"
                                : sub.paymentLabel.contains("支付宝") ? "支付宝" : "银行卡"
                        } label: {
                            HStack {
                                ServiceIconView(name: sub.name, size: 36)
                                VStack(alignment: .leading) {
                                    Text(sub.name).foregroundStyle(.primary)
                                    Text(Theme.daysText(sub.nextChargeDate)).font(.caption).foregroundStyle(.secondary)
                                }
                                Spacer()
                                Text("¥\(sub.amount, specifier: "%.0f")").foregroundStyle(.primary)
                                if paidSub?.id == sub.id {
                                    Image(systemName: "checkmark.circle.fill").foregroundStyle(.green)
                                }
                            }
                        }
                    }
                }
                Picker("类型", selection: $kind) {
                    Text("收入").tag("income")
                    Text("支出").tag("expense")
                }
                .pickerStyle(.segmented)
                Section {
                    Picker("渠道", selection: $channel) {
                        ForEach(["微信", "支付宝", "银行卡", "现金"], id: \.self) { Text($0).tag($0) }
                    }
                    TextField("金额", text: $amountText).keyboardType(.decimalPad)
                    Picker("分类", selection: $category) {
                        ForEach(["经营收款", "个人收款", "进货", "餐饮", "房租", "水费", "电费", "燃气费", "宽带费", "话费", "物业费", "交通", "购物", "医疗", "其他"], id: \.self) { Text($0).tag($0) }
                    }
                    TextField("备注", text: $note)
                }
            }
            .navigationTitle("记一笔")
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("取消") { dismiss() } }
                ToolbarItem(placement: .confirmationAction) {
                    Button("保存") {
                        if let sub = paidSub {
                            let cal = Calendar.current
                            switch sub.cycle {
                            case "yearly": sub.nextChargeDate = cal.date(byAdding: .year, value: 1, to: sub.nextChargeDate) ?? sub.nextChargeDate
                            case "weekly": sub.nextChargeDate = cal.date(byAdding: .day, value: 7, to: sub.nextChargeDate) ?? sub.nextChargeDate
                            default: sub.nextChargeDate = cal.date(byAdding: .month, value: 1, to: sub.nextChargeDate) ?? sub.nextChargeDate
                            }
                        }
                        let entry = LedgerEntry(amount: Double(amountText) ?? 0, kind: kind,
                                                channel: channel, category: category, note: note)
                        context.insert(entry)
                        dismiss()
                    }
                    .disabled(Double(amountText) == nil)
                }
            }
        }
    }
}


struct SyncSettingsView: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(\.modelContext) private var context
    @AppStorage(SyncService.tokenKey) private var syncToken = ""
    @AppStorage("monthlyBudget") private var monthlyBudget = 0.0
    @State private var tokenInput = ""
    var onSync: (String) -> Void

    var body: some View {
        NavigationStack {
            Form {
                Section("Muse 同步") {
                    Text("在 GitHub 创建一个只读令牌（只给 KouFeiQian-iOS 仓库 Contents 读取权限），粘贴到这里。之后你每天在 Muse 里报账，打开收支页自动入账。令牌只存在你手机里。")
                        .font(.footnote).foregroundStyle(.secondary)
                    SecureField("粘贴 GitHub 只读令牌", text: $tokenInput)
                    Button("保存并立即同步") {
                        if !tokenInput.isEmpty { syncToken = tokenInput }
                        Task {
                            let message = await SyncService.sync(context: context)
                            onSync(message)
                            dismiss()
                        }
                    }
                }
            }
            .navigationTitle("Muse 同步设置")
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("取消") { dismiss() } }
            }
        }
    }
}


struct EditLedgerEntryView: View {
    @Bindable var entry: LedgerEntry
    @Environment(\.dismiss) private var dismiss
    @Environment(\.modelContext) private var context
    @State private var amountText = ""
    private let channels = ["微信", "支付宝", "银行卡", "现金"]
    private let categories = ["经营收款", "个人收款", "进货", "餐饮", "房租", "水费", "电费", "燃气费", "宽带费", "话费", "物业费", "交通", "购物", "医疗", "其他"]

    var body: some View {
        NavigationStack {
            Form {
                Picker("类型", selection: $entry.kind) {
                    Text("收入").tag("income"); Text("支出").tag("expense")
                }.pickerStyle(.segmented)
                TextField("金额", text: $amountText).keyboardType(.decimalPad)
                Picker("渠道", selection: $entry.channel) {
                    ForEach(channels, id: \.self) { Text($0).tag($0) }
                }
                Picker("分类", selection: $entry.category) {
                    ForEach(categories, id: \.self) { Text($0).tag($0) }
                }
                TextField("备注", text: $entry.note)
                DatePicker("日期", selection: $entry.date, displayedComponents: .date)
            }
            .navigationTitle("编辑记录")
            .onAppear { amountText = String(format: "%.2f", entry.amount) }
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("取消") { dismiss() } }
                ToolbarItem(placement: .confirmationAction) {
                    Button("保存") {
                        entry.amount = Double(amountText) ?? entry.amount
                        try? context.save()
                        dismiss()
                    }
                }
            }
        }
    }
}
