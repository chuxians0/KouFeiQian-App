import SwiftUI
import SwiftData

/// 根视图：悬浮胶囊导航（3 图标）+ 独立圆形加号，对齐参考图 v3。
struct ContentView: View {
    @Environment(\.modelContext) private var context
    @State private var tab: Int = {
        let args = ProcessInfo.processInfo.arguments
        if let i = args.firstIndex(of: "-tab"), i + 1 < args.count {
            return Int(args[i + 1]) ?? 0
        }
        return 0
    }()
    @State private var showingAdd = false
    @State private var showingStats = false
    @AppStorage("appearance") private var appearance = "system"
    @Namespace private var glassNamespace
    @State private var dragCenter: CGFloat? = nil
    private let tabIcons = ["creditcard", "calendar", "arrow.left.arrow.right", "person"]

    var body: some View {
        ZStack(alignment: .bottom) {
            Group {
                switch tab {
                case 0: HomeView()
                case 1: CalendarView()
                case 2: LedgerView()
                default: WalletView()
                }
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .id(tab)
            .transition(.opacity.combined(with: .scale(scale: 0.985)))

            GlassContainer(spacing: 24) {
            HStack(spacing: 14) {
                GeometryReader { geo in
                    let slot = geo.size.width / 4
                    let center = dragCenter ?? (slot * (CGFloat(tab) + 0.5))
                    let stretch = dragCenter == nil ? 1.0 : 1.45
                    ZStack {
                        Capsule()
                            .fill(.clear)
                            .liquidGlass(Capsule(), tint: .white)
                            .glassMorphID("tabSelection", in: glassNamespace)
                            .frame(width: 56, height: 48)
                            .scaleEffect(x: stretch, y: dragCenter == nil ? 1.0 : 0.88)
                            .animation(.spring(response: 0.35, dampingFraction: 0.7), value: dragCenter == nil)
                            .position(x: center, y: 32)
                        HStack(spacing: 0) {
                            ForEach(0..<4, id: \.self) { i in
                                Image(systemName: tabIcons[i])
                                    .font(.system(size: 21, weight: .semibold))
                                    .foregroundStyle(tab == i ? Color.black : Color.secondary)
                                    .frame(width: slot, height: 64)
                                    .scaleEffect(tab == i ? 1.1 : 1.0)
                            }
                        }
                    }
                    .contentShape(Capsule())
                    .gesture(
                        DragGesture(minimumDistance: 0)
                            .onChanged { v in
                                dragCenter = min(max(v.location.x, slot / 2), geo.size.width - slot / 2)
                                let i = min(3, max(0, Int(v.location.x / slot)))
                                if i != tab { tab = i }
                            }
                            .onEnded { v in
                                let i = min(3, max(0, Int(v.location.x / slot)))
                                withAnimation(.spring(response: 0.42, dampingFraction: 0.72)) {
                                    tab = i
                                    dragCenter = nil
                                }
                            }
                    )
                }
                .frame(height: 64)
                .liquidGlass(Capsule(), clear: true)
                .overlay(Capsule().stroke(LinearGradient(colors: [.white.opacity(0.55), .white.opacity(0.08), .white.opacity(0.35)], startPoint: .topLeading, endPoint: .bottomTrailing), lineWidth: 1))
                .shadow(color: .black.opacity(0.15), radius: 18, y: 8)

                Button {
                    showingAdd = true
                } label: {
                    Image(systemName: "plus")
                        .font(.system(size: 26, weight: .semibold))
                        .foregroundStyle(.white)
                        .frame(width: 64, height: 64)
                        .liquidGlass(Circle(), tint: .black)
                        .overlay(Circle().stroke(LinearGradient(colors: [.white.opacity(0.5), .clear, .white.opacity(0.3)], startPoint: .topLeading, endPoint: .bottomTrailing), lineWidth: 1))
                        .shadow(color: .black.opacity(0.3), radius: 16, y: 8)
                }
            }
            }
            .padding(.horizontal, 20)
            .padding(.bottom, 12)
        }
        .background(GlassBackdrop())
        .preferredColorScheme(appearance == "light" ? .light : appearance == "dark" ? .dark : nil)
        .sheet(isPresented: $showingAdd) {
            AddSubscriptionView()
        }
        .sheet(isPresented: $showingStats) {
            StatsView()
        }
        .onAppear {
            let args = ProcessInfo.processInfo.arguments
            if let i = args.firstIndex(of: "-sheet"), i + 1 < args.count {
                if args[i + 1] == "add" { showingAdd = true }
                if args[i + 1] == "stats" { showingStats = true }
            }
        }
        .task { SampleData.seedIfNeeded(context: context) }
    }

}
