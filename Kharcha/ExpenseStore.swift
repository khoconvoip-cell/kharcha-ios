import Foundation

final class ExpenseStore: ObservableObject {
    @Published var expenses: [Expense] = []
    @Published var dailyBudgetPaisa: Int64 {
        didSet {
            UserDefaults.standard.set(dailyBudgetPaisa, forKey: "daily_budget_paisa")
        }
    }

    private let fileURL: URL

    init() {
        let documents = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)[0]
        fileURL = documents.appendingPathComponent("expenses.json")
        dailyBudgetPaisa = Int64(UserDefaults.standard.integer(forKey: "daily_budget_paisa"))
        load()
    }

    private func load() {
        guard let data = try? Data(contentsOf: fileURL),
              let decoded = try? JSONDecoder().decode([Expense].self, from: data) else { return }
        expenses = decoded.sorted { $0.date > $1.date }
    }

    private func save() {
        guard let data = try? JSONEncoder().encode(expenses) else { return }
        try? data.write(to: fileURL, options: .atomic)
    }

    func add(_ expense: Expense) {
        expenses.append(expense)
        expenses.sort { $0.date > $1.date }
        save()
    }

    func delete(_ expense: Expense) {
        expenses.removeAll { $0.id == expense.id }
        save()
    }

    func total(since start: Date) -> Int64 {
        expenses.filter { $0.date >= start }.reduce(Int64(0)) { $0 + $1.amountPaisa }
    }
}
