import SwiftUI

struct LiquidGlassBackground: View {
    @Environment(\.colorScheme) private var colorScheme

    var body: some View {
        ZStack {
            Rectangle()
                .fill(.regularMaterial)
            LinearGradient(
                colors: [
                    Color.accentColor.opacity(colorScheme == .dark ? 0.20 : 0.12),
                    Color(nsColor: .windowBackgroundColor).opacity(colorScheme == .dark ? 0.56 : 0.72),
                    Color(nsColor: .controlAccentColor).opacity(colorScheme == .dark ? 0.10 : 0.07)
                ],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )
            Rectangle()
                .fill(colorScheme == .dark ? Color.black.opacity(0.16) : Color.white.opacity(0.08))
        }
        .ignoresSafeArea()
    }
}

struct LiquidGlassModifier: ViewModifier {
    let cornerRadius: CGFloat
    let tint: Color
    let isProminent: Bool

    func body(content: Content) -> some View {
        content
            .background {
                RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
                    .fill(.ultraThinMaterial)
                    .overlay(
                        RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
                            .fill(tint.opacity(isProminent ? 0.13 : 0.06))
                    )
            }
            .overlay {
                RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
                    .stroke(
                        LinearGradient(
                            colors: [
                                Color.white.opacity(isProminent ? 0.30 : 0.20),
                                tint.opacity(isProminent ? 0.28 : 0.16),
                                Color.black.opacity(0.08)
                            ],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        ),
                        lineWidth: 1
                    )
            }
            .shadow(color: Color.black.opacity(isProminent ? 0.16 : 0.08), radius: isProminent ? 18 : 10, x: 0, y: isProminent ? 10 : 5)
            .clipShape(RoundedRectangle(cornerRadius: cornerRadius, style: .continuous))
    }
}

extension View {
    func liquidGlass(
        cornerRadius: CGFloat = 8,
        tint: Color = Color.accentColor,
        isProminent: Bool = false
    ) -> some View {
        modifier(LiquidGlassModifier(cornerRadius: cornerRadius, tint: tint, isProminent: isProminent))
    }
}
