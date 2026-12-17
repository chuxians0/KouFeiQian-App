import Foundation
import SwiftData

/// Muse 同步：浩平每天在 Muse 里报账，Muse 把账写进私有仓库的 ledger-sync.json，
/// App 打开时自动拉取合并（按 syncID 去重）。令牌只存在手机本地。
enum SyncService {
    static let tokenKey = "githubSyncToken"
    static let repoPath = "chuxians0/KouFeiQian-Sync/contents/ledger-sync.json"

    struct Payload: Decodable {
        struct Entry: Decodable {
            let id: String
            let amount: Double
            let kind: String
            let channel: String
            let category: String
            let note: String
            let date: String
        }
        let entries: [Entry]
    }

    struct ContentsResponse: Decodable {
        let content: String
        let encoding: String
        let sha: String?
    }

    /// 双向同步：把小组件摘要推到私有仓库（需可写令牌）。
    static func pushWidget(title: String, detail: String, savings: String, items: [String] = []) async {
        guard let token = UserDefaults.standard.string(forKey: tokenKey), !token.isEmpty else { return }
        let url = URL(string: "https://api.github.com/repos/chuxians0/KouFeiQian-Sync/contents/widget.json")!
        var get = URLRequest(url: url)
        get.setValue("Bearer \(token)", forHTTPHeaderField: "Authorization")
        var sha: String? = nil
        if let (data, _) = try? await URLSession.shared.data(for: get),
           let obj = try? JSONSerialization.jsonObject(with: data) as? [String: Any] {
            sha = obj["sha"] as? String
        }
        let payload: [String: Any] = ["title": title, "detail": detail, "savings": savings, "items": items]
        guard let raw = try? JSONSerialization.data(withJSONObject: payload) else { return }
        var body: [String: Any] = ["message": "PayPulse 自动同步小组件",
                                   "content": raw.base64EncodedString(), "branch": "main"]
        if let sha { body["sha"] = sha }
        var put = URLRequest(url: url)
        put.httpMethod = "PUT"
        put.setValue("Bearer \(token)", forHTTPHeaderField: "Authorization")
        put.setValue("application/vnd.github+json", forHTTPHeaderField: "Accept")
        put.httpBody = try? JSONSerialization.data(withJSONObject: body)
        _ = try? await URLSession.shared.data(for: put)
    }

    // MARK: 全量自动备份（私有仓库 backup-sync.json，不含完整卡号）
    @MainActor
    @discardableResult
    static func pushBackup(context: ModelContext) async -> Bool {
        guard let token = UserDefaults.standard.string(forKey: tokenKey), !token.isEmpty else { return false }
        let subs = (try? context.fetch(FetchDescriptor<SubscriptionItem>())) ?? []
        let entries = (try? context.fetch(FetchDescriptor<LedgerEntry>())) ?? []
        let cards = (try? context.fetch(FetchDescriptor<BankCardItem>())) ?? []
        guard !subs.isEmpty || !entries.isEmpty else { return false }
        let fmt = ISO8601DateFormatter()
        let obj: [String: Any] = [
            "subs": subs.map { ["name": $0.name, "plan": $0.planName, "amount": $0.amount,
                "cycle": $0.cycle, "next": fmt.string(from: $0.nextChargeDate),
                "pay": $0.paymentLabel, "cat": $0.category, "remind": $0.remindDaysBefore,
                "paused": $0.isPaused] },
            "entries": entries.map { ["amount": $0.amount, "kind": $0.kind, "channel": $0.channel,
                "cat": $0.category, "note": $0.note, "date": fmt.string(from: $0.date),
                "source": $0.source, "syncID": $0.syncID] },
            "cards": cards.map { ["bank": $0.bankName, "kind": $0.kind, "last4": $0.last4,
                "holder": $0.holderName, "repay": $0.repaymentDay ?? 0, "color": $0.colorHex] },
        ]
        guard let raw = try? JSONSerialization.data(withJSONObject: obj) else { return false }
        let url = URL(string: "https://api.github.com/repos/chuxians0/KouFeiQian-Sync/contents/backup-sync.json")!
        var get = URLRequest(url: url)
        get.setValue("Bearer \(token)", forHTTPHeaderField: "Authorization")
        var sha: String? = nil
        if let (data, _) = try? await URLSession.shared.data(for: get),
           let o = try? JSONSerialization.jsonObject(with: data) as? [String: Any] { sha = o["sha"] as? String }
        var body: [String: Any] = ["message": "PayPulse 全量自动备份",
                                   "content": raw.base64EncodedString(), "branch": "main"]
        if let sha { body["sha"] = sha }
        var put = URLRequest(url: url)
        put.httpMethod = "PUT"
        put.setValue("Bearer \(token)", forHTTPHeaderField: "Authorization")
        put.setValue("application/vnd.github+json", forHTTPHeaderField: "Accept")
        put.httpBody = try? JSONSerialization.data(withJSONObject: body)
        for _ in 0..<2 {
            if let (_, resp) = try? await URLSession.shared.data(for: put),
               let http = resp as? HTTPURLResponse, (200...299).contains(http.statusCode) {
                return true
            }
            // sha 冲突时重新取 sha 再推一次
            if let (data, _) = try? await URLSession.shared.data(for: get),
               let o = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
               let fresh = o["sha"] as? String {
                body["sha"] = fresh
                put.httpBody = try? JSONSerialization.data(withJSONObject: body)
            }
        }
        return false
    }

    /// 本地为空时从私有仓库恢复全量备份。
    @MainActor
    static func restoreBackupIfEmpty(context: ModelContext) async {
        let subs = (try? context.fetch(FetchDescriptor<SubscriptionItem>())) ?? []
        let existingEntries = (try? context.fetch(FetchDescriptor<LedgerEntry>())) ?? []
        guard subs.isEmpty && existingEntries.isEmpty,
              let token = UserDefaults.standard.string(forKey: tokenKey), !token.isEmpty else { return }
        let url = URL(string: "https://api.github.com/repos/chuxians0/KouFeiQian-Sync/contents/backup-sync.json")!
        var req = URLRequest(url: url)
        req.setValue("Bearer \(token)", forHTTPHeaderField: "Authorization")
        req.setValue("application/vnd.github+json", forHTTPHeaderField: "Accept")
        guard let (data, _) = try? await URLSession.shared.data(for: req),
              let o = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
              let b64 = o["content"] as? String,
              let raw = Data(base64Encoded: b64.replacingOccurrences(of: "\n", with: "")),
              let root = try? JSONSerialization.jsonObject(with: raw) as? [String: Any]
        else { return }
        let fmt = ISO8601DateFormatter()
        for d in (root["subs"] as? [[String: Any]] ?? []) {
            let item = SubscriptionItem(name: d["name"] as? String ?? "",
                planName: d["plan"] as? String ?? "",
                amount: d["amount"] as? Double ?? 0,
                nextChargeDate: fmt.date(from: d["next"] as? String ?? "") ?? Date(),
                paymentLabel: d["pay"] as? String ?? "",
                category: d["cat"] as? String ?? "")
            item.cycle = d["cycle"] as? String ?? "monthly"
            item.remindDaysBefore = d["remind"] as? Int ?? 1
            item.isPaused = d["paused"] as? Bool ?? false
            context.insert(item)
        }
        let existing = (try? context.fetch(FetchDescriptor<LedgerEntry>())) ?? []
        let known = Set(existing.map(\.syncID))
        for d in (root["entries"] as? [[String: Any]] ?? []) {
            let sid = d["syncID"] as? String ?? ""
            if !sid.isEmpty && known.contains(sid) { continue }
            let deletedKeys = Set(UserDefaults.standard.stringArray(forKey: "deletedEntryKeys") ?? [])
            let k = entryKey(amount: d["amount"] as? Double ?? 0, note: d["note"] as? String ?? "",
                             date: fmt.date(from: d["date"] as? String ?? "") ?? Date())
            if deletedKeys.contains(k) { continue }
            let e = LedgerEntry(amount: d["amount"] as? Double ?? 0,
                kind: d["kind"] as? String ?? "expense",
                channel: d["channel"] as? String ?? "微信",
                category: d["cat"] as? String ?? "", note: d["note"] as? String ?? "",
                date: fmt.date(from: d["date"] as? String ?? "") ?? Date(),
                source: d["source"] as? String ?? "manual")
            e.syncID = sid
            context.insert(e)
        }
        for d in (root["cards"] as? [[String: Any]] ?? []) {
            let repay = d["repay"] as? Int ?? 0
            context.insert(BankCardItem(bankName: d["bank"] as? String ?? "",
                kind: d["kind"] as? String ?? "debit", last4: d["last4"] as? String ?? "",
                holderName: d["holder"] as? String ?? "",
                repaymentDay: repay > 0 ? repay : nil,
                colorHex: d["color"] as? String ?? "#1668E3"))
        }
        try? context.save()
    }

    @MainActor
    static func sync(context: ModelContext) async -> String {
        guard let token = UserDefaults.standard.string(forKey: tokenKey), !token.isEmpty else {
            return "还没设置同步令牌，点下方「Muse 同步设置」粘贴一次即可"
        }
        guard let url = URL(string: "https://api.github.com/repos/\(repoPath)") else { return "同步地址错误" }
        var request = URLRequest(url: url)
        request.setValue("Bearer \(token)", forHTTPHeaderField: "Authorization")
        request.setValue("application/vnd.github+json", forHTTPHeaderField: "Accept")
        do {
            let (data, response) = try await URLSession.shared.data(for: request)
            guard let http = response as? HTTPURLResponse, http.statusCode == 200 else {
                return "同步失败：令牌可能过期或无权限"
            }
            let contents = try JSONDecoder().decode(ContentsResponse.self, from: data)
            let cleaned = contents.content.replacingOccurrences(of: "\n", with: "")
            guard let jsonData = Data(base64Encoded: cleaned) else { return "同步文件解析失败" }
            let payload = try JSONDecoder().decode(Payload.self, from: jsonData)

            let existing = (try? context.fetch(FetchDescriptor<LedgerEntry>())) ?? []
            var knownIDs = Set(existing.map(\.syncID))
            // 已删除的同步记录编号：删了就不再拉回来
            knownIDs.formUnion(UserDefaults.standard.stringArray(forKey: "deletedSyncIDs") ?? [])
            let deletedKeys = Set(UserDefaults.standard.stringArray(forKey: "deletedEntryKeys") ?? [])
            let formatter = ISO8601DateFormatter()
            var added = 0
            for e in payload.entries where !knownIDs.contains(e.id)
                && !deletedKeys.contains(entryKey(amount: e.amount, note: e.note,
                    date: formatter.date(from: e.date) ?? Date())) {
                let entry = LedgerEntry(
                    amount: e.amount, kind: e.kind, channel: e.channel,
                    category: e.category, note: e.note,
                    date: formatter.date(from: e.date) ?? Date(), source: "muse")
                entry.syncID = e.id
                context.insert(entry)
                added += 1
            }
            try? context.save()
            return added > 0 ? "Muse 同步完成，新入账 \(added) 笔" : "已是最新，没有新账"
        } catch {
            return "同步失败：网络或文件问题，稍后再试"
        }
    }
}


/// 记住已删除的同步记录，防止同步复活。
func entryKey(amount: Double, note: String, date: Date) -> String {
    "\(amount)|\(note)|\(Int(date.timeIntervalSince1970 / 86400))"
}
func rememberDeletedEntry(_ e: LedgerEntry) {
    rememberDeletedSyncID(e.syncID)
    var keys = UserDefaults.standard.stringArray(forKey: "deletedEntryKeys") ?? []
    let k = entryKey(amount: e.amount, note: e.note, date: e.date)
    if !keys.contains(k) { keys.append(k) }
    UserDefaults.standard.set(keys, forKey: "deletedEntryKeys")
}
func rememberDeletedSyncID(_ id: String) {
    guard !id.isEmpty else { return }
    var ids = UserDefaults.standard.stringArray(forKey: "deletedSyncIDs") ?? []
    if !ids.contains(id) { ids.append(id) }
    UserDefaults.standard.set(ids, forKey: "deletedSyncIDs")
}
