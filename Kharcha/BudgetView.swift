import SwiftUI

struct BudgetView: View {
    @ObservedObject var store: ExpenseStore
    @Environment(\.dismiss) private var dismiss

    @State private var daily = ""
    @State private var monthly = ""
    @State private var threshold = ""
    @State private var selectedCategory = Bdt.expenseCategories[0]
    @State private var categoryAmount = ""

    private var allCategories: [String] {
        (Bdt.expenseCategories + Bdt.incomeCategories + store.customCategories).uniqued()
    }

    var body: some View {
        NavigationStack {
            Form {
                Section("Daily budget (BDT)") {
                    TextField("e.g. 2000", text: $daily).keyboardType(.decimalPad)
                }
                Section("Monthly budget (BDT)") {
                    TextField("e.g. 30000", text: $monthly).keyboardType(.decimalPad)
                }
                Section("Warn at (% of daily budget)") {
                    TextField("80", text: $threshold).keyboardType(.numberPad)
                }

                Section("Category budgets") {
                    Picker("Category", selection: $selectedCategory) {
                        ForEach(allCategories, id: \.self) { Text($0) }
                    }
                    TextField("Limit in BDT", text: $categoryAmount).keyboardType(.decimalPad)
                    Button("Save category limit") { saveCategory() }
                    ForEach(store.categoryBudgets.keys.sorted(), id: \.self) { category in
                        HStack {
                            Text(category)
                            Spacer()
                            Text(Bdt.fmt(store.categoryBudgets[category] ?? 0, grouping: Bdt.grouping))
                                .foregroundStyle(Color.khSecondary)
                        }
                        .swipeActions {
                            Button(role: .destructive) {
                                store.setCategoryBudget(category, 0)
                            } label: { Label("Remove", systemImage: "trash") }
                        }
                    }
                }

                Section {
                    Text("Leave a field empty to disable that budget. Warnings appear on the dashboard when spending reaches the chosen percentage.")
                        .font(.caption)
                        .foregroundStyle(Color.khSecondary)
                }
            }
            .navigationTitle("Budgets")
            .navigationBarTitleDisplayMode(.inline)
            .onAppear {
                daily = amountText(store.dailyBudgetPaisa)
                monthly = amountText(store.monthlyBudgetPaisa)
                threshold = "\(store.threshold)"
                if !allCategories.contains(selectedCategory) {
                    selectedCategory = allCategories.first ?? ""
                }
            }
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Save") {
                        store.dailyBudgetPaisa = Bdt.parsePaisa(daily) ?? 0
                        store.monthlyBudgetPaisa = Bdt.parsePaisa(monthly) ?? 0
                        store.threshold = (Int(threshold) ?? 80).clamped(to: 1...100)
                        dismiss()
                    }
                }
            }
        }
    }

    private func amountText(_ paisa: Int64) -> String {
        paisa > 0 ? String(format: "%g", Double(paisa) / 100.0) : ""
    }

    private func saveCategory() {
        let value = Bdt.parsePaisa(categoryAmount) ?? 0
        store.setCategoryBudget(selectedCategory, value)
        categoryAmount = ""
    }
}

extension Comparable {
    func clamped(to range: ClosedRange<Self>) -> Self {
        min(max(self, range.lowerBound), range.upperBound)
    }
}
