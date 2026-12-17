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
    var items: [String] = []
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
              let info = try? JSONSerialization.jsonObject(with: raw) as? [String: Any]
        else {
            return Entry(date: Date(), title: "同步失败", detail: "检查令牌或网络", savings: "")
        }
        return Entry(date: Date(),
                     title: info["title"] as? String ?? "PayPulse",
                     detail: info["detail"] as? String ?? "",
                     savings: info["savings"] as? String ?? "",
                     items: info["items"] as? [String] ?? [])
    }
}

struct PayPulseWidgetView: View {
    var entry: Entry
    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Text("PayPulse").font(.caption.bold()).foregroundStyle(.blue)
                Spacer()
                Image(systemName: "creditcard.fill").font(.caption).foregroundStyle(.secondary)
            }
            if entry.items.isEmpty {
                Text(entry.title).font(.headline).lineLimit(2)
                Text(entry.detail).font(.subheadline).foregroundStyle(.secondary).lineLimit(2)
            } else {
                let first = entry.items[0].split(separator: "|").map(String.init)
                Text("下一笔").font(.caption).foregroundStyle(.secondary)
                HStack(alignment: .firstTextBaseline) {
                    Text(first.first ?? "").font(.title3.bold()).lineLimit(1)
                    Spacer()
                    Text(first.count > 1 ? first[1] : "").font(.title3.bold()).foregroundStyle(.orange)
                }
                Text(first.count > 2 ? first[2] : "").font(.caption.bold())
                    .padding(.horizontal, 8).padding(.vertical, 3)
                    .background(Capsule().fill(Color.orange.opacity(0.18)))
                    .foregroundStyle(.orange)
                ForEach(Array(entry.items.dropFirst().prefix(3)), id: \.self) { row in
                    let parts = row.split(separator: "|").map(String.init)
                    HStack {
                        Text(parts.first ?? "").font(.caption).lineLimit(1)
                        Spacer()
                        Text(parts.count > 1 ? parts[1] : "").font(.caption.bold())
                        Text(parts.count > 2 ? parts[2] : "").font(.caption2).foregroundStyle(.secondary)
                    }
                }
            }
            if !entry.savings.isEmpty {
                Text(entry.savings).font(.caption).foregroundStyle(.green)
            }
            Spacer(minLength: 0)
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
