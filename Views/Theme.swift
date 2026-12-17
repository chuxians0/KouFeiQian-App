import SwiftUI

/// 服务与银行品牌色（自创配色，只借颜色区分，不用对方素材）。
enum Theme {
    static func serviceColors(_ name: String) -> [Color] {
        switch name {
        case let n where n.contains("网易云"): return [Color(red: 0.85, green: 0.13, blue: 0.16), Color(red: 0.98, green: 0.35, blue: 0.25)]
        case let n where n.contains("汽水"): return [Color(red: 0.10, green: 0.75, blue: 0.65), Color(red: 0.25, green: 0.85, blue: 0.45)]
        case let n where n.contains("iCloud"): return [Color(red: 0.15, green: 0.45, blue: 0.95), Color(red: 0.35, green: 0.70, blue: 1.0)]
        case let n where n.contains("美团"): return [Color(red: 0.98, green: 0.75, blue: 0.10), Color(red: 1.0, green: 0.85, blue: 0.30)]
        case let n where n.contains("哔哩") || n.contains("B站"): return [Color(red: 0.98, green: 0.45, blue: 0.65), Color(red: 1.0, green: 0.60, blue: 0.75)]
        case let n where n.contains("腾讯"): return [Color(red: 0.95, green: 0.45, blue: 0.10), Color(red: 1.0, green: 0.60, blue: 0.20)]
        case let n where n.contains("88VIP") || n.contains("淘宝"): return [Color(red: 0.95, green: 0.35, blue: 0.05), Color(red: 1.0, green: 0.55, blue: 0.15)]
        case let n where n.contains("京东"): return [Color(red: 0.80, green: 0.05, blue: 0.10), Color(red: 0.95, green: 0.25, blue: 0.25)]
        case let n where n.contains("微信"): return [Color(red: 0.05, green: 0.75, blue: 0.35), Color(red: 0.25, green: 0.85, blue: 0.45)]
        case let n where n.contains("支付宝"): return [Color(red: 0.05, green: 0.45, blue: 0.95), Color(red: 0.20, green: 0.65, blue: 1.0)]
        default: return [Color(red: 0.35, green: 0.35, blue: 0.85), Color(red: 0.55, green: 0.45, blue: 0.95)]
        }
    }

    static func bankColors(_ name: String) -> [Color] {
        switch name {
        case let n where n.contains("招商"): return [Color(red: 0.80, green: 0.05, blue: 0.12), Color(red: 0.95, green: 0.30, blue: 0.20)]
        case let n where n.contains("中国银行"): return [Color(red: 0.55, green: 0.05, blue: 0.10), Color(red: 0.75, green: 0.15, blue: 0.18)]
        case let n where n.contains("工商"): return [Color(red: 0.75, green: 0.05, blue: 0.08), Color(red: 0.90, green: 0.25, blue: 0.20)]
        case let n where n.contains("建设"): return [Color(red: 0.05, green: 0.25, blue: 0.65), Color(red: 0.15, green: 0.45, blue: 0.85)]
        case let n where n.contains("农业"): return [Color(red: 0.05, green: 0.55, blue: 0.35), Color(red: 0.20, green: 0.75, blue: 0.45)]
        case let n where n.contains("交通"): return [Color(red: 0.05, green: 0.20, blue: 0.55), Color(red: 0.10, green: 0.40, blue: 0.80)]
        case let n where n.contains("微信"): return [Color(red: 0.05, green: 0.75, blue: 0.35), Color(red: 0.25, green: 0.85, blue: 0.45)]
        case let n where n.contains("支付宝"): return [Color(red: 0.05, green: 0.45, blue: 0.95), Color(red: 0.20, green: 0.65, blue: 1.0)]
        default: return [Color(red: 0.20, green: 0.25, blue: 0.55), Color(red: 0.35, green: 0.45, blue: 0.80)]
        }
    }

    static func daysUntil(_ date: Date) -> Int {
        let cal = Calendar.current
        let a = cal.startOfDay(for: Date())
        let b = cal.startOfDay(for: date)
        return cal.dateComponents([.day], from: a, to: b).day ?? 0
    }

    static func daysText(_ date: Date) -> String {
        let d = daysUntil(date)
        if d < 0 { return "已过期 \(-d) 天" }
        if d == 0 { return "今天扣款" }
        if d == 1 { return "明天扣款" }
        return "\(d) 天后扣款"
    }
}

/// 真实高清图标：联网拉 App Store 官方应用图标（512px），失败回退官网 favicon，再回退首字。
struct ServiceIconView: View {
    let name: String
    var size: CGFloat = 46
    @State private var iconURL: URL?

    static func searchTerm(for name: String) -> String {
        let map: [(String, String)] = [
            ("工商", "中国工商银行"), ("农业银行", "中国农业银行"), ("建设银行", "中国建设银行"),
            ("中国银行", "中国银行"), ("交通银行", "交通银行"), ("招商", "招商银行"),
            ("邮储", "邮储银行"), ("浦发", "浦发银行"), ("兴业", "兴业银行"),
            ("中信", "中信银行"), ("民生", "民生银行"), ("光大", "光大银行"),
            ("平安", "平安银行"), ("广发", "广发银行"), ("华夏", "华夏银行"),
            ("银行卡", "云闪付"), ("银联", "云闪付"),
            ("微信", "微信"), ("支付宝", "支付宝"), ("网易云", "网易云音乐"),
            ("汽水", "汽水音乐"), ("iCloud", "iCloud"), ("Apple", "Apple"),
            ("美团", "美团"), ("哔哩", "哔哩哔哩"), ("B站", "哔哩哔哩"),
            ("腾讯视频", "腾讯视频"), ("爱奇艺", "爱奇艺"), ("淘宝", "淘宝"),
            ("88VIP", "淘宝"), ("京东", "京东"), ("ChatGPT", "ChatGPT"),
            ("知乎", "知乎"), ("抖音", "抖音"), ("饿了么", "饿了么"),
            ("拼多多", "拼多多"), ("优酷", "优酷"), ("芒果", "芒果TV"),
            ("QQ音乐", "QQ音乐"), ("酷狗", "酷狗音乐"),
        ]
        return map.first { name.contains($0.0) }?.1 ?? name
    }

    var body: some View {
        Group {
            if name.contains("现金") {
                Image(systemName: "banknote.fill")
                    .font(.system(size: size * 0.52)).foregroundStyle(.green)
                    .frame(width: size, height: size)
                    .background(.white, in: Circle())
            } else if let iconURL {
                AsyncImage(url: iconURL) { phase in
                    if let image = phase.image {
                        image.resizable().scaledToFill()
                            .frame(width: size, height: size)
                            .clipShape(Circle())
                    } else { fallback }
                }
            } else {
                fallback
            }
        }
        .frame(width: size, height: size)
        .shadow(color: .black.opacity(0.12), radius: 6, y: 3)
        .task(id: name) { await loadIcon() }
    }

    private func loadIcon() async {
        let term = Self.searchTerm(for: name)
        let key = "iconURL_\(term)"
        if let cached = UserDefaults.standard.string(forKey: key), let url = URL(string: cached) {
            iconURL = url; return
        }
        var comps = URLComponents(string: "https://itunes.apple.com/search")!
        comps.queryItems = [
            URLQueryItem(name: "term", value: term),
            URLQueryItem(name: "country", value: "CN"),
            URLQueryItem(name: "entity", value: "software"),
            URLQueryItem(name: "limit", value: "5"),
        ]
        guard let url = comps.url,
              let (data, _) = try? await URLSession.shared.data(from: url),
              let json = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
              let results = json["results"] as? [[String: Any]] else { return }
        // 优先名称完全匹配/包含搜索词的结果
        let best = results.first { ($0["trackName"] as? String)?.contains(term) == true } ?? results.first
        guard var art = best?["artworkUrl100"] as? String else { return }
        art = art.replacingOccurrences(of: "100x100bb", with: "512x512bb")
        if let u = URL(string: art) {
            UserDefaults.standard.set(art, forKey: key)
            iconURL = u
        }
    }

    private var fallback: some View {
        Circle()
            .fill(LinearGradient(colors: Theme.serviceColors(name),
                                 startPoint: .topLeading, endPoint: .bottomTrailing))
            .frame(width: size, height: size)
            .overlay {
                Text(String(name.prefix(1)))
                    .font(.headline).foregroundStyle(.white)
            }
    }
}

/// 液态玻璃：iOS 26+ 用系统 glassEffect，旧系统回退毛玻璃材质。
struct LiquidGlass<S: Shape>: ViewModifier {
    let shape: S
    var tint: Color? = nil
    var clear: Bool = false
    func body(content: Content) -> some View {
        if #available(iOS 26.0, *) {
            if clear {
                content.glassEffect(.clear.interactive(), in: shape)
            } else if let tint {
                content.glassEffect(.regular.tint(tint).interactive(), in: shape)
            } else {
                content.glassEffect(.regular.interactive(), in: shape)
            }
        } else {
            content.background(.ultraThinMaterial, in: shape)
        }
    }
}

extension View {
    func liquidGlass<S: Shape>(_ shape: S, tint: Color? = nil, clear: Bool = false) -> some View {
        modifier(LiquidGlass(shape: shape, tint: tint, clear: clear))
    }
}

/// 玻璃容器：iOS 26+ 用 GlassEffectContainer 让玻璃形体融合变形，旧系统直通。
struct GlassContainer<Content: View>: View {
    var spacing: CGFloat = 24
    @ViewBuilder var content: Content
    var body: some View {
        if #available(iOS 26.0, *) {
            GlassEffectContainer(spacing: spacing) { content }
        } else {
            content
        }
    }
}

extension View {
    /// 给玻璃形体打身份标记，状态切换时在容器内融合变形（Apple 官方 morph 做法）。
    @ViewBuilder
    func glassMorphID(_ id: String, in namespace: Namespace.ID) -> some View {
        if #available(iOS 26.0, *) {
            self.glassEffectID(id, in: namespace)
        } else {
            self
        }
    }
}


/// 彩色光晕背景：玻璃压在纯灰上看不见折射，必须有颜色在玻璃后面（Apple 演示同理）。
struct GlassBackdrop: View {
    @Environment(\.colorScheme) private var scheme
    var body: some View {
        ZStack {
            Color(.systemGroupedBackground)
            RadialGradient(colors: [Color.blue.opacity(scheme == .dark ? 0.45 : 0.38), .clear],
                           center: .topLeading, startRadius: 0, endRadius: 420)
            RadialGradient(colors: [Color.purple.opacity(scheme == .dark ? 0.42 : 0.34), .clear],
                           center: .topTrailing, startRadius: 0, endRadius: 380)
            RadialGradient(colors: [Color.orange.opacity(scheme == .dark ? 0.36 : 0.30), .clear],
                           center: .bottomTrailing, startRadius: 0, endRadius: 460)
            RadialGradient(colors: [Color.teal.opacity(scheme == .dark ? 0.34 : 0.28), .clear],
                           center: .bottomLeading, startRadius: 0, endRadius: 400)
        }
        .ignoresSafeArea()
    }
}
