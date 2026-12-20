import SwiftUI
import SwiftData
import WidgetKit

/// 首页：大金额 + 订阅卡片堆叠 + 即将扣款列表（参考图 v3）。
struct HomeView: View {
    @Query(sort: \SubscriptionItem.nextChargeDate) private var subscriptions: [SubscriptionItem]
    @State private var frontIndex = 0
    @State private var syncOK: Bool? = nil
    @State private var syncTime: String = ""
    @State private var showingStats = false
    @State private var selectedItem: SubscriptionItem?
    @State private var dragOffset: CGFloat = 0
    @State private var editingItem: SubscriptionItem?
    @State private var deletingItem: SubscriptionItem?
    @Environment(\.modelContext) private var context

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 18) {
                header
            HStack {
                if syncOK == true {
                    Label("已同步 \(syncTime)", systemImage: "checkmark.icloud.fill")
                        .font(.caption).foregroundStyle(.green)
                } else {
                    Button {
                        Task {
                            let ok = await SyncService.pushBackup(context: context)
                            await MainActor.run {
                                syncOK = ok
                                let f = DateFormatter(); f.dateFormat = "HH:mm"
                                syncTime = f.string(from: Date())
                            }
                        }
                    } label: {
                        Label(syncOK == false ? "未同步，点此一键同步" : "一键同步",
                              systemImage: "arrow.triangle.2.circlepath.icloud")
                            .font(.caption.bold())
                    }
                    .buttonStyle(.borderedProminent)
                    .controlSize(.small)
                }
                Spacer()
            }
                if subscriptions.isEmpty {
                    emptyState
                } else {
                    cardStack
                    upcomingList
                }
            }
            .padding(.horizontal, 20)
            .padding(.top, 16)
            .padding(.bottom, 110)
        }
        .onAppear { updateWidget() }
        .onChange(of: subscriptions.count) { _, _ in updateWidget() }
        .sheet(isPresented: $showingStats) { StatsView() }
        .sheet(item: $selectedItem) { item in SubscriptionDetailView(item: item) }
        .sheet(item: $editingItem) { item in EditSubscriptionView(item: item) }
        .alert("删除这个订阅？", isPresented: Binding(
            get: { deletingItem != nil }, set: { if !$0 { deletingItem = nil } })) {
            Button("取消", role: .cancel) { deletingItem = nil }
            Button("删除", role: .destructive) {
                if let i = deletingItem { context.delete(i); try? context.save(); Task { await SyncService.pushBackup(context: context) } }
                deletingItem = nil
            }
        } message: { Text("删除后不可恢复") }
    }

    private func markPaid(_ item: SubscriptionItem) {
        // 记一笔支出并把下次扣款推进一个周期
        let channel = item.paymentLabel.contains("微信") ? "微信"
            : item.paymentLabel.contains("支付宝") ? "支付宝" : "银行卡"
        // 去重：最近 7 天已有同名同金额支出（手动记过），不再重复记
        let recent = (try? context.fetch(FetchDescriptor<LedgerEntry>())) ?? []
        let dup = recent.contains {
            $0.kind == "expense" && $0.note == item.name
                && abs($0.amount - item.amount) < 0.01
                && abs($0.date.timeIntervalSinceNow) < 7 * 86400
        }
        if !dup {
            context.insert(LedgerEntry(amount: item.amount, kind: "expense", channel: channel,
                                       category: item.category.isEmpty ? "其他" : item.category,
                                       note: item.name, date: Date(), source: "paid"))
        }
        let cal = Calendar.current
        switch item.cycle {
        case "yearly": item.nextChargeDate = cal.date(byAdding: .year, value: 1, to: item.nextChargeDate) ?? item.nextChargeDate
        case "weekly": item.nextChargeDate = cal.date(byAdding: .day, value: 7, to: item.nextChargeDate) ?? item.nextChargeDate
        default: item.nextChargeDate = cal.date(byAdding: .month, value: 1, to: item.nextChargeDate) ?? item.nextChargeDate
        }
        try? context.save()
        updateWidget()
    }

    private func updateWidget() {
        let bid = Bundle.main.bundleIdentifier ?? "com.haoping.koufeiqian"
        let suites = ["group.\(bid)", "group.com.haoping.koufeiqian"]
            .compactMap { UserDefaults(suiteName: $0) }
        let d = suites.first
        defer { for s in suites.dropFirst() {
            for k in ["widgetTitle", "widgetDetail", "widgetSavings"] {
                s.set(d?.string(forKey: k), forKey: k)
            }
        } }
        if let next = subscriptions.filter({ !$0.isPaused }).first {
            d?.set("下一笔：\(next.name)", forKey: "widgetTitle")
            d?.set("¥\(String(format: "%.0f", next.amount)) · \(Theme.daysText(next.nextChargeDate))", forKey: "widgetDetail")
        } else {
            d?.set("PayPulse", forKey: "widgetTitle")
            d?.set("还没有订阅", forKey: "widgetDetail")
        }
        let saved = UserDefaults.standard.double(forKey: "savingsSaved")
        let target = UserDefaults.standard.double(forKey: "savingsTarget")
        if target > 0 {
            d?.set("攒钱 ¥\(Int(saved))/¥\(Int(target))", forKey: "widgetSavings")
        }
        WidgetCenter.shared.reloadAllTimelines()
        let title = d?.string(forKey: "widgetTitle") ?? "PayPulse"
        let detail = d?.string(forKey: "widgetDetail") ?? ""
        let savings = d?.string(forKey: "widgetSavings") ?? ""
        let items = subscriptions.filter { !$0.isPaused }.prefix(4).map {
            "\($0.name)|¥\(String(format: "%.0f", $0.amount))|\(Theme.daysText($0.nextChargeDate))"
        }
        Task {
            async let widgetPush: () = SyncService.pushWidget(title: title, detail: detail, savings: savings, items: Array(items))
            async let backupPush: Bool = SyncService.pushBackup(context: context)
            _ = await widgetPush
            let ok = await backupPush
            await MainActor.run {
                if ok || syncOK != true { syncOK = ok }
                let f = DateFormatter(); f.dateFormat = "HH:mm"
                syncTime = f.string(from: Date())
            }
        }
    }

    private var header: some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack(alignment: .top) {
                VStack(alignment: .leading, spacing: 2) {
                    Text("本月订阅")
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(.secondary)
                    HStack(alignment: .firstTextBaseline, spacing: 0) {
                        Text("¥\(Int(monthTotal))")
                            .font(.system(size: 56, weight: .bold))
                        Text(String(format: ".%02d", Int((monthTotal - Double(Int(monthTotal))) * 100)))
                            .font(.system(size: 28, weight: .bold))
                            .foregroundStyle(.secondary)
                    }
                    Text(thisMonthText)
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                }
                Spacer()
                VStack(alignment: .trailing, spacing: 10) {
                    HStack(spacing: -14) {
                        ForEach(Array(subscriptions.prefix(4))) { item in
                            ServiceIconView(name: item.name, size: 40)
                                .overlay(Circle().stroke(Color(.systemGroupedBackground), lineWidth: 3))
                        }
                    }
                    Button {
                        showingStats = true
                    } label: {
                        Label("统计", systemImage: "chart.pie.fill")
                            .font(.subheadline.bold())
                            .padding(.horizontal, 14).padding(.vertical, 8)
                            .liquidGlass(Capsule(), clear: true)
                    }
                }
            }
        }
    }

    private var monthTotal: Double {
        subscriptions.reduce(0) { $0 + $1.amount }
    }

    /// 本月内真正会扣的笔数与金额（与日历页口径一致）。
    private var thisMonthText: String {
        let cal = Calendar.current
        let now = cal.dateComponents([.year, .month], from: Date())
        let items = subscriptions.filter {
            let c = cal.dateComponents([.year, .month], from: $0.nextChargeDate)
            return c.year == now.year && c.month == now.month
        }
        let total = items.reduce(0) { $0 + $1.amount }
        return String(format: "本月还剩 ¥%.2f · %d 笔", total, items.count)
    }

    private var monthTotalText: String {
        let total = subscriptions.reduce(0) { $0 + $1.amount }
        return String(format: "¥%.2f", total)
    }

    private var rotated: [SubscriptionItem] {
        guard !subscriptions.isEmpty else { return [] }
        let i = frontIndex % subscriptions.count
        return Array(subscriptions[i...]) + Array(subscriptions[..<i])
    }

    private var cardStack: some View {
        ZStack(alignment: .top) {
            ForEach(Array(rotated.prefix(3).enumerated().reversed()), id: \.element.id) { index, item in
                SubscriptionCardView(item: item, isFront: index == 0,
                                     counter: "\(frontIndex % max(subscriptions.count, 1) + 1)/\(subscriptions.count)")
                    .scaleEffect(1 - CGFloat(index) * 0.04)
                    .rotationEffect(.degrees(index == 0 ? 0 : (index == 1 ? -1.2 : 1.0)))
                    .offset(x: index == 0 ? dragOffset : 0, y: CGFloat(2 - index) * 42)
                    .rotationEffect(.degrees(index == 0 ? Double(dragOffset) / 28 : 0))
                    .opacity(index == 0 ? 1 : 0.96)
                    .shadow(color: .black.opacity(index == 0 ? 0.18 : 0.10), radius: 16, y: 8)
                    .zIndex(Double(3 - index))
                    .transition(.asymmetric(insertion: .move(edge: .bottom).combined(with: .opacity), removal: .move(edge: .leading).combined(with: .opacity)))
            }
        }
        .frame(height: 320)
        .contentShape(Rectangle())
        .onTapGesture {
            withAnimation(.spring(response: 0.45, dampingFraction: 0.82)) {
                frontIndex += 1
            }
        }
        .gesture(
            DragGesture(minimumDistance: 12)
                .onChanged { value in dragOffset = value.translation.width }
                .onEnded { value in
                    withAnimation(.spring(response: 0.45, dampingFraction: 0.82)) {
                        if value.translation.width < -50 { frontIndex += 1 }
                        if value.translation.width > 50 { frontIndex = max(frontIndex - 1, 0) }
                        dragOffset = 0
                    }
                }
        )
    }

    private var upcomingList: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                Text("即将扣款").font(.title3.bold())
                Spacer()
                Text("全部 \(subscriptions.count) ›").foregroundStyle(.secondary)
            }
            ForEach(subscriptions) { item in
              SwipeRow(onEdit: { editingItem = item }, onDelete: { deletingItem = item }, onPaid: { markPaid(item) }) {
                HStack(spacing: 14) {
                    ServiceIconView(name: item.name, size: 46)
                    VStack(alignment: .leading, spacing: 2) {
                        Text(item.name).font(.headline)
                        Text(item.paymentLabel)
                            .font(.subheadline).foregroundStyle(.secondary)
                    }
                    Spacer()
                    VStack(alignment: .trailing, spacing: 2) {
                        Text(String(format: "¥%.0f", item.amount)).font(.headline)
                        Text(item.nextChargeDate, format: .dateTime.month().day())
                            .font(.subheadline).foregroundStyle(.secondary)
                    }
                }
                .padding(14)
                .background(Color(.secondarySystemGroupedBackground), in: RoundedRectangle(cornerRadius: 22))
                .onTapGesture { selectedItem = item }
              }
            }
        }
    }

    private var emptyState: some View {
        VStack(spacing: 12) {
            Image(systemName: "creditcard")
                .font(.system(size: 44)).foregroundStyle(.secondary)
            Text("还没有订阅").font(.title3.bold())
            Text("点右下角加号，添加你的第一个订阅")
                .foregroundStyle(.secondary)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 60)
    }
}

struct SubscriptionCardView: View {
    let item: SubscriptionItem
    let isFront: Bool
    let counter: String

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            HStack {
                ServiceIconView(name: item.name, size: isFront ? 52 : 36)
                VStack(alignment: .leading, spacing: 2) {
                    Text(item.name).font(isFront ? .title3.bold() : .headline.bold())
                    if isFront {
                        Text(item.paymentLabel).font(.subheadline).opacity(0.9).lineLimit(1).minimumScaleFactor(0.8)
                    }
                }
                Spacer()
                if !isFront {
                    VStack(alignment: .trailing, spacing: 1) {
                        Text(String(format: "¥%.0f", item.amount)).font(.headline.bold())
                        Text(item.nextChargeDate, format: .dateTime.month().day())
                            .font(.caption).opacity(0.9)
                    }
                }
                if isFront {
                Text(Theme.daysText(item.nextChargeDate))
                    .font(.subheadline.bold())
                    .padding(.horizontal, 12).padding(.vertical, 6)
                    .liquidGlass(Capsule(), clear: true)
                Text(counter)
                    .font(.subheadline.bold())
                    .padding(.horizontal, 12).padding(.vertical, 6)
                    .liquidGlass(Capsule(), clear: true)
                }
            }
            if isFront {
                HStack {
                    VStack(alignment: .leading, spacing: 2) {
                        Text("待扣款").font(.subheadline).opacity(0.85)
                        Text(String(format: "¥%.2f", item.amount))
                            .font(.system(size: 32, weight: .bold))
                    }
                    Spacer()
                    VStack(alignment: .trailing, spacing: 2) {
                        Text("下次扣款").font(.subheadline).opacity(0.85)
                        Text(item.nextChargeDate, format: .dateTime.month().day())
                            .font(.system(size: 32, weight: .bold))
                    }
                }
                .padding(.top, 26)
            }
        }
        .foregroundStyle(.white)
        .padding(isFront ? 22 : 16)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(
            LinearGradient(colors: Theme.serviceColors(item.name),
                           startPoint: .topLeading, endPoint: .bottomTrailing),
            in: RoundedRectangle(cornerRadius: 28)
        )
        .overlay(
            LinearGradient(colors: [.white.opacity(isFront ? 0.22 : 0.10), .clear],
                           startPoint: .top, endPoint: .center)
                .clipShape(RoundedRectangle(cornerRadius: 28))
        )
        .shadow(color: Theme.serviceColors(item.name)[0].opacity(0.35), radius: 22, y: 12)
    }
}
