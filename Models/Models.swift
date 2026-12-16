import Foundation
import SwiftData

/// 一笔订阅。完整银行卡号不存这里，只存扣款方式的引用。
@Model
final class SubscriptionItem {
    var name: String = ""
    var planName: String = ""
    var amount: Double = 0
    /// 扣费周期：monthly / yearly / weekly / customDays
    var cycle: String = "monthly"
    var nextChargeDate: Date = Date()
    /// 扣款方式：银行卡尾号、微信支付、支付宝、Apple 账户
    var paymentLabel: String = ""
    var category: String = ""
    var remindDaysBefore: Int = 1
    var isTrial: Bool = false
    var trialEndDate: Date? = nil
    var isPaused: Bool = false
    var createdAt: Date = Date()

    init(name: String, planName: String = "", amount: Double, nextChargeDate: Date,
         paymentLabel: String = "", category: String = "") {
        self.name = name
        self.planName = planName
        self.amount = amount
        self.nextChargeDate = nextChargeDate
        self.paymentLabel = paymentLabel
        self.category = category
    }
}

/// 一张银行卡 / 支付方式。完整卡号只进 Keychain，这里只存尾号和展示信息。
@Model
final class BankCardItem {
    var cardID: String = UUID().uuidString
    var bankName: String = ""
    /// debit 储蓄卡 / credit 信用卡 / wechat 微信 / alipay 支付宝
    var kind: String = "debit"
    var last4: String = ""
    var holderName: String = ""
    var expiryText: String = ""
    /// 信用卡还款日（每月几号），储蓄卡为 nil
    var repaymentDay: Int? = nil
    var colorHex: String = "#1668E3"
    var createdAt: Date = Date()

    init(bankName: String, kind: String = "debit", last4: String = "",
         holderName: String = "", repaymentDay: Int? = nil, colorHex: String = "#1668E3") {
        self.bankName = bankName
        self.kind = kind
        self.last4 = last4
        self.holderName = holderName
        self.repaymentDay = repaymentDay
        self.colorHex = colorHex
    }

    var maskedNumber: String {
        last4.isEmpty ? "" : "**** **** **** \(last4)"
    }
}

/// 一笔收支记录（微信 / 支付宝 / 银行卡）。
@Model
final class LedgerEntry {
    var amount: Double = 0
    /// income 收入 / expense 支出
    var kind: String = "expense"
    /// 微信 / 支付宝 / 银行卡 / 现金
    var channel: String = "微信"
    var category: String = ""
    var note: String = ""
    var date: Date = Date()
    /// manual 手动 / import 账单导入 / ocr 截图识别 / muse 同步
    var source: String = "manual"
    var syncID: String = ""

    init(amount: Double, kind: String, channel: String, category: String = "", note: String = "", date: Date = Date(), source: String = "manual") {
        self.amount = amount
        self.kind = kind
        self.channel = channel
        self.category = category
        self.note = note
        self.date = date
        self.source = source
    }
}
