import Foundation

final class ExpenseStore: ObservableObject {
    @Published var items: [Tx] = [] {
        didSet { saveItems() }
    }
    @Published var dailyBudgetPaisa: Int64 {
        didSet { defaults.set(dailyBudgetPaisa, forKey: "kharcha_daily_budget") }
    }
    @Published var monthlyBudgetPaisa: Int64 {
        didSet { defaults.set(monthlyBudgetPaisa, forKey: "kharcha_monthly_budget") }
    }
    @Published var threshold: Int {
        didSet { defaults.set(threshold, forKey: "kharcha_threshold") }
    }
    @Published var categoryBudgets: [String: Int64] {
        didSet { saveDictionary(categoryBudgets, key: "kharcha_category_budgets") }
    }
    @Published var customCategories: [String] {
        didSet { saveArray(customCategories, key: "kharcha_custom_categories") }
    }
    @Published var grouping: Bool {
        didSet {
            defaults.set(grouping, forKey: "kharcha_grouping")
            Bdt.grouping = grouping
        }
    }
    @Published var themeMode: Int {
        didSet { defaults.set(themeMode, forKey: "theme_mode") }
    }
    @Published var lastCategory: String {
        didSet { defaults.set(lastCategory, forKey: "kharcha_last_category") }
    }

    private let defaults = UserDefaults.standard
    private let fileURL: URL
    private let legacyURL: URL

    init() {
        let documents = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)[0]
        fileURL = documents.appendingPathComponent("kharcha-v2.json")
        legacyURL = documents.appendingPathComponent("expenses.json")

        dailyBudgetPaisa = Int64(defaults.integer(forKey: "kharcha_daily_budget"))
        monthlyBudgetPaisa = Int64(defaults.integer(forKey: "kharcha_monthly_budget"))
        let savedThreshold = defaults.integer(forKey: "kharcha_threshold")
        threshold = savedThreshold > 0 ? savedThreshold : 80
        categoryBudgets = Self.loadDictionary(key: "kharcha_category_budgets")
        customCategories = Self.loadArray(key: "kharcha_custom_categories")
        grouping = defaults.object(forKey: "kharcha_grouping") as? Bool ?? true
        themeMode = defaults.integer(forKey: "theme_mode")
        lastCategory = defaults.string(forKey: "kharcha_last_category") ?? ""
        Bdt.grouping = grouping
        loadItems()
    }

    private func loadItems() {
        let decoder = JSONDecoder()
        if let data = try? Data(contentsOf: fileURL) {
            if let decoded = try? decoder.decode([Tx].self, from: data) {
                items = decoded.sorted { $0.createdAt > $1.createdAt }
                return
            }
            // The file exists but will not decode. Never fall through to an empty
            // store here: the next save would overwrite it and the records would be
            // gone for good. Move it aside so it can still be recovered by hand.
            quarantine(fileURL, reason: "kharcha-v2.json could not be decoded")
        }
        // Migrate v1 data without discarding it.
        if let data = try? Data(contentsOf: legacyURL) {
            if let decoded = try? decoder.decode([Tx].self, from: data) {
                items = decoded.sorted { $0.createdAt > $1.createdAt }
                saveItems()
            } else {
                quarantine(legacyURL, reason: "expenses.json could not be decoded")
            }
        }
    }

    /// Renames an unreadable store so it survives the next save, and records why.
    private func quarantine(_ url: URL, reason: String) {
        guard FileManager.default.fileExists(atPath: url.path) else { return }
        let stamp = Int(Date().timeIntervalSince1970)
        let target = url.deletingLastPathComponent()
            .appendingPathComponent("\(url.lastPathComponent).corrupt-\(stamp)")
        try? FileManager.default.moveItem(at: url, to: target)
        Diagnostics.record(
            "store quarantined",
            """
            \(reason)
            Original: \(url.lastPathComponent)
            Preserved as: \(target.lastPathComponent)
            A fresh store was started. The original file is still in the app's \
            Documents directory and can be recovered manually.
            """
        )
    }

    private func saveItems() {
        guard let data = try? JSONEncoder().encode(items) else { return }
        try? data.write(to: fileURL, options: .atomic)
    }

    private func saveDictionary(_ value: [String: Int64], key: String) {
        guard let data = try? JSONEncoder().encode(value) else { return }
        defaults.set(data, forKey: key)
    }

    private static func loadDictionary(key: String) -> [String: Int64] {
        guard let data = UserDefaults.standard.data(forKey: key),
              let value = try? JSONDecoder().decode([String: Int64].self, from: data) else { return [:] }
        return value
    }

    private func saveArray(_ value: [String], key: String) {
        guard let data = try? JSONEncoder().encode(value) else { return }
        defaults.set(data, forKey: key)
    }

    private static func loadArray(key: String) -> [String] {
        guard let data = UserDefaults.standard.data(forKey: key),
              let value = try? JSONDecoder().decode([String].self, from: data) else { return [] }
        return value
    }

    @discardableResult
    func add(_ tx: Tx) -> Tx {
        items.append(tx)
        items.sort { $0.createdAt > $1.createdAt }
        lastCategory = tx.category
        return tx
    }

    func update(_ tx: Tx) {
        guard let index = items.firstIndex(where: { $0.id == tx.id }) else { return }
        items[index] = tx
        items.sort { $0.createdAt > $1.createdAt }
    }

    func delete(_ id: UUID) { items.removeAll { $0.id == id } }

    func clearAll() { items.removeAll() }

    func replaceAll(_ list: [Tx]) {
        items = list.sorted { $0.createdAt > $1.createdAt }
    }

    func setCategoryBudget(_ category: String, _ paisa: Int64) {
        var updated = categoryBudgets
        if paisa <= 0 { updated.removeValue(forKey: category) }
        else { updated[category] = paisa }
        categoryBudgets = updated
    }

    func addCategory(_ name: String) {
        let clean = String(name.prefix(24)).trimmingCharacters(in: .whitespacesAndNewlines)
        guard !clean.isEmpty, !customCategories.contains(clean) else { return }
        customCategories.append(clean)
    }

    func removeCategory(_ name: String) {
        customCategories.removeAll { $0 == name }
    }

    func total(since start: Date, type: String? = nil) -> Int64 {
        items.filter { item in
            item.date >= start && (type == nil || item.type == type)
        }.reduce(Int64(0)) { $0 + $1.amountPaisa }
    }

    func monthlyExpense(_ date: Date = Date()) -> Int64 {
        total(since: Dates.startOfMonth(date), type: Tx.expense)
    }

    func monthlyIncome(_ date: Date = Date()) -> Int64 {
        total(since: Dates.startOfMonth(date), type: Tx.income)
    }

    func todayExpense(_ date: Date = Date()) -> Int64 {
        items.filter { Dates.isSameDay($0.date, date) && !$0.isIncome }
            .reduce(Int64(0)) { $0 + $1.amountPaisa }
    }

    func categoryTotals(from start: Date, to end: Date = Date()) -> [(name: String, value: Int64)] {
        let rows = items.filter { $0.date >= start && $0.date <= end && !$0.isIncome }
        let grouped = Dictionary(grouping: rows) { $0.category }
            .mapValues { $0.reduce(Int64(0)) { $0 + $1.amountPaisa } }
        return grouped.map { (name: $0.key, value: $0.value) }.sorted { $0.value > $1.value }
    }

    func exportCSV() -> String {
        var lines = ["Date,Type,Category,Amount (BDT),Note,Payment method"]
        let formatter = DateFormatter()
        formatter.dateFormat = "yyyy-MM-dd HH:mm"
        for tx in items {
            func cell(_ value: String) -> String { "\"\(value.replacingOccurrences(of: "\"", with: "\"\""))\"" }
            lines.append([
                cell(formatter.string(from: tx.date)),
                cell(tx.type),
                cell(tx.category),
                String(Double(tx.amountPaisa) / 100.0),
                cell(tx.note),
                cell(tx.paymentMethod)
            ].joined(separator: ","))
        }
        return lines.joined(separator: "\n")
    }

    func backupJSON() -> String {
        let payload: [String: Any] = [
            "app": "kharcha",
            "version": 2,
            "transactions": trySubmit()
        ]
        guard let data = try? JSONSerialization.data(withJSONObject: payload, options: [.prettyPrinted]) else {
            return "{}"
        }
        return String(data: data, encoding: .utf8) ?? "{}"
    }

    private func trySubmit() -> [Any] {
        guard let data = try? JSONEncoder().encode(items),
              let array = try? JSONSerialization.jsonObject(with: data) as? [Any] else { return [] }
        return array
    }

    func importBackup(_ text: String) throws -> [Tx] {
        guard let data = text.data(using: .utf8) else { throw NSError(domain: "Kharcha", code: 1) }
        let decoder = JSONDecoder()
        if let array = try? decoder.decode([Tx].self, from: data) { return array }
        struct Envelope: Codable { let transactions: [Tx] }
        let envelope = try decoder.decode(Envelope.self, from: data)
        return envelope.transactions
    }
}
