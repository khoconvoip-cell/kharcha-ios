import SwiftUI

struct BudgetView: View {
    @ObservedObject var store: ExpenseStore
    @Environment(\.dismiss) private var dismiss
    @State private var amount = ""

    var body: some View {
        NavigationStack {
            Form {
                Section("Daily budget (BDT)") {
                    TextField("e.g. 2000", text: $amount)
                        .keyboardType(.decimalPad)
                }
                Section {
                    Text("Leave empty to disable the budget. Daily totals are compared against this amount.")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
            }
            .navigationTitle("Budget")
            .onAppear {
                if store.dailyBudgetPaisa > 0 {
                    let taka = Double(store.dailyBudgetPaisa) / 100.0
                    amount = String(format: "%g", taka)
                }
            }
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Save") {
                        store.dailyBudgetPaisa = Bdt.parsePaisa(amount) ?? 0
                        dismiss()
                    }
                }
            }
        }
    }
}
