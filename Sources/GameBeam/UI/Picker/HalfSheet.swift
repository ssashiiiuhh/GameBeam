import SwiftUI

/// A bottom-anchored half sheet: slides up from the bottom edge of the window
/// over a dimmed backdrop, with a drag handle, drag-to-dismiss, and Escape
/// support. Replaces full-window modal sheets for detail views.
public struct HalfSheet<Content: View>: View {
    @Binding var isPresented: Bool

    public let title: String
    public let icon: String
    public let panelHeight: CGFloat
    @ViewBuilder public let content: () -> Content

    @State private var dragOffset: CGFloat = 0

    public init(
        isPresented: Binding<Bool>,
        title: String,
        icon: String = "square.bottom.stack",
        panelHeight: CGFloat = 420,
        @ViewBuilder content: @escaping () -> Content
    ) {
        self._isPresented = isPresented
        self.title = title
        self.icon = icon
        self.panelHeight = panelHeight
        self.content = content
    }

    private var backdropOpacity: Double {
        1 - min(dragOffset / 140, 1)
    }

    public var body: some View {
        ZStack(alignment: .bottom) {
            if isPresented {
                // Dimmed backdrop — tap to dismiss
                Color.black
                    .opacity(0.35 * backdropOpacity)
                    .contentShape(Rectangle())
                    .onTapGesture(perform: dismiss)
                    .transition(.opacity)

                // Sheet panel
                panel
                    .transition(.move(edge: .bottom).combined(with: .opacity))
            }
        }
    }

    // MARK: - Panel
    private var panel: some View {
        VStack(spacing: 0) {
            // Drag handle + header (drag target for dismiss)
            VStack(spacing: 0) {
                Capsule()
                    .fill(Color.white.opacity(0.35))
                    .frame(width: 40, height: 5)
                    .padding(.top, 8)
                    .padding(.bottom, 8)

                HStack(spacing: 8) {
                    Image(systemName: icon)
                        .font(.scaled(13, weight: .semibold))
                        .foregroundColor(.cyan)

                    Text(title)
                        .font(.scaled(15, weight: .bold, relativeTo: .title3))
                        .foregroundColor(.white)

                    Spacer()

                    Button(action: dismiss) {
                        Image(systemName: "xmark")
                            .font(.scaled(11, weight: .bold))
                            .foregroundColor(.white.opacity(0.8))
                            .frame(width: 28, height: 28)
                            .background(Color.white.opacity(0.1))
                            .clipShape(Circle())
                            .frame(width: 44, height: 44)
                            .contentShape(Rectangle())
                    }
                    .buttonStyle(.plain)
                    .help("Close")
                }
                .padding(.horizontal, 16)
                .padding(.bottom, 8)
            }
            .gesture(
                DragGesture()
                    .onChanged { value in
                        dragOffset = max(0, value.translation.height)
                    }
                    .onEnded { value in
                        if value.translation.height > 90 {
                            dismiss()
                        } else {
                            withAnimation(.spring(response: 0.3, dampingFraction: 0.8)) {
                                dragOffset = 0
                            }
                        }
                    }
            )

            Divider()
                .background(Color.white.opacity(0.12))

            content()
                .frame(maxWidth: .infinity, maxHeight: .infinity)
        }
        .frame(height: panelHeight)
        .background(
            // Layered material: blur depth + dark tint keeps text legible
            ZStack {
                Rectangle().fill(.thinMaterial)
                Rectangle().fill(Color.black.opacity(0.35))
            }
            .clipShape(RoundedRectangle(cornerRadius: 22, style: .continuous))
        )
        .overlay(
            RoundedRectangle(cornerRadius: 22, style: .continuous)
                .strokeBorder(Color.white.opacity(0.18), lineWidth: 1)
        )
        .offset(y: dragOffset)
        // Escape closes the sheet
        .background {
            Button("") { dismiss() }
                .keyboardShortcut(.cancelAction)
                .opacity(0)
                .accessibilityLabel("Dismiss half sheet")
        }
    }

    private func dismiss() {
        dragOffset = 0
        withAnimation(.spring(response: 0.3, dampingFraction: 0.88)) {
            isPresented = false
        }
    }
}