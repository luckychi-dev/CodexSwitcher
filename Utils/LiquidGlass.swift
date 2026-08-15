import SwiftUI

struct LiquidGlassBackground: View {
    let themeMode: AppThemeMode

    var body: some View {
        ZStack {
            Rectangle()
                .fill(.regularMaterial)
            LinearGradient(
                colors: [
                    themeMode.accent.opacity(themeMode == .dark ? 0.22 : 0.16),
                    Color(nsColor: .windowBackgroundColor).opacity(themeMode == .dark ? 0.54 : 0.70),
                    Color(nsColor: .controlAccentColor).opacity(themeMode == .dark ? 0.10 : 0.08)
                ],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )
            Rectangle()
                .fill(themeMode == .dark ? Color.black.opacity(0.18) : Color.white.opacity(0.10))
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
