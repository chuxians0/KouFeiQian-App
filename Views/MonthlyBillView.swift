import SwiftUI
import SwiftData

/// 本月账单：明细渲染 + 导出图片 / PDF。
struct MonthlyBillView: View {
    @Query(sort: \LedgerEntry.date) private var entries: [LedgerEntry]
    @Query(sort: \SubscriptionItem.nextChargeDate) private var subscriptions: [SubscriptionItem]
    @Environment(\.dismiss) private var dismiss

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
