import WidgetKit
import SwiftUI
import AppIntents

struct PayPulseConfigIntent: WidgetConfigurationIntent {
    static var title: LocalizedStringResource = "PayPulse 小组件"
    @Parameter(title: "同步令牌", default: "") var token: String
}

struct Entry: TimelineEntry {
    let date: Date
    let title: String
    let detail: String
    let savings: String
}

struct Provider: AppIntentTimelineProvider {
    func placeholder(in context: Context) -> Entry {
        Entry(date: Date(), title: "下一笔扣费", detail: "打开 PayPulse 查看", savings: "")
    }
    func snapshot(for configuration: PayPulseConfigIntent, in context: Context) async -> Entry {
        await load(token: configuration.token)
    }
    func timeline(for configuration: PayPulseConfigIntent, in context: Context) async -> Timeline<Entry> {
        let entry = await load(token: configuration.token)
        let next = Calendar.current.date(byAdding: .hour, value: 1, to: Date())!
        return Timeline(entries: [entry], policy: .after(next))
    }
    private func load(token: String) async -> Entry {
        guard !token.isEmpty else {
            return Entry(date: Date(), title: "长按小组件", detail: "编辑小组件，粘贴同步令牌", savings: "")
        }
        var req = URLRequest(url: URL(string:
            "https://api.github.com/repos/chuxians0/KouFeiQian-Sync/contents/widget.json")!)
        req.setValue("Bearer \(token)", forHTTPHeaderField: "Authorization")
        req.setValue("application/vnd.github+json", forHTTPHeaderField: "Accept")
        guard let (data, _) = try? await URLSession.shared.data(for: req),
              let obj = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
              let b64 = obj["content"] as? String,
              let raw = Data(base64Encoded: b64.replacingOccurrences(of: "\n", with: "")),
              let info = try? JSONSerialization.jsonObject(with: raw) as? [String: String]
        else {
            return Entry(date: Date(), title: "同步失败", detail: "检查令牌或网络", savings: "")
        }
        return Entry(date: Date(),
                     title: info["title"] ?? "PayPulse",
                     detail: info["detail"] ?? "",
                     savings: info["savings"] ?? "")
    }
}

struct PayPulseWidgetView: View {
    var entry: Entry
    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text("PayPulse").font(.caption.bold()).foregroundStyle(.blue)
            Text(entry.title).font(.headline).lineLimit(2)
            Text(entry.detail).font(.subheadline).foregroundStyle(.secondary).lineLimit(2)
            if !entry.savings.isEmpty {
                Text(entry.savings).font(.caption).foregroundStyle(.green)
            }
            Spacer()
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
        .containerBackground(.background, for: .widget)
    }
}

@main
struct PayPulseWidget: Widget {
    var body: some WidgetConfiguration {
        AppIntentConfiguration(kind: "PayPulseWidgetV2", intent: PayPulseConfigIntent.self,
                               provider: Provider()) { entry in
            PayPulseWidgetView(entry: entry)
        }
        .configurationDisplayName("PayPulse")
        .description("下一笔扣费和攒钱进度")
        .supportedFamilies([.systemSmall, .systemMedium])
    }
}
