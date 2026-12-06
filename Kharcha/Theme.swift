import SwiftUI

extension UIColor {
    convenience init(rgb: Int) {
        let r = CGFloat((rgb >> 16) & 0xFF) / 255
        let g = CGFloat((rgb >> 8) & 0xFF) / 255
        let b = CGFloat(rgb & 0xFF) / 255
        self.init(red: r, green: g, blue: b, alpha: 1)
    }

    /// Adaptive color: light value in light mode, dark value in dark mode.
    convenience init(light: Int, dark: Int) {
        self.init { traits in
            UIColor(rgb: traits.userInterfaceStyle == .dark ? dark : light)
        }
    }
}

extension Color {
    static let khPrimary = Color(uiColor: UIColor(light: 0x168568, dark: 0x2DB58E))
    static let khBackground = Color(uiColor: UIColor(light: 0xF7F8F5, dark: 0x111815))
    static let khSurface = Color(uiColor: UIColor(light: 0xFFFFFF, dark: 0x1B241F))
    static let khSurfaceVariant = Color(uiColor: UIColor(light: 0xF1F5F2, dark: 0x25312A))
    static let khText = Color(uiColor: UIColor(light: 0x202824, dark: 0xEAF1EC))
    static let khSecondary = Color(uiColor: UIColor(light: 0x87918B, dark: 0x94A39A))
    static let khExpense = Color(uiColor: UIColor(light: 0xE87970, dark: 0xF08B82))
    static let khIncome = Color(uiColor: UIColor(light: 0x168568, dark: 0x2DB58E))
    static let khWarning = Color(uiColor: UIColor(light: 0xE6A23C, dark: 0xF0B45D))
    static let khDivider = Color(uiColor: UIColor(light: 0xE6EBE7, dark: 0x2E3B33))

    static func khCategory(_ category: String) -> Color {
        switch category {
        case "Food": return Color(uiColor: UIColor(light: 0xE87970, dark: 0xF08B82))
        case "Transport": return Color(uiColor: UIColor(light: 0x5B8DEF, dark: 0x8FB6FF))
        case "Rent": return Color(uiColor: UIColor(light: 0xE6A23C, dark: 0xF0B45D))
        case "Bills": return Color(uiColor: UIColor(light: 0x9B7BE8, dark: 0xC0A9F5))
        case "Shopping": return Color(uiColor: UIColor(light: 0xD96BA8, dark: 0xEE9BC6))
        case "Health": return Color(uiColor: UIColor(light: 0x4FBF9F, dark: 0x7BD8BC))
        case "Education": return Color(uiColor: UIColor(light: 0x4FA8C5, dark: 0x87CBE0))
        case "Salary", "Business", "Investment": return .khIncome
        case "Gift", "Refund": return Color(uiColor: UIColor(light: 0x7BBF6A, dark: 0xA4D898))
        default: return .khSecondary
        }
    }
}

struct KhCard: ViewModifier {
    func body(content: Content) -> some View {
        content
            .background(Color.khSurface, in: RoundedRectangle(cornerRadius: 20, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: 20, style: .continuous)
                    .stroke(Color.khDivider, lineWidth: 1)
            )
    }
}

extension View {
    func khCard() -> some View { modifier(KhCard()) }
}

struct SectionTitle: View {
    let text: String
    var body: some View {
        Text(text)
            .font(.caption.weight(.bold))
            .foregroundStyle(Color.khSecondary)
            .textCase(.uppercase)
    }
}
