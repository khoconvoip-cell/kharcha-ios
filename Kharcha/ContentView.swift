import SwiftUI

struct ContentView: View {
    @StateObject private var store = ExpenseStore()
    @State private var showAdd = false
    @State private var showBudget = false

    private var todayStart: Date { Calendar.current.startOfDay(for: Date()) }
    private var monthStart: Date {
        let cal = Calendar.current
        return cal.date(from: cal.dateComponents([.year, .month], from: Date())) ?? Date()
    }

    private var todayTotal: Int64 { store.total(since: todayStart) }
    private var monthTotal: Int64 { store.total(since: monthStart) }
    private var remainingPaisa: Int64 { store.dailyBudgetPaisa - todayTotal }

    private var topCategoryName: String? {
        let recent = store.expenses.filter { $0.date >= monthStart }
        let totals = Dictionary(grouping: recent) { $0.category }
            .mapValues { $0.reduce(Int64(0)) { $0 + $1.amountPaisa } }
        return totals.max { $0.value < $1.value }?.key
    }

    private var groups: [DayGroup] {
        Dictionary(grouping: store.expenses) { Calendar.current.startOfDay(for: $0.date) }
            .map { DayGroup(date: $0.key, items: $0.value.sorted { $0.createdAt > $1.createdAt }) }
            .sorted { $0.date > $1.date }
    }

    private func icon(for category: String) -> String {
        switch category {
        case "Food": return "fork.knife"
        case "Transport": return "car.fill"
        case "Rent": return "house.fill"
        case "Bills": return "doc.text.fill"
        case "Shopping": return "bag.fill"
        case "Health": return "heart.fill"
        case "Education": return "book.fill"
        default: return "circle.fill"
        }
    }

    var body: some View {
        NavigationStack {
            List {
                Section {
                    VStack(alignment: .leading, spacing: 8) {
                        HStack {
                            Text("TODAY")
                                .font(.caption)
                                .foregroundStyle(.secondary)
                            Spacer()
                            Text(Bdt.fmt(todayTotal))
                                .font(.title3)
                                .bold()
                        }
                        if store.dailyBudgetPaisa > 0 {
                            HStack {
                                Text("Budget \(Bdt.fmt(store.dailyBudgetPaisa))")
                                    .font(.caption)
                                    .foregroundStyle(.secondary)
                                Spacer()
                                Text(remainingPaisa >= 0
                                     ? "Left \(Bdt.fmt(remainingPaisa))"
                                     : "Over \(Bdt.fmt(-remainingPaisa))")
                                    .font(.caption)
                                    .bold()
                                    .foregroundStyle(remainingPaisa >= 0 ? .green : .red)
                            }
                            ProgressView(
                                value: min(Double(todayTotal), Double(store.dailyBudgetPaisa)),
                                total: Double(store.dailyBudgetPaisa)
                            )
                        } else {
                            Text("No daily budget set")
                                .font(.caption)
                                .foregroundStyle(.secondary)
                        }
                    }
                }

                Section {
                    HStack {
                        Text("This month: \(Bdt.fmt(monthTotal))")
                        if let top = topCategoryName {
                            Spacer()
                            Text("Top: \(top)").foregroundStyle(.secondary)
                        }
                    }
                    .font(.caption)
                }

                ForEach(groups) { group in
                    Section {
                        ForEach(group.items) { expense in
                            HStack {
                                Image(systemName: icon(for: expense.category))
                                    .foregroundStyle(.teal)
                                    .frame(width: 24)
                                VStack(alignment: .leading, spacing: 2) {
                                    Text(expense.category)
                                    if !expense.note.isEmpty {
                                        Text(expense.note)
                                            .font(.caption)
                                            .foregroundStyle(.secondary)
                                            .lineLimit(1)
                                    }
                                }
                                Spacer()
                                Text(Bdt.fmt(expense.amountPaisa))
                                    .bold()
                            }
                        }
                        .onDelete { offsets in
                            for index in offsets { store.delete(group.items[index]) }
                        }
                    } header: {
                        HStack {
                            Text(group.date.formatted(date: .abbreviated, time: .omitted))
                            Spacer()
                            Text(Bdt.fmt(group.total))
                        }
                    }
                }
            }
            .navigationTitle("খরচ Kharcha")
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button { showBudget = true } label: {
                        Image(systemName: "banknote")
                    }
                    .accessibilityLabel("Set daily budget")
                }
                ToolbarItem(placement: .topBarTrailing) {
                    Button { showAdd = true } label: {
                        Image(systemName: "plus")
                    }
                    .accessibilityLabel("Add expense")
                }
            }
            .sheet(isPresented: $showAdd) { AddExpenseView(store: store) }
            .sheet(isPresented: $showBudget) { BudgetView(store: store) }
        }
    }
}
