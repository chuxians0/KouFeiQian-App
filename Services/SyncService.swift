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
            let formatter = ISO8601DateFormatter()
            var added = 0
            for e in payload.entries where !knownIDs.contains(e.id) {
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
func rememberDeletedSyncID(_ id: String) {
    guard !id.isEmpty else { return }
    var ids = UserDefaults.standard.stringArray(forKey: "deletedSyncIDs") ?? []
    if !ids.contains(id) { ids.append(id) }
    UserDefaults.standard.set(ids, forKey: "deletedSyncIDs")
}
