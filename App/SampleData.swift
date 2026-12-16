import Foundation
import SwiftData

/// 仅供云端模拟器截图预览：启动参数带 -seedSampleData 且无数据时写入示例。
enum SampleData {
    @MainActor
    static func seedIfNeeded(context: ModelContext) {
        guard ProcessInfo.processInfo.arguments.contains("-seedSampleData") else { return }
        let existing = (try? context.fetch(FetchDescriptor<SubscriptionItem>())) ?? []
        guard existing.isEmpty else { return }

        let cal = Calendar.current
        func days(_ n: Int) -> Date { cal.date(byAdding: .day, value: n, to: Date()) ?? Date() }

        let subs = [
            SubscriptionItem(name: "网易云音乐", planName: "黑胶VIP", amount: 15, nextChargeDate: days(1), paymentLabel: "招商银行 · 尾号8823", category: "音乐"),
            SubscriptionItem(name: "iCloud+", planName: "200GB", amount: 21, nextChargeDate: days(3), paymentLabel: "中国银行 · 尾号6105", category: "云服务"),
            SubscriptionItem(name: "汽水音乐", planName: "会员", amount: 12, nextChargeDate: days(5), paymentLabel: "支付宝自动续费", category: "音乐"),
            SubscriptionItem(name: "美团神会员", planName: "月卡", amount: 15, nextChargeDate: days(8), paymentLabel: "微信支付", category: "生活"),
            SubscriptionItem(name: "哔哩哔哩", planName: "大会员", amount: 25, nextChargeDate: days(12), paymentLabel: "招商银行 · 尾号8823", category: "视频"),
            SubscriptionItem(name: "腾讯视频", planName: "VIP", amount: 20, nextChargeDate: days(16), paymentLabel: "中国银行 · 尾号6105", category: "视频"),
        ]
        subs.forEach { context.insert($0) }

        let cards = [
            BankCardItem(bankName: "招商银行", kind: "debit", last4: "8823", holderName: "浩平"),
            BankCardItem(bankName: "中国银行", kind: "credit", last4: "6105", holderName: "浩平", repaymentDay: 8),
        ]
        cards.forEach { context.insert($0) }

        let entries = [
            LedgerEntry(amount: 1280, kind: "income", channel: "支付宝", category: "经营收款", note: "今日营业", date: days(0)),
            LedgerEntry(amount: 860, kind: "income", channel: "微信", category: "经营收款", note: "今日营业", date: days(0)),
            LedgerEntry(amount: 320, kind: "expense", channel: "支付宝", category: "进货", note: "食材采购", date: days(0)),
            LedgerEntry(amount: 45, kind: "expense", channel: "微信", category: "餐饮", note: "午饭", date: days(-1)),
            LedgerEntry(amount: 1500, kind: "income", channel: "微信", category: "经营收款", note: "昨日营业", date: days(-1)),
            LedgerEntry(amount: 200, kind: "expense", channel: "银行卡", category: "水电", note: "店面水电", date: days(-2)),
        ]
        entries.forEach { context.insert($0) }
        try? context.save()
    }
}
