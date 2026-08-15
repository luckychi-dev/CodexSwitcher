import Foundation
import SwiftUI

func quotaLevelColor(_ usedPercent: Double?, fallback: Color) -> Color {
    guard let usedPercent else { return .secondary }
    if usedPercent >= 90 { return .red }
    if usedPercent >= 70 { return .orange }
    return fallback
}

func formatNumber(_ value: Int) -> String {
    let formatter = NumberFormatter()
    formatter.numberStyle = .decimal
    return formatter.string(from: NSNumber(value: value)) ?? "\(value)"
}

func compactNumber(_ value: Int) -> String {
    if value >= 1_000_000 {
        return "\(value / 1_000_000)M"
    }
    if value >= 1000 {
        return "\(value / 1000)K"
    }
    return "\(value)"
}

func relativeTimeText(from date: Date) -> String {
    let formatter = RelativeDateTimeFormatter()
    formatter.unitsStyle = .abbreviated
    return formatter.localizedString(for: date, relativeTo: Date())
}

/// Masks email addresses inside `value` when privacy mode is enabled.
func maskEmail(in value: String, privacyMode: Bool) -> String {
    guard privacyMode else { return value }
    if let range = value.range(of: #"[\w.+-]+@[\w.-]+"#, options: .regularExpression) {
        let email = String(value[range])
        let parts = email.split(separator: "@", maxSplits: 1).map(String.init)
        let maskedEmail = "\(String((parts.first ?? "").prefix(2)))***@\(parts.count > 1 ? parts[1] : "")"
        return value.replacingCharacters(in: range, with: maskedEmail)
    }
    return value
}
