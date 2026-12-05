import Foundation

/// One expense. Money is stored as Int64 paisa (100 paisa = 1 BDT).
struct Expense: Codable, Identifiable {
    let id: UUID
    var date: Date
    var amountPaisa: Int64
    var category: String
    var note: String
    var createdAt: Date

    init(
        id: UUID = UUID(),
        date: Date = Date(),
        amountPaisa: Int64,
        category: String,
        note: String = "",
        createdAt: Date = Date()
    ) {
        self.id = id
        self.date = date
        self.amountPaisa = amountPaisa
        self.category = category
        self.note = note
        self.createdAt = createdAt
    }
}

enum Bdt {
    static let categories = [
        "Food", "Transport", "Rent", "Bills", "Shopping", "Health", "Education", "Other"
    ]

    /// e.g. "৳ 1,234.50" — no ".00" when there is no remainder.
    static func fmt(_ paisa: Int64) -> String {
        let negative = paisa < 0
        let absValue = paisa.magnitude
        let taka = absValue / 100
        let remainder = absValue % 100
        let formatter = NumberFormatter()
        formatter.numberStyle = .decimal
        formatter.usesGroupingSeparator = true
        let takaText = formatter.string(from: NSNumber(value: taka)) ?? "\(taka)"
        let body = remainder == 0 ? takaText : "\(takaText).\(String(format: "%02d", remainder))"
        return "\(negative ? "-" : "")৳ \(body)"
    }

    /// Parses "1,234.5" into 123450 paisa. Nil for invalid or non-positive input.
    static func parsePaisa(_ text: String) -> Int64? {
        let cleaned = text
            .replacingOccurrences(of: ",", with: "")
            .replacingOccurrences(of: "৳", with: "")
            .trimmingCharacters(in: .whitespacesAndNewlines)
        guard !cleaned.isEmpty, let value = Double(cleaned), value.isFinite, value > 0 else { return nil }
        return Int64((value * 100).rounded())
    }
}

struct DayGroup: Identifiable {
    let date: Date
    let items: [Expense]
    var id: Date { date }
    var total: Int64 { items.reduce(Int64(0)) { $0 + $1.amountPaisa } }
}
