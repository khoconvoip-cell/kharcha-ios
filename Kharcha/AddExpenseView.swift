import SwiftUI

struct AddExpenseView: View {
    @ObservedObject var store: ExpenseStore
    @Environment(\.dismiss) private var dismiss

    @State private var amount = ""
    @State private var category = Bdt.categories[0]
    @State private var note = ""
    @State private var date = Date()
    @State private var error: String?

    var body: some View {
        NavigationStack {
            Form {
                Section("Amount (BDT)") {
                    TextField("0.00", text: $amount)
                        .keyboardType(.decimalPad)
                }
                Section("Category") {
                    Picker("Category", selection: $category) {
                        ForEach(Bdt.categories, id: \.self) { Text($0) }
                    }
                }
                Section("Details") {
                    TextField("Note (optional)", text: $note)
                    DatePicker("Date", selection: $date, displayedComponents: .date)
                }
                if let error {
                    Section {
                        Text(error).foregroundStyle(.red)
                    }
                }
            }
            .navigationTitle("Add Expense")
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Save") {
                        guard let paisa = Bdt.parsePaisa(amount), paisa > 0 else {
                            error = "Enter a valid amount"
                            return
                        }
                        store.add(Expense(
                            date: date,
                            amountPaisa: paisa,
                            category: category,
                            note: note.trimmingCharacters(in: .whitespacesAndNewlines)
                        ))
                        dismiss()
                    }
                }
            }
        }
    }
}
