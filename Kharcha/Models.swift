import Foundation

/// One transaction. Money is stored as Int64 paisa (100 paisa = 1 BDT).
struct Tx: Codable, Identifiable {
    var id: UUID
    var date: Date
    var amountPaisa: Int64
    var category: String
    var note: String
    var paymentMethod: String
    var type: String
    var createdAt: Date

    static let expense = "expense"
    static let income = "income"

    init(
        id: UUID = UUID(),
        date: Date = Date(),
        amountPaisa: Int64,
        category: String,
        note: String = "",
        paymentMethod: String = "Cash",
        type: String = Tx.expense,
        createdAt: Date = Date()
    ) {
        self.id = id
        self.date = date
        self.amountPaisa = amountPaisa
        self.category = category
        self.note = note
        self.paymentMethod = paymentMethod
        self.type = type
        self.createdAt = createdAt
    }

    private enum CodingKeys: String, CodingKey {
        case id, date, amountPaisa, category, note, paymentMethod, type, createdAt
    }

    /// Decodes v1 records, which have no `type`, `paymentMethod` or `createdAt` fields.
    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        id = try c.decode(UUID.self, forKey: .id)
        date = try c.decode(Date.self, forKey: .date)
        amountPaisa = try c.decode(Int64.self, forKey: .amountPaisa)
        category = try c.decode(String.self, forKey: .category)
        note = try c.decodeIfPresent(String.self, forKey: .note) ?? ""
        paymentMethod = try c.decodeIfPresent(String.self, forKey: .paymentMethod) ?? "Cash"
        type = try c.decodeIfPresent(String.self, forKey: .type) ?? Tx.expense
        createdAt = try c.decodeIfPresent(Date.self, forKey: .createdAt) ?? date
    }

    var isIncome: Bool { type == Tx.income }

    /// Human-readable amount with a sign, for list rows.
    var signedAmount: String {
        (isIncome ? "+ " : "- ") + Bdt.fmt(amountPaisa, grouping: Bdt.grouping)
    }
}

enum Bdt {
    static let expenseCategories = [
        "Food", "Transport", "Rent", "Bills", "Shopping", "Health", "Education", "Other"
    ]
    static let incomeCategories = [
        "Salary", "Business", "Gift", "Investment", "Refund", "Other"
    ]
    static let paymentMethods = ["Cash", "Card", "Bank transfer", "Mobile banking", "Other"]
    static var grouping = true

    static func fmt(_ paisa: Int64, grouping: Bool = true) -> String {
        let negative = paisa < 0
        let value = paisa.magnitude
        let taka = value / 100
        let remainder = value % 100
        let formatter = NumberFormatter()
        formatter.numberStyle = .decimal
        formatter.usesGroupingSeparator = grouping
        let takaText = formatter.string(from: NSNumber(value: taka)) ?? "\(taka)"
        let body = remainder == 0 ? takaText : "\(takaText).\(String(format: "%02d", remainder))"
        return "\(negative ? "-" : "")৳ \(body)"
    }

    /// Parses "1,234.5" into paisa. Returns nil only for invalid input.
    static func parsePaisa(_ text: String) -> Int64? {
        let cleaned = text
            .replacingOccurrences(of: ",", with: "")
            .replacingOccurrences(of: "৳", with: "")
            .trimmingCharacters(in: .whitespacesAndNewlines)
        guard !cleaned.isEmpty, let value = Double(cleaned), value.isFinite else { return nil }
        return Int64((value * 100).rounded())
    }

    static func initial(_ category: String) -> String {
        category.first.map { String($0).uppercased() } ?? "?"
    }

    static func symbol(_ category: String) -> String {
        switch category {
        case "Food": return "fork.knife"
        case "Transport": return "car.fill"
        case "Rent": return "house.fill"
        case "Bills": return "doc.text.fill"
        case "Shopping": return "bag.fill"
        case "Health": return "heart.fill"
        case "Education": return "book.fill"
        case "Salary": return "banknote.fill"
        case "Business": return "briefcase.fill"
        case "Gift": return "gift.fill"
        case "Investment": return "chart.line.uptrend.xyaxis"
        case "Refund": return "arrow.uturn.left"
        default: return "circle.fill"
        }
    }

    static func categories(for type: String, custom: [String]) -> [String] {
        let base = type == Tx.income ? incomeCategories : expenseCategories
        let extra = custom.filter { !incomeCategories.contains($0) && !expenseCategories.contains($0) }
        return base + extra
    }
}

enum Dates {
    static var calendar: Calendar { Calendar.current }

    static func startOfDay(_ date: Date = Date()) -> Date { calendar.startOfDay(for: date) }

    static func startOfMonth(_ date: Date = Date()) -> Date {
        let parts = calendar.dateComponents([.year, .month], from: date)
        return calendar.date(from: parts) ?? date
    }

    static func previousMonthStart(_ date: Date = Date()) -> Date {
        calendar.date(byAdding: .month, value: -1, to: startOfMonth(date)) ?? date
    }

    static func daysBack(_ n: Int, from date: Date = Date()) -> Date {
        calendar.date(byAdding: .day, value: -n, to: startOfDay(date)) ?? date
    }

    static func monthsBack(_ n: Int, from date: Date = Date()) -> Date {
        calendar.date(byAdding: .month, value: -n, to: startOfMonth(date)) ?? date
    }

    static func isSameDay(_ a: Date, _ b: Date) -> Bool { calendar.isDate(a, inSameDayAs: b) }

    static func monthPrefix(_ date: Date) -> String {
        let parts = calendar.dateComponents([.year, .month], from: date)
        return String(format: "%04d-%02d", parts.year ?? 0, parts.month ?? 0)
    }

    static func label(_ date: Date) -> String {
        if isSameDay(date, Date()) { return "Today" }
        if isSameDay(date, daysBack(1)) { return "Yesterday" }
        let f = DateFormatter()
        f.dateFormat = "EEE, d MMM"
        return f.string(from: date)
    }

    static func monthLabel(_ date: Date) -> String {
        let f = DateFormatter()
        f.dateFormat = "MMMM yyyy"
        return f.string(from: date)
    }

    static func shortLabel(_ date: Date) -> String {
        let f = DateFormatter()
        f.dateFormat = "d MMM"
        return f.string(from: date)
    }

    static func monthShort(_ date: Date) -> String {
        let f = DateFormatter()
        f.dateFormat = "MMM"
        return f.string(from: date)
    }
}
