import SwiftUI

/// 左滑露出已付/编辑/删除（ScrollView 里也能用）。
struct SwipeRow<Content: View>: View {
    var onEdit: () -> Void
    var onDelete: () -> Void
    var onPaid: (() -> Void)? = nil
    @ViewBuilder var content: Content
    @State private var offset: CGFloat = 0
    private var revealWidth: CGFloat { onPaid == nil ? 140 : 210 }

    var body: some View {
        ZStack(alignment: .trailing) {
            HStack(spacing: 8) {
                if let onPaid {
                    actionButton("已付", "checkmark.circle", .green) { close(); onPaid() }
                }
                actionButton("编辑", "pencil", .blue) { close(); onEdit() }
                actionButton("删除", "trash", .red) { close(); onDelete() }
            }
            .frame(width: revealWidth)
            content
                .frame(maxWidth: .infinity)
                .offset(x: offset)
                .gesture(
                    DragGesture(minimumDistance: 15)
                        .onChanged { v in
                            guard abs(v.translation.width) > abs(v.translation.height) else { return }
                            offset = min(0, max(-revealWidth, v.translation.width))
                        }
                        .onEnded { v in
                            withAnimation(.spring(response: 0.35, dampingFraction: 0.85)) {
                                offset = v.translation.width < -50 ? -revealWidth : 0
                            }
                        }
                )
        }
        .clipped()
    }

    private func actionButton(_ title: String, _ icon: String, _ color: Color,
                              action: @escaping () -> Void) -> some View {
        Button(action: action) {
            VStack(spacing: 2) {
                Image(systemName: icon)
                Text(title).font(.caption)
            }
            .frame(width: 62).frame(maxHeight: .infinity)
            .background(color, in: RoundedRectangle(cornerRadius: 18))
            .foregroundStyle(.white)
        }
        .buttonStyle(.plain)
    }

    private func close() { withAnimation { offset = 0 } }
}
