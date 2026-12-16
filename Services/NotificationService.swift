import Foundation
import UserNotifications

/// 本地通知提醒：扣费前、试用结束、信用卡还款日。免费账号可用，不依赖推送服务器。
enum NotificationService {
    static func requestAuthorization() {
        UNUserNotificationCenter.current().requestAuthorization(options: [.alert, .sound, .badge]) { _, _ in }
    }

    static func scheduleSubscriptionReminder(name: String, amount: Double, chargeDate: Date, daysBefore: Int, paymentLabel: String) {
        let cal = Calendar.current
        guard let remindDay = cal.date(byAdding: .day, value: -daysBefore, to: chargeDate) else { return }
        var comps = cal.dateComponents([.year, .month, .day], from: remindDay)
        comps.hour = 9
        comps.minute = 0
        guard let fireDate = cal.date(from: comps), fireDate > Date() else { return }

        let content = UNMutableNotificationContent()
        content.title = "\(name) 即将扣费"
        content.body = "\(Theme.daysText(chargeDate)) ¥\(String(format: "%.2f", amount))，扣款方式：\(paymentLabel)。不需要了记得提前取消。"
        content.sound = .default

        let trigger = UNCalendarNotificationTrigger(dateMatching: comps, repeats: false)
        let id = "sub-\(name)-\(Int(chargeDate.timeIntervalSince1970))"
        UNUserNotificationCenter.current().add(UNNotificationRequest(identifier: id, content: content, trigger: trigger))
    }

    static func scheduleTrialReminder(name: String, trialEndDate: Date) {
        let cal = Calendar.current
        guard let remindDay = cal.date(byAdding: .day, value: -1, to: trialEndDate) else { return }
        var comps = cal.dateComponents([.year, .month, .day], from: remindDay)
        comps.hour = 9
        guard let fireDate = cal.date(from: comps), fireDate > Date() else { return }
        let content = UNMutableNotificationContent()
        content.title = "\(name) 试用明天结束"
        content.body = "试用结束后会自动扣费，不想续费记得今天取消。"
        content.sound = .default
        let trigger = UNCalendarNotificationTrigger(dateMatching: comps, repeats: false)
        UNUserNotificationCenter.current().add(
            UNNotificationRequest(identifier: "trial-\(name)", content: content, trigger: trigger))
    }

    static func scheduleRepaymentReminder(bankName: String, repaymentDay: Int) {
        var comps = DateComponents()
        comps.day = repaymentDay
        comps.hour = 9
        let content = UNMutableNotificationContent()
        content.title = "\(bankName)信用卡还款日"
        content.body = "今天是还款日，记得还款避免逾期。"
        content.sound = .default
        let trigger = UNCalendarNotificationTrigger(dateMatching: comps, repeats: true)
        UNUserNotificationCenter.current().add(
            UNNotificationRequest(identifier: "repay-\(bankName)", content: content, trigger: trigger))
    }
}
