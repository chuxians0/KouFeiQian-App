import SwiftUI
import SwiftData

/// 本月账单：明细渲染 + 导出图片 / PDF。
struct MonthlyBillView: View {
    @Query(sort: \LedgerEntry.date) private var entries: [LedgerEntry]
    @Query(sort: \SubscriptionItem.nextChargeDate) private var subscriptions: [SubscriptionItem]
    @Environment(\.dismiss) private var dismiss
    @AppStorage("ownerName") private var ownerName = "浩平"

    private var monthEntries: [LedgerEntry] {
        entries.filter { Calendar.current.isDate($0.date, equalTo: Date(), toGranularity: .month) }
    }
    private var income: Double { monthEntries.filter { $0.kind == "income" }.reduce(0) { $0 + $1.amount } }
    private var expense: Double { monthEntries.filter { $0.kind == "expense" }.reduce(0) { $0 + $1.amount } }

    var body: some View {
        NavigationStack {
            ScrollView { billContent }
                .navigationTitle("本月账单")
                .toolbar {
                    ToolbarItem(placement: .cancellationAction) { Button("关闭") { dismiss() } }
                    ToolbarItem(placement: .confirmationAction) {
                        Menu {
                            if let img = renderImage() {
                                ShareLink(item: Image(uiImage: img), preview: SharePreview("PayPulse 月账单", image: Image(uiImage: img))) {
                                    Label("导出图片", systemImage: "photo")
                                }
                            }
                            if let url = renderPDF() {
                                ShareLink(item: url) { Label("导出 PDF", systemImage: "doc.richtext") }
                            }
                        } label: { Label("导出", systemImage: "square.and.arrow.up") }
                    }
                }
        }
    }

    private var billContent: some View {
        VStack(alignment: .leading, spacing: 18) {
            VStack(alignment: .leading, spacing: 6) {
                Text("PayPulse").font(.headline).foregroundStyle(.white.opacity(0.85))
                Text(Date(), format: .dateTime.year().month(.wide)).font(.largeTitle.bold()).foregroundStyle(.white)
                Text("\(ownerName) · 本月账单").foregroundStyle(.white.opacity(0.85))
                Text("本月净额").foregroundStyle(.white.opacity(0.85))
                Text("¥\(income - expense, specifier: "%.2f")").font(.system(size: 44, weight: .bold)).foregroundStyle(.white)
                HStack(spacing: 28) {
                    Text("总收入 +¥\(income, specifier: "%.2f")")
                    Text("总支出 -¥\(expense, specifier: "%.2f")")
                }.font(.headline).foregroundStyle(.white)
            }
            .padding(24).frame(maxWidth: .infinity, alignment: .leading)
            .background(LinearGradient(colors: [.blue, .purple], startPoint: .topLeading, endPoint: .bottomTrailing),
                        in: RoundedRectangle(cornerRadius: 28))

            categoryBars
            channelAndFixed
            section("收入明细", monthEntries.filter { $0.kind == "income" }, .green, "+")
            section("支出明细", monthEntries.filter { $0.kind == "expense" }, .orange, "-")

            Text("订阅清单").font(.title3.bold())
            ForEach(subscriptions) { item in
                HStack {
                    ServiceIconView(name: item.name, size: 40)
                    VStack(alignment: .leading) {
                        Text(item.name).font(.headline)
                        Text("\(item.nextChargeDate.formatted(.dateTime.month().day().locale(Locale(identifier: "zh_CN")))) · \(item.paymentLabel)")
                            .font(.subheadline).foregroundStyle(.secondary)
                    }
                    Spacer()
                    Text("¥\(item.amount, specifier: "%.2f")").font(.headline)
                }
                .padding(14)
                .background(Color(.secondarySystemGroupedBackground), in: RoundedRectangle(cornerRadius: 18))
            }
            Text("PayPulse · Muse 代记账生成").font(.footnote).foregroundStyle(.secondary)
                .frame(maxWidth: .infinity)
        }
        .padding(20)
        .background(Color(.systemGroupedBackground))
    }

    private var categoryBars: some View {
        let cats = ["进货", "房租", "水费", "电费", "燃气费", "宽带费", "餐饮", "其他"]
        let maxV = max(1, cats.map { c in monthEntries.filter { $0.kind == "expense" && $0.category == c }.reduce(0) { $0 + $1.amount } }.max() ?? 1)
        return VStack(alignment: .leading, spacing: 10) {
            Text("支出分类").font(.title3.bold())
            ForEach(cats, id: \.self) { c in
                let v = monthEntries.filter { $0.kind == "expense" && $0.category == c }.reduce(0) { $0 + $1.amount }
                HStack {
                    Text(c).frame(width: 64, alignment: .leading)
                    GeometryReader { geo in
                        ZStack(alignment: .leading) {
                            Capsule().fill(Color.gray.opacity(0.15))
                            Capsule().fill(Color.red.opacity(0.8)).frame(width: geo.size.width * v / maxV)
                        }
                    }.frame(height: 12)
                    Text("¥\(v, specifier: "%.0f")").bold().frame(width: 64, alignment: .trailing)
                }.font(.subheadline)
            }
        }
        .padding(16)
        .background(Color(.secondarySystemGroupedBackground), in: RoundedRectangle(cornerRadius: 20))
    }

    private var channelAndFixed: some View {
        HStack(alignment: .top, spacing: 12) {
            VStack(alignment: .leading, spacing: 10) {
                Text("渠道分布").font(.headline)
                ForEach(["现金", "微信", "支付宝", "银行卡"], id: \.self) { ch in
                    let net = monthEntries.filter { $0.channel == ch }.reduce(0) { $0 + ($1.kind == "income" ? $1.amount : -$1.amount) }
                    HStack { Text(ch); Spacer(); Text(net >= 0 ? "+¥\(net, specifier: "%.0f")" : "-¥\(-net, specifier: "%.0f")").bold() }
                        .font(.subheadline)
                }
            }
            .padding(16).frame(maxWidth: .infinity, alignment: .leading)
            .background(Color(.secondarySystemGroupedBackground), in: RoundedRectangle(cornerRadius: 20))
            VStack(alignment: .leading, spacing: 10) {
                Text("固定消费").font(.headline)
                ForEach(subscriptions.filter { ["住房", "生活"].contains($0.category) }) { item in
                    HStack { Text(item.name); Spacer(); Text("¥\(item.amount, specifier: "%.0f")").bold() }.font(.subheadline)
                }
                if subscriptions.filter({ ["住房", "生活"].contains($0.category) }).isEmpty {
                    Text("添加房租/水电等订阅后显示").font(.caption).foregroundStyle(.secondary)
                }
            }
            .padding(16).frame(maxWidth: .infinity, alignment: .leading)
            .background(Color(.secondarySystemGroupedBackground), in: RoundedRectangle(cornerRadius: 20))
        }
    }

    private func section(_ title: String, _ rows: [LedgerEntry], _ color: Color, _ sign: String) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            Text(title).font(.title3.bold())
            if rows.isEmpty { Text("暂无").foregroundStyle(.secondary) }
            ForEach(rows) { entry in
                HStack {
                    Circle().fill(color).frame(width: 40, height: 40)
                        .overlay { Text(String((entry.note.isEmpty ? entry.category : entry.note).prefix(1))).bold().foregroundStyle(.white) }
                    VStack(alignment: .leading) {
                        Text(entry.note.isEmpty ? entry.category : entry.note).font(.headline)
                        Text("\(entry.channel) · \(entry.category) · \(entry.date.formatted(.dateTime.month().day().locale(Locale(identifier: "zh_CN"))))")
                            .font(.subheadline).foregroundStyle(.secondary)
                    }
                    Spacer()
                    Text("\(sign)¥\(entry.amount, specifier: "%.2f")").font(.headline).foregroundStyle(color)
                }
                .padding(14)
                .background(Color(.secondarySystemGroupedBackground), in: RoundedRectangle(cornerRadius: 18))
            }
        }
    }

    @MainActor private func renderImage() -> UIImage? {
        let renderer = ImageRenderer(content: billContent.frame(width: 390))
        renderer.scale = 3
        return renderer.uiImage
    }

    @MainActor private func renderPDF() -> URL? {
        guard let image = renderImage() else { return nil }
        let page = CGRect(x: 0, y: 0, width: 595, height: 842)
        let data = UIGraphicsPDFRenderer(bounds: page).pdfData { ctx in
            ctx.beginPage()
            let scale = min(page.width / image.size.width, page.height / image.size.height)
            let size = CGSize(width: image.size.width * scale, height: image.size.height * scale)
            image.draw(in: CGRect(x: (page.width - size.width) / 2, y: 24, width: size.width, height: size.height))
        }
        let url = FileManager.default.temporaryDirectory.appendingPathComponent("PayPulse-月账单.pdf")
        try? data.write(to: url)
        return url
    }
}
