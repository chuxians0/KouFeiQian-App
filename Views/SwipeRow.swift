import SwiftUI

/// 左滑露出编辑/删除（ScrollView 里也能用）。
struct SwipeRow<Content: View>: View {
    var onEdit: () -> Void
    var onDelete: () -> Void
    var onPaid: (() -> Void)? = nil
    @ViewBuilder var content: Content
    @State private var offset: CGFloat = 0

    var body: some View {
        ZStack(alignment: .trailing) {
            Color.clear
            HStack(spacing: 8) {
                if let onPaid {
                    Button { close(); onPaid() } label: {
                        VStack(spacing: 2) { Image(systemName: "checkmark.circle"); Text("已付").font(.caption) }
                            .frame(width: 62).frame(maxHeight: .infinity)
                            .background(Color.green, in: RoundedRectangle(cornerRadius: 18))
                            .foregroundStyle(.white)
                    }
                }
                Button { close(); onEdit() } label: {
                    VStack(spacing: 2) { Image(systemName: "pencil"); Text("编辑").font(.caption) }
                        .frame(width: 62).frame(maxHeight: .infinity)
                        .background(Color.blue, in: RoundedRectangle(cornerRadius: 18))
                        .foregroundStyle(.white)
                }
                Button { close(); onDelete() } label: {
                    VStack(spacing: 2) { Image(systemName: "trash"); Text("删除").font(.caption) }
                        .frame(width: 62).frame(maxHeight: .infinity)
                        .background(Color.red, in: RoundedRectangle(cornerRadius: 18))
                        .foregroundStyle(.white)
                }
            }
            .opacity(offset < -4 ? 1 : 0)
            content
                .offset(x: offset)
                .background(Color(.systemGroupedBackground), in: RoundedRectangle(cornerRadius: 20))
                .gesture(
                    DragGesture(minimumDistance: 18)
                        .onChanged { v in
                            if abs(v.translation.width) > abs(v.translation.height) {
                                offset = min(0, max(onPaid == nil ? -140 : -210, v.translation.width))
                            }
                        }
                        .onEnded { v in
                            withAnimation(.spring(response: 0.35, dampingFraction: 0.85)) {
                                offset = v.translation.width < -60 ? (onPaid == nil ? -140 : -210) : 0
                            }
                        }
                )
        }
    }
    private func close() { withAnimation { offset = 0 } }
}
