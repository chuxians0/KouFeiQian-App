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

/// 真实品牌图标：联网拉取服务官网 favicon，失败回退首字圆圈。
struct ServiceIconView: View {
    let name: String
    var size: CGFloat = 46

    static func domain(for name: String) -> String? {
        switch name {
        case let n where n.contains("网易云"): return "music.163.com"
        case let n where n.contains("汽水"): return "qishui.douyin.com"
        case let n where n.contains("iCloud") || n.contains("Apple"): return "icloud.com"
        case let n where n.contains("美团"): return "meituan.com"
        case let n where n.contains("哔哩") || n.contains("B站"): return "bilibili.com"
        case let n where n.contains("腾讯视频"): return "v.qq.com"
        case let n where n.contains("爱奇艺"): return "iqiyi.com"
        case let n where n.contains("88VIP") || n.contains("淘宝"): return "taobao.com"
        case let n where n.contains("京东"): return "jd.com"
        case let n where n.contains("微信"): return "weixin.qq.com"
        case let n where n.contains("支付宝"): return "alipay.com"
        case let n where n.contains("ChatGPT") || n.contains("OpenAI"): return "chatgpt.com"
        case let n where n.contains("知乎"): return "zhihu.com"
        case let n where n.contains("抖音"): return "douyin.com"
        case let n where n.contains("饿了么"): return "ele.me"
        case let n where n.contains("拼多多"): return "pinduoduo.com"
        case let n where n.contains("百度"): return "baidu.com"
        case let n where n.contains("优酷"): return "youku.com"
        case let n where n.contains("芒果"): return "mgtv.com"
        case let n where n.contains("QQ音乐"): return "y.qq.com"
        case let n where n.contains("酷狗"): return "kugou.com"
        case let n where n.contains("工商"): return "icbc.com.cn"
        case let n where n.contains("农业银行"): return "abchina.com"
        case let n where n.contains("建设银行"): return "ccb.com"
        case let n where n.contains("中国银行"): return "boc.cn"
        case let n where n.contains("交通银行"): return "bankcomm.com"
        case let n where n.contains("招商"): return "cmbchina.com"
        case let n where n.contains("邮储"): return "psbc.com"
        case let n where n.contains("浦发"): return "spdb.com.cn"
        case let n where n.contains("兴业"): return "cib.com.cn"
        case let n where n.contains("中信"): return "citicbank.com"
        case let n where n.contains("民生"): return "cmbc.com.cn"
        case let n where n.contains("光大"): return "cebbank.com"
        case let n where n.contains("平安"): return "pingan.com"
        case let n where n.contains("广发"): return "cgbchina.com.cn"
        case let n where n.contains("华夏"): return "hxb.com.cn"
        case let n where n.contains("银行卡") || n.contains("银联"): return "unionpay.com"
        default: return nil
        }
    }

    var body: some View {
        Group {
            if name.contains("现金") {
                Image(systemName: "banknote.fill")
                    .font(.system(size: size * 0.52)).foregroundStyle(.green)
                    .frame(width: size, height: size)
                    .background(.white, in: Circle())
            } else
            if let domain = Self.domain(for: name),
               let url = URL(string: "https://icons.duckduckgo.com/ip3/\(domain).ico") {
                AsyncImage(url: url) { phase in
                    if let image = phase.image {
                        image.resizable().scaledToFit()
                            .padding(size * 0.16)
                            .frame(width: size, height: size)
                            .background(.white, in: Circle())
                    } else {
                        fallback
                    }
                }
            } else {
                fallback
            }
        }
        .frame(width: size, height: size)
        .shadow(color: .black.opacity(0.12), radius: 6, y: 3)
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
