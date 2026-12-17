import WidgetKit
import SwiftUI

struct Entry: TimelineEntry {
    let date: Date
    let title: String
    let detail: String
    let savings: String
}

struct Provider: TimelineProvider {
    func placeholder(in context: Context) -> Entry {
        Entry(date: Date(), title: "下一笔扣费", detail: "打开 PayPulse 查看", savings: "")
    }
    func getSnapshot(in context: Context, completion: @escaping (Entry) -> Void) {
        completion(load())
    }
    func getTimeline(in context: Context, completion: @escaping (Timeline<Entry>) -> Void) {
        let next = Calendar.current.date(byAdding: .hour, value: 3, to: Date())!
        completion(Timeline(entries: [load()], policy: .after(next)))
    }
    private func load() -> Entry {
        let bid = (Bundle.main.bundleIdentifier ?? "com.haoping.koufeiqian.widget")
            .replacingOccurrences(of: ".widget", with: "")
        let d = UserDefaults(suiteName: "group.\(bid)")?.string(forKey: "widgetTitle") != nil
            ? UserDefaults(suiteName: "group.\(bid)")
            : UserDefaults(suiteName: "group.com.haoping.koufeiqian")
        return Entry(date: Date(),
                     title: d?.string(forKey: "widgetTitle") ?? "PayPulse",
                     detail: d?.string(forKey: "widgetDetail") ?? "还没有订阅",
                     savings: d?.string(forKey: "widgetSavings") ?? "")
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
        StaticConfiguration(kind: "PayPulseWidget", provider: Provider()) { entry in
            PayPulseWidgetView(entry: entry)
        }
        .configurationDisplayName("PayPulse")
        .description("下一笔扣费和攒钱进度")
        .supportedFamilies([.systemSmall, .systemMedium])
    }
}
