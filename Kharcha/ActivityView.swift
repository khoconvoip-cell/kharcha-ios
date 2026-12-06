import SwiftUI

struct ActivityView: View {
    @ObservedObject var store: ExpenseStore
    @EnvironmentObject private var toast: ToastCenter
    let onEdit: (Tx) -> Void

    @State private var query = ""
    @State private var typeFilter = 0
    @State private var categoryFilter = "All categories"
    @State private var period = 0
    @State private var sort = 0
    @State private var pendingDelete: Tx?

    private var filtered: [Tx] {
        var list = store.items.filter { tx in
            let matchesQuery = query.isEmpty ||
                [tx.category, tx.note, tx.paymentMethod].contains {
                    $0.localizedCaseInsensitiveContains(query)
                }
            let matchesType = typeFilter == 0 ||
                (typeFilter == 1 && !tx.isIncome) || (typeFilter == 2 && tx.isIncome)
            let matchesCategory = categoryFilter == "All categories" || tx.category == categoryFilter
            let matchesPeriod: Bool
            switch period {
            case 1: matchesPeriod = Dates.isSameDay(tx.date, Date())
            case 2: matchesPeriod = tx.date >= Dates.daysBack(6)
            case 3: matchesPeriod = Dates.monthPrefix(tx.date) == Dates.monthPrefix(Date())
            case 4: matchesPeriod = tx.date >= Dates.daysBack(29)
            default: matchesPeriod = true
            }
            return matchesQuery && matchesType && matchesCategory && matchesPeriod
        }
        switch sort {
        case 1: list.sort { $0.createdAt < $1.createdAt }
        case 2: list.sort { $0.amountPaisa > $1.amountPaisa }
        case 3: list.sort { $0.amountPaisa < $1.amountPaisa }
        default: list.sort { $0.createdAt > $1.createdAt }
        }
        return list
    }

    private var groups: [(date: Date, items: [Tx], total: Int64)] {
        let grouped = Dictionary(grouping: filtered) { Dates.startOfDay($0.date) }
        return grouped.map { key, value in
            (date: key, items: value.sorted { $0.createdAt > $1.createdAt },
             total: value.reduce(Int64(0)) { $0 + ($1.isIncome ? $1.amountPaisa : -$1.amountPaisa) })
        }.sorted { $0.date > $1.date }
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Activity")
                .font(.title2.weight(.bold))
                .foregroundStyle(Color.khText)
            Text("Search and manage every transaction")
                .font(.caption)
                .foregroundStyle(Color.khSecondary)

            TextField("Search category or note", text: $query)
                .textFieldStyle(.roundedBorder)

            Picker("Type", selection: $typeFilter) {
                Text("All").tag(0)
                Text("Expense").tag(1)
                Text("Income").tag(2)
            }
            .pickerStyle(.segmented)

            HStack {
                Picker("Category", selection: $categoryFilter) {
                    ForEach(allCategories, id: \.self) { Text($0) }
                }
                .pickerStyle(.menu)
                Picker("Period", selection: $period) {
                    Text("All time").tag(0)
                    Text("Today").tag(1)
                    Text("7 days").tag(2)
                    Text("This month").tag(3)
                    Text("30 days").tag(4)
                }
                .pickerStyle(.menu)
            }

            HStack {
                Text("\(filtered.count) transactions")
                    .font(.caption)
                    .foregroundStyle(Color.khSecondary)
                Spacer()
                Text("Sort")
                    .font(.caption)
                    .foregroundStyle(Color.khSecondary)
                Picker("Sort", selection: $sort) {
                    Text("Newest").tag(0)
                    Text("Oldest").tag(1)
                    Text("Highest").tag(2)
                    Text("Lowest").tag(3)
                }
                .pickerStyle(.menu)
                .labelsHidden()
            }

            if filtered.isEmpty {
                EmptyState(message: "No transactions match these filters")
                    .khCard()
            } else {
                List {
                    ForEach(groups, id: \.date) { group in
                        Section {
                            ForEach(group.items) { tx in
                                Button { onEdit(tx) } label: { TransactionRow(tx: tx) }
                                    .buttonStyle(.plain)
                                    .swipeActions(edge: .trailing) {
                                        Button(role: .destructive) { pendingDelete = tx } label: {
                                            Label("Delete", systemImage: "trash")
                                        }
                                    }
                            }
                        } header: {
                            DayHeader(date: group.date, total: group.total)
                        }
                    }
                }
                .listStyle(.plain)
                .scrollContentBackground(.hidden)
                .khCard()
            }
            Spacer(minLength: 0)
        }
        .padding(16)
        .background(Color.khBackground)
        .alert(
            "Delete transaction?",
            isPresented: Binding(
                get: { pendingDelete != nil },
                set: { if !$0 { pendingDelete = nil } }
            ),
            presenting: pendingDelete
        ) { tx in
            Button("Delete", role: .destructive) { delete(tx) }
            Button("Cancel", role: .cancel) {}
        } message: { tx in
            Text("\(tx.category) · \(Bdt.fmt(tx.amountPaisa, grouping: Bdt.grouping))")
        }
    }

    private var allCategories: [String] {
        let fromItems = store.items.map { $0.category }
        return (["All categories"] + fromItems + Bdt.expenseCategories + Bdt.incomeCategories + store.customCategories)
            .uniqued()
    }

    private func delete(_ tx: Tx) {
        store.delete(tx.id)
        pendingDelete = nil
        toast.show("Transaction deleted", undo: { store.add(tx) })
    }
}

extension Array where Element: Hashable {
    func uniqued() -> [Element] {
        var seen = Set<Element>()
        return filter { seen.insert($0).inserted }
    }
}
