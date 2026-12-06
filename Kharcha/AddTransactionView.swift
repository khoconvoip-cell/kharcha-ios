import SwiftUI

struct AddTransactionView: View {
    @ObservedObject var store: ExpenseStore
    @Environment(\.dismiss) private var dismiss

    let editing: Tx?
    let presetType: String?
    let onSaved: (Tx, Bool) -> Void

    @State private var type: String
    @State private var amount = ""
    @State private var category = ""
    @State private var note = ""
    @State private var date = Date()
    @State private var payment = Bdt.paymentMethods[0]
    @State private var errorText: String?
    @State private var saving = false

    init(
        store: ExpenseStore,
        editing: Tx? = nil,
        presetType: String? = nil,
        onSaved: @escaping (Tx, Bool) -> Void
    ) {
        _store = ObservedObject(wrappedValue: store)
        self.editing = editing
        self.presetType = presetType
        self.onSaved = onSaved
        let initialType = editing?.type ?? presetType ?? Tx.expense
        _type = State(initialValue: initialType)
        _category = State(initialValue: editing?.category ?? (store.lastCategory.isEmpty ? "" : store.lastCategory))
        _note = State(initialValue: editing?.note ?? "")
        _date = State(initialValue: editing?.date ?? Date())
        _payment = State(initialValue: editing?.paymentMethod ?? Bdt.paymentMethods[0])
        if let paisa = editing?.amountPaisa, paisa > 0 {
            _amount = State(initialValue: String(format: "%g", Double(paisa) / 100.0))
        }
    }

    private var categories: [String] {
        Bdt.categories(for: type, custom: store.customCategories)
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 18) {
                    Picker("Type", selection: $type) {
                        Text("Expense").tag(Tx.expense)
                        Text("Income").tag(Tx.income)
                    }
                    .pickerStyle(.segmented)
                    .onChange(of: type) { _, newValue in
                        if !categories.contains(category) {
                            category = Bdt.categories(for: newValue, custom: store.customCategories).first ?? ""
                        }
                    }

                    VStack(alignment: .leading, spacing: 6) {
                        SectionTitle(text: "Amount")
                        HStack(spacing: 6) {
                            Text("৳")
                                .font(.title.weight(.semibold))
                                .foregroundStyle(Color.khPrimary)
                            TextField("0.00", text: $amount)
                                .font(.system(size: 30, weight: .bold))
                                .keyboardType(.decimalPad)
                                .onChange(of: amount) { _, _ in errorText = nil }
                        }
                        .padding(14)
                        .khCard()
                    }

                    VStack(alignment: .leading, spacing: 10) {
                        SectionTitle(text: "Category")
                        CategoryGrid(categories: categories, selected: $category)
                    }

                    VStack(alignment: .leading, spacing: 6) {
                        SectionTitle(text: "Details")
                        TextField("Note (optional)", text: $note)
                            .textFieldStyle(.roundedBorder)
                        DatePicker("Date", selection: $date, displayedComponents: .date)
                            .datePickerStyle(.compact)
                        Picker("Payment method", selection: $payment) {
                            ForEach(Bdt.paymentMethods, id: \.self) { Text($0) }
                        }
                        .pickerStyle(.menu)
                    }

                    if let errorText {
                        Text(errorText)
                            .font(.caption.weight(.semibold))
                            .foregroundStyle(Color.khExpense)
                    }

                    Button {
                        save()
                    } label: {
                        Text(editing == nil ? "Save transaction" : "Save changes")
                            .font(.headline)
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 14)
                            .foregroundStyle(.white)
                            .background(Color.khPrimary, in: RoundedRectangle(cornerRadius: 14, style: .continuous))
                    }
                    .disabled(saving)
                    .padding(.top, 4)
                }
                .padding(20)
            }
            .background(Color.khBackground)
            .navigationTitle(editing == nil ? "Add transaction" : "Edit transaction")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }
            }
            .onAppear {
                if category.isEmpty { category = categories.first ?? "" }
            }
        }
    }

    private func save() {
        guard !saving else { return }
        guard let paisa = Bdt.parsePaisa(amount), paisa > 0 else {
            errorText = "Enter a valid amount"
            return
        }
        guard !category.isEmpty else {
            errorText = "Choose a category"
            return
        }
        saving = true
        let tx = Tx(
            id: editing?.id ?? UUID(),
            date: date,
            amountPaisa: paisa,
            category: category,
            note: note.trimmingCharacters(in: .whitespacesAndNewlines),
            paymentMethod: payment,
            type: type,
            createdAt: editing?.createdAt ?? Date()
        )
        if editing == nil { store.add(tx) } else { store.update(tx) }
        onSaved(tx, editing == nil)
        dismiss()
    }
}
