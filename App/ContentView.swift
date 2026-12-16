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
    @Namespace private var glassNamespace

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
                HStack {
                    navButton(index: 0, systemName: "creditcard")
                    Spacer()
                    navButton(index: 1, systemName: "calendar")
                    Spacer()
                    navButton(index: 2, systemName: "arrow.left.arrow.right")
                    Spacer()
                    navButton(index: 3, systemName: "person")
                }
                .padding(.horizontal, 18)
                .frame(height: 64)
                .liquidGlass(Capsule(), clear: true)
                .shadow(color: .black.opacity(0.15), radius: 18, y: 8)

                Button {
                    showingAdd = true
                } label: {
                    Image(systemName: "plus")
                        .font(.system(size: 26, weight: .semibold))
                        .foregroundStyle(.white)
                        .frame(width: 64, height: 64)
                        .liquidGlass(Circle(), tint: .black)
                        .shadow(color: .black.opacity(0.3), radius: 16, y: 8)
                }
            }
            }
            .padding(.horizontal, 20)
            .padding(.bottom, 12)
        }
        .background(GlassBackdrop())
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

    private func navButton(index: Int, systemName: String) -> some View {
        Button {
            withAnimation(.spring(response: 0.45, dampingFraction: 0.78)) { tab = index }
        } label: {
            Image(systemName: systemName)
                .font(.system(size: 21, weight: .semibold))
                .foregroundStyle(tab == index ? Color.black : Color.secondary)
                .frame(width: 48, height: 48)
                .background {
                    if tab == index {
                        Circle()
                            .fill(Color.white.opacity(0.92))
                            .shadow(color: .black.opacity(0.18), radius: 6, y: 2)
                            .glassMorphID("tabSelection", in: glassNamespace)
                    }
                }
                .scaleEffect(tab == index ? 1.08 : 1.0)
        }
    }
}
