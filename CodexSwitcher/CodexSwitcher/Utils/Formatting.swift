import Foundation
import SwiftUI

/// Converts an API "used" percentage (0–100) into the percentage remaining, clamped to 0...100.
func remainingPercent(fromUsed usedPercent: Double?) -> Double? {
    guard let usedPercent else { return nil }
    return max(0, min(100, 100 - usedPercent))
}

/// Colors a quota value where `remainingPercent` is the percentage of quota remaining (0–100).
func quotaLevelColor(_ remainingPercent: Double?, fallback: Color) -> Color {
    guard let remainingPercent else { return .secondary }
    if remainingPercent <= 10 { return .red }
    if remainingPercent <= 30 { return .orange }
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
