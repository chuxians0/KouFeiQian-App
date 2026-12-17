import SwiftUI

/// 左滑露出编辑/删除（ScrollView 里也能用）。
struct SwipeRow<Content: View>: View {
    var onEdit: () -> Void
    var onDelete: () -> Void
    @ViewBuilder var content: Content
    @State private var offset: CGFloat = 0

    var body: some View {
        ZStack(alignment: .trailing) {
            HStack(spacing: 8) {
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
            content
                .offset(x: offset)
                .gesture(
                    DragGesture(minimumDistance: 18)
                        .onChanged { v in
                            if abs(v.translation.width) > abs(v.translation.height) {
                                offset = min(0, max(-140, v.translation.width))
                            }
                        }
                        .onEnded { v in
                            withAnimation(.spring(response: 0.35, dampingFraction: 0.85)) {
                                offset = v.translation.width < -60 ? -140 : 0
                            }
                        }
                )
        }
    }
    private func close() { withAnimation { offset = 0 } }
}
